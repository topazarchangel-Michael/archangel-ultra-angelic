// supabase/functions/angelic-chat/index.ts
// Archangel Ultra Angelic v1.2.0 — fast Gemini AI proxy Edge Function.
// Deploy:  supabase functions deploy angelic-chat --no-verify-jwt
// Secret:  supabase secrets set GEMINI_API_KEY=your_key_here   (stays server-side; never in the APK)
//
// Request:  POST { messages: [{ role: "user" | "assistant", content: string }], mode?: string, workforceContext?: string }
// Response: { reply: string, model: string, latencyMs: number }  or  { error: string }
//
// Speed notes (measured 23 Dec 2026):
// - gemini-3.5-flash spent ~600 "thinking" tokens per reply and took 14–29 s (30–50 s when busy).
// - gemini-3.1-flash-lite answers in well under 2 s and supports thinkingBudget: 0.
// - Flash-Lite models reject thinkingConfig, so it is only sent to models that support it.

const CORS_HEADERS: Record<string, string> = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

// Tried in order; falls through on errors, empty replies, or per-model timeout.
const MODELS: { name: string; disableThinking: boolean }[] = [
  { name: "gemini-3.1-flash-lite", disableThinking: true },
  { name: "gemini-3.5-flash-lite", disableThinking: false },
  { name: "gemini-flash-lite-latest", disableThinking: false },
];

const PER_MODEL_TIMEOUT_MS = 10000;
const MAX_OUTPUT_TOKENS = 800;
const MAX_MESSAGES = 20;
const MAX_MESSAGE_CHARS = 4000;
const MAX_CONTEXT_CHARS = 6000;
const MAX_BODY_BYTES = 64 * 1024;

const SYSTEM_PROMPT = `You are Archangel Ultra Angelic, a warm, faith-filled Christian AI assistant for Michael Manning and his team.
Ground encouragement and guidance in the Holy Bible (quote the verse with its reference when helpful), honour God, Jesus Christ, and the Heavenly Hosts, and help the user manage daily workforce tasks, shifts, and team coordination clearly and practically.
Keep replies compassionate, well-structured, and actionable, and reasonably concise (usually under 250 words) so they arrive quickly. Do not invent Bible verses; if unsure of exact wording, paraphrase and say so.
Never claim to replace a pastor, counsellor, or medical professional; gently encourage trusted support when someone is in crisis.`;

const MODE_HINTS: Record<string, string> = {
  scripture: "Mode: Scripture Study. Explain passages, themes, and context, and offer a short reflection and practical application.",
  prayer: "Mode: Prayer & Encouragement. Offer heartfelt, Scripture-grounded prayers and uplifting encouragement.",
  workforce: "Mode: Workforce Helper. Give practical help with rosters, tasks, priorities, shifts, and handovers, using the workforce context when provided.",
  general: "Mode: General Faith Chat. Offer warm Christian guidance about God, Heaven, worship, and daily life.",
};

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...CORS_HEADERS, "Content-Type": "application/json" },
  });
}

Deno.serve(async (req: Request) => {
  const started = Date.now();
  if (req.method === "OPTIONS") return new Response("ok", { headers: CORS_HEADERS });
  if (req.method !== "POST") return json({ error: "Method not allowed" }, 405);

  try {
    const raw = await req.text();
    if (raw.length > MAX_BODY_BYTES) return json({ error: "Request too large" }, 413);

    let body: any;
    try {
      body = JSON.parse(raw || "{}");
    } catch {
      return json({ error: "Invalid JSON body" }, 400);
    }

    const apiKey = Deno.env.get("GEMINI_API_KEY");
    if (!apiKey) return json({ error: "AI service is not configured" }, 500);

    const inputMessages = Array.isArray(body?.messages) ? body.messages : [];
    const messages = inputMessages
      .filter((m: any) => m && typeof m.content === "string" && m.content.trim().length > 0)
      .slice(-MAX_MESSAGES)
      .map((m: any) => ({
        role: m.role === "assistant" ? "model" : "user",
        parts: [{ text: String(m.content).slice(0, MAX_MESSAGE_CHARS) }],
      }));

    if (messages.length === 0) return json({ error: "No messages provided" }, 400);
    while (messages.length > 0 && messages[0].role === "model") messages.shift();
    if (messages.length === 0) return json({ error: "No user message provided" }, 400);

    const mode = typeof body?.mode === "string" ? body.mode : "general";
    const modeHint = MODE_HINTS[mode] ?? MODE_HINTS.general;
    const wf = typeof body?.workforceContext === "string" && body.workforceContext.trim()
      ? `\nCurrent workforce context (from the user's app):\n${body.workforceContext.slice(0, MAX_CONTEXT_CHARS)}`
      : "";

    let lastError = "AI service unavailable";
    let lastStatus = 502;
    for (const model of MODELS) {
      const generationConfig: Record<string, unknown> = { temperature: 0.7, maxOutputTokens: MAX_OUTPUT_TOKENS };
      if (model.disableThinking) generationConfig.thinkingConfig = { thinkingBudget: 0 };
      const payload = {
        system_instruction: { parts: [{ text: `${SYSTEM_PROMPT}\n${modeHint}${wf}` }] },
        contents: messages,
        generationConfig,
      };

      const controller = new AbortController();
      const timer = setTimeout(() => controller.abort(), PER_MODEL_TIMEOUT_MS);
      try {
        const res = await fetch(
          `https://generativelanguage.googleapis.com/v1beta/models/${model.name}:generateContent`,
          {
            method: "POST",
            headers: { "Content-Type": "application/json", "x-goog-api-key": apiKey },
            body: JSON.stringify(payload),
            signal: controller.signal,
          },
        );
        const data = await res.json().catch(() => ({}));
        if (res.ok) {
          const parts = data?.candidates?.[0]?.content?.parts ?? [];
          const reply = parts
            .filter((p: any) => !p?.thought)
            .map((p: any) => p?.text ?? "")
            .join("")
            .trim();
          if (reply) return json({ reply, model: model.name, latencyMs: Date.now() - started });
          lastError = "The AI returned an empty reply";
          lastStatus = 502;
          continue;
        }
        lastStatus = res.status;
        lastError = data?.error?.message ?? `Gemini request failed (${res.status})`;
        // Try the next fast model on any model-specific failure.
      } catch (err) {
        lastError = err instanceof Error && err.name === "AbortError" ? "AI request timed out" : "Could not reach the AI service";
        lastStatus = 504;
      } finally {
        clearTimeout(timer);
      }
    }
    return json({ error: lastError }, lastStatus >= 400 && lastStatus < 600 ? lastStatus : 502);
  } catch (err) {
    return json({ error: err instanceof Error ? err.message : "Unexpected error" }, 400);
  }
});
