#!/usr/bin/env bash
set -euo pipefail

# LIFE OS AI — Turnkey Production Signed APK + AAB Release Builder
# Usage: API_BASE_URL=https://api.yourdomain.com ./scripts/build_production_release.sh

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP_DIR="$ROOT/app"
KEY_PROPS="$APP_DIR/android/key.properties"
BT="${ANDROID_HOME:-/opt/android-sdk}/build-tools/36.0.0"

API_BASE_URL="${API_BASE_URL:?Set API_BASE_URL=https://your-backend-url}"
case "$API_BASE_URL" in
  https://*) ;;
  *)
    echo "ABORT: Production API_BASE_URL must start with https:// (got: $API_BASE_URL)" >&2
    exit 1
    ;;
esac

if [ ! -f "$KEY_PROPS" ]; then
  echo "ABORT: $KEY_PROPS not found. Run ./scripts/generate_android_keystore.sh first." >&2
  exit 1
fi

cd "$APP_DIR"
flutter clean
flutter pub get
flutter analyze
flutter test
flutter build web --release --dart-define="API_BASE_URL=$API_BASE_URL"
flutter build apk --release --dart-define="API_BASE_URL=$API_BASE_URL"
flutter build appbundle --release --dart-define="API_BASE_URL=$API_BASE_URL"

APK="$APP_DIR/build/app/outputs/flutter-apk/app-release.apk"
AAB="$APP_DIR/build/app/outputs/bundle/release/app-release.aab"

echo "=== VERIFYING PACKAGE METADATA, SIGNING & 16KB ALIGNMENT ==="
"$BT/aapt2" dump badging "$APK" | grep -E "^(package:|targetSdkVersion:|application-label:|native-code:)"
"$BT/apksigner" verify --verbose --print-certs "$APK"
"$BT/zipalign" -c -P 16 4 "$APK" && echo "zipalign 16KB check: PASSED"

echo "=== SCANNING APK BINARY FOR SECRETS & LOCALHOST ==="
python3 - "$APK" <<'PY'
import re, sys, zipfile
apk = sys.argv[1]
bad = []
with zipfile.ZipFile(apk) as z:
    for name in z.namelist():
        if name.endswith('libapp.so') or name.startswith('assets/flutter_assets/'):
            data = z.read(name)
            if re.search(rb'AIza[0-9A-Za-z_-]{20,}', data):
                bad.append(f'SECRET:{name}')
            if b'http://localhost:8080' in data:
                bad.append(f'LOCALHOST:{name}')
if bad:
    print("ABORT: Forbidden content found in APK:", bad, file=sys.stderr)
    sys.exit(1)
print("Binary scan clean: zero Gemini keys, zero localhost URLs.")
PY

echo "=== CHECKSUMS ==="
sha256sum "$APK" "$AAB"
echo "✓ Production signed Web + APK + AAB ready!"
