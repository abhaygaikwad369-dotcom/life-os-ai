# LIFE OS AI — Production Readiness Checklist

Uses exact status labels:
- `Completed and verified`
- `Completed but not verified`
- `Waiting for owner credentials`
- `Waiting for owner permission`
- `Waiting for external hardware`
- `Not completed`

| Requirement | Status | Notes |
|---|---|---|
| Core Flutter app (18 modules, 5-tab nav, 10 themes, offline-first, creator footer) | Completed and verified | `flutter analyze`: 0 issues; `flutter test`: 14/14 passed |
| Backend API (`/health`, `/api/health`, `/api/health/ready`, `/api/ai/health`, `/api/ai/verify`, auth, RLS store) | Completed and verified | `tsc` strict clean; `npm audit`: 0 vulnerabilities; `npm test`: 6 passed, 0 failed, 1 skipped (live PG16 RLS verified earlier) |
| PostgreSQL schema, 3-role separation (`postgres` / `lifeos_migrator` / `lifeos_app`), `FORCE RLS`, backup/restore | Completed and verified | Tested against real `postgres:16-alpine` container (`18/18` user tables `RLS=ON`, `pg_dump`/`pg_restore` 64K verified) |
| Release automation scripts (`setup_gemini_and_verify.sh`, `generate_android_keystore.sh`, `build_production_release.sh`, `deploy_cloud_run.sh`) | Completed and verified | `bash -n` syntax verified; zero hardcoded secrets |
| Gemini AI live API activation (`GEMINI_API_KEY`) | Waiting for owner credentials | Key not set in `backend/.env`; honest `503 AI_NOT_CONFIGURED` active |
| Google Cloud project, Cloud Run backend/web deploy, managed PostgreSQL, HTTPS domain | Waiting for owner permission | `gcloud projects list` returned `[]`; no paid resources created |
| Production Android upload keystore (`app/android/key.properties`) | Waiting for owner credentials | Only `~/.android/debug.keystore` exists; owner runs `scripts/generate_android_keystore.sh` |
| Production-signed APK & AAB (`--dart-define=API_BASE_URL=https://...`) | Waiting for owner credentials | Debug-signed APK/AAB built & verified (`zipalign` 16KB PASSED, zero secrets/localhost in binary) |
| Physical Android device & emulator installation testing | Waiting for external hardware | `adb devices` empty; no `emulator` binary installed in VM |
| Google Play Store submission & approval | Not completed | Requires signed AAB, Privacy Policy URL, screenshots, and Play Console approval |
| iOS App Store archive / IPA | Waiting for external hardware | Requires macOS + Xcode (`docs/IOS_RELEASE_GUIDE.md`) |
