// supabase/functions/angelic-chat/index.ts
// Deploy with: supabase functions deploy angelic-chat
// Set secret with: supabase secrets set GEMINI_API_KEY=your_key_here

import { serve } from "https://deno.land/std@0.224.0/http/server.ts";

const CORS_HEADERS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

const SYSTEM_PROMPT = `You are Archangel Ultra Angelic, a warm, faith-filled Christian AI assistant created for Michael Manning.
Ground your encouragement and guidance in the Holy Bible, honour God and the Heavenly Hosts, and help the user manage their daily workforce tasks, shifts, and team coordination clearly and practically.
Keep replies well-structured, compassionate, and actionable.`;

serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: CORS_HEADERS });
  }

  try {
    const { messages, mode, workforceContext } = await req.json();
    const apiKey = Deno.env.get("GEMINI_API_KEY");
    if (!apiKey) {
      return new Response(
        JSON.stringify({ error: "Missing GEMINI_API_KEY secret on Supabase Edge Function" }),
        { status: 500, headers: { ...CORS_HEADERS, "Content-Type": "application/json" } }
      );
    }

    const modeHint = mode ? `Active assistant mode: ${mode}.` : "Active assistant mode: general.";
    const wfHint = workforceContext ? `\nCurrent workforce context:\n${workforceContext}` : "";

    const contents = (Array.isArray(messages) ? messages : []).map(
      (m: { role: string; content: string }) => ({
        role: m.role === "assistant" ? "model" : "user",
        parts: [{ text: String(m.content ?? "") }],
      })
    );

    const res = await fetch(
      `https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=${apiKey}`,
      {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          system_instruction: {
            parts: [{ text: `${SYSTEM_PROMPT}\n${modeHint}${wfHint}` }],
          },
          contents,
        }),
      }
    );

    const data = await res.json();
    if (!res.ok) {
      return new Response(
        JSON.stringify({ error: data?.error?.message ?? "Gemini API request failed" }),
        { status: res.status, headers: { ...CORS_HEADERS, "Content-Type": "application/json" } }
      );
    }

    const reply = data?.candidates?.[0]?.content?.parts?.[0]?.text ?? "No reply generated.";
    return new Response(JSON.stringify({ reply }), {
      headers: { ...CORS_HEADERS, "Content-Type": "application/json" },
    });
  } catch (err) {
    return new Response(
      JSON.stringify({ error: err instanceof Error ? err.message : "Unexpected error" }),
      { status: 400, headers: { ...CORS_HEADERS, "Content-Type": "application/json" } }
    );
  }
});
