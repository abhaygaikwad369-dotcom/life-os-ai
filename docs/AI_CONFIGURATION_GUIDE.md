# LIFE OS AI — Gemini AI Configuration Guide

## Security Architecture
- `GEMINI_API_KEY` lives **exclusively** on the Node.js backend (`backend/.env` or Secret Manager).
- Sent via HTTP header `x-goog-api-key` to `https://generativelanguage.googleapis.com/v1beta/models/{GEMINI_MODEL}:generateContent` (never in URL query string, never in logs, never in Flutter/browser bundles).
- Implements `AbortController` timeout (`25s`), controlled exponential retry (`2` retries on HTTP `429`/`5xx`), strict response validation, and audit logging without recording prompt content or API keys.

## Enabling Real AI (Zero Flutter Rebuild Needed)
1. Generate a key in Google AI Studio.
2. Edit `backend/.env`:
   ```env
   GEMINI_API_KEY=YOUR_ACTUAL_KEY
   GEMINI_MODEL=gemini-2.5-flash
   ```
3. Restart backend:
   ```bash
   docker compose restart backend
   # or: npm start
   ```
4. Verify safe status (no secrets exposed):
   ```bash
   curl -s http://127.0.0.1:8080/api/ai/status
   ```
5. In the Flutter app → **AI Assistant** → tap **Retry**. The status banner switches immediately to **Gemini Backend Connected**.

## Honest Behavior When Unconfigured
- Backend returns HTTP `503` with `{"code": "AI_NOT_CONFIGURED", ...}`.
- Flutter displays a clear setup notice and retry action.
- Zero simulated or fabricated AI responses are ever emitted.
