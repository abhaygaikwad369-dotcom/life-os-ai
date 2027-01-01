# LIFE OS AI — Automated Test Report

**Run Date:** 2027-01-01 (Verified inside Linux VM)

## 1. Backend (`npm run build && npm test` + Live PostgreSQL 16)
- **TypeScript Build:** PASS (`tsc -p tsconfig.json`, strict mode)
- **Dependency Audit (`npm audit`):** PASS — **0 vulnerabilities** (14 prod, 4 dev, 1 optional)
- **Tests:** **6 passed, 0 failed, 1 skipped** (`675.0ms`; live PostgreSQL test skipped without `TEST_PG_APP_URL`, previously passed against `postgres:16-alpine`)
  1. `health endpoint reports security headers and unconfigured AI honestly` — PASS
  2. `auth register, login, logout revocation, and cross-user isolation` — PASS
  3. `server refuses short JWT_SECRET in production mode` — PASS
  4. `GeminiProvider rejects placeholder keys and distinguishes configured_unverified from verified` — PASS
  5. `AI health endpoint returns exact unconfigured message and daily limit rejects excess requests` — PASS
  6. `GeminiProvider alternates roles, strips thought parts, and redacts upstream errors` — PASS
  7. `PostgreSQL live RLS isolates users and enforces least-privilege lifeos_app role` — SKIP (`TEST_PG_APP_URL` not set; passed previously on live PG16)

## 2. Database Migration & Backup Verification (Live PostgreSQL 16)
- First run as non-superuser `lifeos_migrator`: applied `001_initial_schema.sql` and `002_roles_and_rls_hardening.sql` — **PASS**
- Second run (idempotency): skipped both already-applied migrations — **PASS**
- Verified **18/18 user-data tables** report `RLS=ON` (with `FORCE ROW LEVEL SECURITY`) — **PASS**
- Backup (`pg_dump --format=custom`) produced `64K` archive + restore (`pg_restore --clean --if-exists`) succeeded — **PASS**

## 3. Flutter Static Analysis & Automated Tests
- **`flutter analyze`:** **No issues found!**
- **`flutter test`:** **14 passed, 0 failed, 0 skipped**
  1. Goal progress caps at 100% and preserves overachievement separately — PASS
  2. Habit consistency excludes unscheduled days — PASS
  3. Finance calculations (`savings`, `savingsRate`, `budgetUtilization`) — PASS
  4. LifeScoreEngine marks empty workspace incomplete instead of assuming zero — PASS
  5. LifeScoreEngine calculates complete score on full sample workspace — PASS
  6. CSV export includes recorded goals, habits, tasks, finance, and learning rows — PASS
  7. PDF report generator creates valid `%PDF` bytes — PASS
  8. Task overdue detection, completion toggle, and persistence — PASS
  9. Local accounts isolate user data and account deletion removes credentials cleanly — PASS
  10. Repository surfaces `AI_NOT_CONFIGURED` `503` honestly with zero fabricated responses — PASS
  11. Repository persists data across restarts and switches 10 themes — PASS
  12. App navigates cleanly across all 5 primary bottom nav destinations and renders `✍️ created by Abhay 🥰` footer — PASS
  13. AI status distinguishes missing backend URL and `UNAUTHORIZED` errors honestly — PASS
  14. Offline calculated insights summarize real recorded goals and finances — PASS

## 4. Not Executed in This Environment
- **Android emulator testing:** `emulator` binary is not installed in this VM.
- **Physical Android device testing:** `adb devices` reports no attached device.
- **Live Gemini API call:** `GEMINI_API_KEY` is not configured.
- **iOS Xcode build/test:** Requires macOS/Xcode.
