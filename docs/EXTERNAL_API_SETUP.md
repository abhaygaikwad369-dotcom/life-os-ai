# LIFE OS AI — External API & Cloud Configuration Guide

Developed by **Abhay Gaikwad**

Nothing in the frontend ever contains secret API keys. Configure the following **server-side** environment variables in `backend/.env` (copy from `.env.example`).

## 1. Gemini AI API (`GEMINI_API_KEY`)

Status in this build: **NOT CONFIGURED** (no API key present in environment).
The backend honestly returns HTTP `503` with `code: "AI_NOT_CONFIGURED"` and the Flutter app never simulates fake AI output.

To activate real AI without rebuilding the Flutter app:
1. Create a Gemini API key in Google AI Studio.
2. Add to `backend/.env`:
   ```env
   GEMINI_API_KEY=your_real_key_here
   GEMINI_MODEL=gemini-2.5-flash
   ```
3. Restart the backend (`npm start` or `docker compose up -d --build`).
4. In LIFE OS AI → **AI Assistant** → tap **Retry / Refresh Backend Status**.
   The banner switches to **Gemini Backend Connected** immediately.

## 2. PostgreSQL Database (`DATABASE_URL`)

Run migrations using the provided schema (`backend/migrations/001_initial_schema.sql`):
```bash
export DATABASE_URL="postgresql://lifeos:YOUR_PASSWORD@localhost:5432/life_os_ai"
cd backend && npm run migrate
```
Or start locally with Docker Compose:
```bash
export JWT_SECRET=$(openssl rand -hex 32)
docker compose up -d
```

## 3. JWT Secret (`JWT_SECRET`)

Required in production (`NODE_ENV=production` refuses to boot if `< 32` characters):
```bash
openssl rand -hex 32
```

## 4. Google Cloud & Google Sign-In OAuth (Optional)

In this environment, Google Cloud authentication is signed in, **but no GCP project is selected yet**.
To enable Google Sign-In and Cloud Run deployment:
1. Select or create a Google Cloud project (`gcloud config set project YOUR_PROJECT_ID`).
2. Configure OAuth consent screen and Web/Android OAuth 2.0 Client IDs.
3. Add `GOOGLE_OAUTH_CLIENT_ID` and `GOOGLE_OAUTH_CLIENT_SECRET` to `backend/.env`.
4. Add your Android SHA-1 signing certificate fingerprint to the Android OAuth client.

## 5. Email Delivery (Optional — Verification & Password Reset)

Configure `SMTP_HOST`, `SMTP_PORT`, `SMTP_USER`, `SMTP_PASS`, and `SMTP_FROM` in `backend/.env` to deliver password reset and email verification emails.

## 6. Android Play Store Release Signing

The built APK and AAB in this workspace are **debug-signed** so you can inspect and test immediately. Before uploading to Google Play:
1. Generate a release keystore (`keytool -genkey -v -keystore upload-keystore.jks ...`).
2. Configure `app/android/key.properties` and reference it in `app/android/app/build.gradle.kts`.
3. Rebuild with `flutter build appbundle --release`.
