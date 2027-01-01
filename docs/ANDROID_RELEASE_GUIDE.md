# LIFE OS AI — Android Release Signing & Play Store Guide

## Verified Current Android Metadata
- **Application ID:** `com.abhaygaikwad.life_os_ai`
- **Version:** `1.0.0` (`versionCode: 1`)
- **Min SDK:** `24` · **Compile/Target SDK:** `36` (Android 16)
- **Permissions:** `android.permission.INTERNET` only
- **Network Security:** HTTPS enforced (`res/xml/network_security_config.xml`), loopback HTTP allowed strictly for local dev
- **Backup Policy:** `android:allowBackup="false"`
- **R8 / ProGuard:** Enabled in release builds (`proguard-rules.pro`)

## Current Signing Status
The previously built APK and AAB in `app/build/` were signed with **Android Debug** (`CN=Android Debug`) because no production upload keystore (`app/android/key.properties`) exists yet. **Do NOT upload debug-signed builds to Google Play.**

## Step-by-Step Production Release Signing

1. **Generate your private upload keystore (keep backups offline!):**
   ```bash
   keytool -genkey -v -keystore ~/lifeos-upload-keystore.jks \
     -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```
2. **Create `app/android/key.properties`** (copied from `app/android/key.properties.example`; git-ignored automatically):
   ```properties
   storePassword=YOUR_STRONG_STORE_PASSWORD
   keyPassword=YOUR_STRONG_KEY_PASSWORD
   keyAlias=upload
   storeFile=/ABSOLUTE/PATH/TO/lifeos-upload-keystore.jks
   ```
3. **Build signed release APK & AAB pointing to your production HTTPS backend:**
   ```bash
   cd life_os_ai/app
   flutter build apk --release --dart-define=API_BASE_URL=https://YOUR_BACKEND_URL
   flutter build appbundle --release --dart-define=API_BASE_URL=https://YOUR_BACKEND_URL
   ```
4. **Verify release certificate (must NOT say Android Debug):**
   ```bash
   apksigner verify --print-certs build/app/outputs/flutter-apk/app-release.apk
   ```

## Physical Device Testing Checklist (Owner Action)
Because no physical device or emulator is attached in this VM, verify on a real Android phone:
- Fresh install & launch (check icon, splash screen, dark purple theme)
- Register, log out, log in, invalid password error handling, session persistence across app restart
- Create/edit/delete Habit, Goal, Task, Finance (₹), Course, Fitness log, Journal note, Project
- Switch between 10 themes + Light/Dark/System mode and restart app
- Disable internet → confirm offline local mode & graceful backend error message → reconnect
- AI Assistant shows clear `AI Provider Not Configured` until `GEMINI_API_KEY` is configured on backend

## Google Play Store Listing Draft
- **App Name:** LIFE OS AI
- **Category:** Productivity
- **Short Description:** AI-ready personal OS for goals, habits, planner, INR finance & life analytics.
- **Full Description:** Organize daily routines, measure long-term goals, track habits with smart heatmaps, manage budgets in ₹, study syllabi, log workouts, journal reflections, and monitor your weighted Life Performance Index across devices.
- **Data Safety Checklist:** Declare email/name (if Cloud Backend used), optional user-entered financial/fitness/notes data, encrypted in transit (HTTPS), account deletion supported in-app (`Profile → Delete Account`). Provide a public Privacy Policy URL before submission.
