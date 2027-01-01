# LIFE OS AI — Google Play Store Submission Guide

## Verified Package Metadata
- **App Name:** LIFE OS AI
- **Application ID:** `com.abhaygaikwad.life_os_ai`
- **Version Name / Code:** `1.0.0` / `1`
- **Target SDK / Compile SDK:** `36` (Android 16) · **Min SDK:** `24` (Android 7.0+)
- **16KB Page-Size Alignment:** PASSED (`zipalign -c -P 16 4`)
- **Permissions Declared:** `android.permission.INTERNET`, `DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`
- **Current AAB Path:** `/home/antigravity/life_os_ai/app/build/app/outputs/bundle/release/app-release.aab`
- **Current AAB Status:** **Debug-signed** (`CN=Android Debug`) — must be rebuilt with `scripts/build_production_release.sh` after generating `app/android/key.properties` before uploading to Play Console.

## Store Listing Content (Ready to Paste)
- **Title (max 30 chars):** `LIFE OS AI`
- **Category:** Productivity
- **Short Description (max 80 chars):** `Personal OS for goals, habits, planner, ₹ finance, learning & life analytics.`
- **Full Description:**
  LIFE OS AI is a clean, unified personal operating system developed by Abhay Gaikwad. Manage your daily priorities, build consistent habits with a 35-day heatmap, track measurable goals with milestones, plan days/weeks/months/years, log focus time, track finances in Indian Rupees (₹), organize study syllabi (including Civil Engineering templates), log workouts and wellness metrics, maintain searchable journals, and track projects with Kanban boards. Optional Gemini AI integration activates seamlessly via your secure backend without exposing API keys in the app. Includes 10 switchable themes with Light/Dark/System modes.
- **Release Notes (v1.0.0):**
  Initial release: 5-tab navigation (Home, Habits, Goals, Analytics, Profile), 10 switchable themes, customizable Life Performance Index, INR finance module, PDF/CSV exports, offline-first persistence, optional secure cloud sync, and honest backend-only Gemini AI integration.

## Required Graphic Assets (Owner Action)
- **App Icon:** `512×512` PNG (32-bit, no alpha; source exists at `app/web/icons/Icon-512.png`)
- **Feature Graphic:** `1024×500` PNG/JPG
- **Phone Screenshots:** Minimum 2 (recommended 4–8, `16:9` or `9:16`) capturing real device screens (Home, Habits, Goals, Analytics, Finance, Themes)

## Data Safety & Privacy Policy Checklist
1. Publish a public **HTTPS Privacy Policy URL** describing:
   - Local Device mode (stored strictly on user's device, not transmitted)
   - Cloud Backend mode (email, name, user-entered productivity/finance/fitness/journal data encrypted in transit over HTTPS, isolated via PostgreSQL Row-Level Security)
   - Optional AI features (only user-authorized modules sent to backend Gemini provider)
   - In-app account deletion (`Profile → Delete Account`)
2. In **Play Console → Data safety**, declare collected data types accurately (Personal info: Name, Email; App activity & user-generated content when using Cloud Backend; Financial info entered manually). Declare **Encrypted in transit: Yes** and **Deletion request URL / in-app deletion: Yes**.
3. Enroll in **Play App Signing** and upload the **release-signed** `app-release.aab`.
4. Run an **Internal Testing** track release first on a physical Android phone before promoting to Production.

> Do not mark the app as published until Google Play Console confirms approval and rollout.
