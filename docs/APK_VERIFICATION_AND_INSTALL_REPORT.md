# LIFE OS AI — APK Verification, Compatibility, Installation & Troubleshooting Report

**Generated:** 2027-01-01 · **Developer:** Abhay Gaikwad

## 1. Exact Built Artifacts & Checksums

| File | Path | Disk Size | SHA-256 Checksum |
|---|---|---|---|
| **Universal Release APK** | `/home/antigravity/life_os_ai/app/build/app/outputs/flutter-apk/app-release.apk` | `56M` (`58.6MB` Gradle) | `db5ee89aab32458ef802fff1b91d7e7831bc84711feccc4b7ba99740870e66b0` |
| **Play Store Release AAB** | `/home/antigravity/life_os_ai/app/build/app/outputs/bundle/release/app-release.aab` | `55M` (`57.4MB` Gradle) | `913316578f14eab77b0ed03c9b1911ef00b3717fd2e4b52be8ae8c0a2464ca88` |

## 2. APK Signing Verification Report (`apksigner verify --verbose --print-certs`)

- **Signature Verification:** `Verifies` (APK Signature Scheme v2: `true`)
- **AAB Signature Verification (`jarsigner -verify`):** `jar verified.`
- **Signer #1 Certificate DN:** `C=US, O=Android, CN=Android Debug` (**DEBUG-SIGNED FALLBACK — NOT production release-signed**)
- **Algorithm / Size:** `RSA 2048-bit`
- **Certificate SHA-256:** `f364d86ad02d9031ccb75e6c482e5ca981790aa10fb39ea860f38e182f4fc9d0`
- **Certificate SHA-1:** `424ae60afe55eb61a08ddbeb95f840ab7497e0f0`
- **Why debug-signed?** No production keystore (`app/android/key.properties`) was supplied. Follow `docs/ANDROID_RELEASE_GUIDE.md` with your own `keytool` keystore before distributing as a permanent production release or uploading to Google Play.

## 3. Android Compatibility & Package Inspection Report (`aapt2` + `zipalign`)

- **Package Name (`applicationId`):** `com.abhaygaikwad.life_os_ai`
- **App Label:** `LIFE OS AI`
- **Version:** `1.0.0` (`versionCode: 1`)
- **Min SDK:** Android 7.0 (`minSdkVersion: 24`)
- **Compile / Target SDK:** Android 16 (`36`)
- **ZIP Alignment (`zipalign -c -P 16 4`):** **PASSED** (16KB page-size compatible for Android 15/16)
- **Universal ABIs Included:** `arm64-v8a`, `armeabi-v7a`, `x86_64`
- **Compiled Native Libs:** `libapp.so`, `libflutter.so`, `libdartjni.so`, `libdatastore_shared_counter.so` across all 3 ABIs
- **Embedded Security Config Verified in Binary:**
  - `android:allowBackup="false"`
  - `android:networkSecurityConfig="@0x7f100000"` (`xml/network_security_config` — HTTPS enforced; loopback allowed strictly for dev)
  - Permissions: `android.permission.INTERNET` + `DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION` only
- **Native Splash Screen Verified in Binary:** `color/launch_bg` (`#07070D`) + `drawable/launch_background` (centered `ic_launcher` icon)
- **Total Entries / Assets:** `381` archive entries, `flutter_assets/` present

## 4. APK Installation Test Status
- **Automated Build & Binary Inspection:** **PASSED** (`flutter clean`, `pub get`, `analyze` 0 issues, `test` 12/12 passed, `apksigner`, `zipalign 16KB`, `aapt2`, `jarsigner`).
- **Emulator Installation Test:** **NOT EXECUTED** (no `emulator` binary installed in this VM).
- **Physical Device Installation Test:** **NOT EXECUTED** (`adb devices` reports zero attached phones).

## 5. Direct Download & Installation Guide (Chrome / Brave / WhatsApp / Telegram)

Once hosted on a verified HTTPS URL (no public link is live yet):
1. Open the HTTPS APK link in **Chrome**, **Brave**, **WhatsApp**, or **Telegram**.
2. Wait for the full download to finish (~56 MB) and optionally verify SHA-256 matches `08b1ffa1...`.
3. Tap the downloaded `app-release.apk`.
4. If Android prompts **"Install unknown apps"**, allow installation **only for that specific browser/app** for this install.
5. Review the app name (**LIFE OS AI**) and tap **Install** (do not disable Play Protect).
6. Tap **Open** to launch LIFE OS AI.

## 6. Troubleshooting Guide

| Symptom | Cause | Fix |
|---|---|---|
| "App not installed as package conflicts with an existing package" | Existing install was signed with a different certificate (e.g. debug vs release) | Keep a single permanent upload keystore for all updates; never mix debug and release keys for the same `applicationId` |
| "There was a problem parsing the package" | Truncated/corrupted download or Android < 7.0 | Re-download completely over stable internet and check SHA-256 checksum; requires Android 7.0+ (`minSdk 24`) |
| Backend login fails on phone | Phone cannot reach `http://localhost:8080` | Rebuild with `--dart-define=API_BASE_URL=https://YOUR_BACKEND_URL` or enter your HTTPS backend URL in Auth / Profile |
| AI Assistant shows "Not Configured" | `GEMINI_API_KEY` not yet set on backend | Add `GEMINI_API_KEY` in `backend/.env` and restart backend — no APK rebuild needed |
