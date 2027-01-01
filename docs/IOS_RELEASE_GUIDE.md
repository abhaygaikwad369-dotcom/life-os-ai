# LIFE OS AI — iOS Compatibility & Release Guide (macOS / Xcode Required)

## Status in Current Environment
iOS release archiving, IPA export, and App Store Connect upload **cannot** be executed on Linux. No iOS build claim is made here.

## Verified Existing iOS Configuration
- **Project directory:** `app/ios/` (preserved intact)
- **Bundle Identifier:** `com.abhaygaikwad.lifeOsAi` (`RunnerTests`: `com.abhaygaikwad.lifeOsAi.RunnerTests`)
- **Display Name:** `LIFE OS AI` (fixed in `app/ios/Runner/Info.plist` from `Life Os Ai`)
- **Dependencies:** All Flutter packages (`shared_preferences`, `http`, `intl`, `fl_chart`, `crypto`, `uuid`, `pdf`) support iOS.

## Build Steps on macOS with Xcode
1. Clone/copy repository onto a macOS machine with Xcode 15+ and CocoaPods installed.
2. Run:
   ```bash
   cd life_os_ai/app
   flutter pub get
   cd ios && pod install && cd ..
   open ios/Runner.xcworkspace
   ```
3. In Xcode → **Runner** → **Signing & Capabilities**: select your Apple Developer Team and verify Bundle Identifier `com.abhaygaikwad.lifeOsAi`.
4. Add custom app icon assets (`AppIcon.appiconset`) matching the generated Android/Web icons.
5. Build archive:
   ```bash
   flutter build ipa --release --dart-define=API_BASE_URL=https://YOUR_BACKEND_URL
   ```
6. Upload via **Xcode Organizer** or **Transporter** to TestFlight / App Store Connect.
7. Include App Privacy nutrition labels and in-app account deletion verification (`Profile → Delete Account`).
