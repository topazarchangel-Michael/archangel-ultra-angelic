# Archangel Ultra Angelic

**Current release: v1.3.0 — Daily Scripture, Voice Read-Aloud & AI Workforce Actions**

**Christian AI Chat Bot & Workforce Android App** (`com.topazarchangel.ultraangelic`, v1.3.0)

Archangel Ultra Angelic combines a warm, Bible-centred Christian AI assistant with a complete on-device Workforce Hub inside a fast, lightweight Android `.apk` built for $0 free-tier operation.

## Features Included

### 1. AI Chat Bot ("Archangel Ultra Angelic")
- **4 Selectable Assistant Modes**:
  - *Scripture Study* — Bible verses, themes, and devotional reflection
  - *Prayer & Encouragement* — Heartfelt prayers and uplifting Scripture
  - *Workforce Helper* — Reads your live roster, tasks, and shifts to draft daily briefings and shift handovers
  - *General Faith Chat* — Warm Christian guidance honouring God and the Heavenly Hosts
- **Multi-Thread Conversation History**: Create, switch, search, pin, rename, and delete threads saved locally on your phone.
- **Works Offline Right Out of the Box**: Includes a built-in Scripture, Prayer, and Workforce assistant engine so you can chat immediately after installing the APK—no API key required.
- **Live Cloud AI by default (v1.2.0)**: The app calls the deployed Supabase Edge Function `angelic-chat`, which holds the Gemini API key server-side and returns warm, Bible-centred Gemini replies. No setup is needed after installing.
- **Automatic offline fallback**: If the phone has no internet or the cloud service is unavailable, the built-in offline assistant answers instead. The chat header shows a **Cloud AI** or **Offline AI** badge.
- **Settings stay editable**: Override the Edge Function URL, switch to offline-only mode, use a personal Gemini key, or restore the default Cloud AI.

- **Fast Cloud AI (v1.2.0)**: The Edge Function now uses `gemini-3.1-flash-lite` with thinking disabled, so live replies usually arrive in about 1–3 seconds. Each cloud reply shows its model and response time.
- **Optional Cloud Sync (v1.2.0)**: In **Settings -> Cloud Sync (Supabase)**, sign up or sign in with email and password, then tap **Sync Now** to back up and sync chat threads, messages, roster, tasks, and shifts with your private `aua_` tables. Row Level Security means each account only sees its own rows. The app still works fully without signing in.

- **Daily Scripture & Prayer card (v1.3.0)**: At the top of the Workforce tab, a Bible verse that changes each day (KJV), with **Next Verse**, **Reflect with AI** (opens a Scripture Study chat with a warm reflection and short prayer), **Listen**, and **Share**.
- **Read-Aloud (v1.3.0)**: **Listen / Stop** on every AI reply and on the Daily Scripture card, using the phone's Android text-to-speech voice (Australian English when available), with browser speech as a fallback.
- **Native sharing (v1.3.0)**: **Share** on every AI reply, **Share Summary** on the Workforce Overview, and **Share Shift Report** on the Shifts tab open the Android share sheet (Messenger, SMS, email, and more), falling back to the browser share sheet or the clipboard.
- **AI-to-Workforce actions (v1.3.0)**: **Daily Shift Briefing** buttons on the Workforce Overview, the Shifts tab, and in Workforce Helper chat send today's live team, shift, and task context to the AI for a concise briefing and blessing. **Add as Task** on any AI reply opens the task form pre-filled from that reply.

### 2. Workforce Hub
- **Live Overview Dashboard**: Real-time counts of team members on shift, queued/in-progress/completed tasks, and today's shifts.
- **Workforce Roster**: Add, edit, filter, and remove team members with roles, skills, availability status (*Available*, *On Shift*, *Off Duty*), and notes.
- **Task & Job Board**: Create, assign, prioritise (*Low*, *Medium*, *High*, *Urgent*), set due dates, filter, and move tasks across *Queued*, *In Progress*, and *Completed*.
- **Shift & Check-In Tracker**: Schedule shifts, one-tap **Clock In / Clock Out** with real timestamps and shift duration, and editable shift handover notes.
- **One-Tap Daily Summary**: Copy a clean formatted workforce report straight to your Android clipboard.

### 3. Settings & Sync
- Dark Mode (*Celestial Navy & Gold*) and Light Mode (*Warm Parchment & Gold*) toggle
- Optional Supabase Edge Function / Gemini API configuration
- Local JSON backup export & sample data reset

## Installing the Android APK on Your Phone

1. Download `Archangel-Ultra-Angelic-v1.3.0.apk` from the [GitHub Releases](https://github.com/topazarchangel-Michael/archangel-ultra-angelic/releases) page on your Android phone.
2. Tap the downloaded `.apk` file.
3. If prompted, allow **Install from this source** for your browser or Files app.
4. Tap **Install**, then open **Archangel Ultra Angelic**.

## Backend: Supabase Database & Live Cloud AI ($0 Free Tier)

1. Create a free project at [supabase.com](https://supabase.com).
2. Open the **SQL Editor** and run `supabase/migrations/001_initial.sql` to create the 6 tables and Row Level Security policies.
3. Deploy the Gemini AI proxy Edge Function:
   ```bash
   supabase functions deploy angelic-chat
   supabase secrets set GEMINI_API_KEY=your_gemini_api_key
   ```
4. v1.1.0 already points at the deployed function `https://fehzbzmwevuxkgvhhxvq.supabase.co/functions/v1/angelic-chat`. To use a different deployment, open **Settings -> Live AI Connection** and paste its URL.

## Building the APK Locally

```bash
export KEY_PASS='<your release keystore password>'
./build.sh
```

`KEY_PASS` is required (the build stops with an error if it is unset). Optional overrides: `KEYSTORE_PATH` (release keystore location, default `/workspace/android-keys/ultra-angelic-release.keystore`), `KEY_ALIAS` (default `ultraangelic`), and `ANDROID_HOME`. Never commit the password or the keystore.

Requires Android SDK 35 (`aapt2`, `d8`, `zipalign`, `apksigner`) and JDK 17. Output is written to `releases/Archangel-Ultra-Angelic-v1.3.0.apk`.
