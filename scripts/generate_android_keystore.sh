#!/usr/bin/env bash
set -euo pipefail

# LIFE OS AI — Interactive Android Release Upload Keystore Generator
# Refuses to overwrite any existing keystore or key.properties.

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
KEY_PROPS="$ROOT/app/android/key.properties"
KEYSTORE_PATH="${KEYSTORE_PATH:-$HOME/lifeos-upload-keystore.jks}"
KEY_ALIAS="${KEY_ALIAS:-upload}"

command -v keytool >/dev/null 2>&1 || { echo "ABORT: keytool not found." >&2; exit 1; }

if [ -f "$KEYSTORE_PATH" ]; then
  echo "ABORT: Keystore already exists at $KEYSTORE_PATH. Refusing to overwrite." >&2
  exit 1
fi
if [ -f "$KEY_PROPS" ]; then
  echo "ABORT: $KEY_PROPS already exists. Refusing to overwrite." >&2
  exit 1
fi
if [ ! -t 0 ]; then
  echo "ABORT: Run interactively in a terminal so passwords are entered hidden (never hardcoded)." >&2
  exit 1
fi

read -r -s -p "Choose a strong keystore password (min 8 chars, input hidden): " STORE_PW
echo
if [ "${#STORE_PW}" -lt 8 ]; then
  echo "ABORT: Password must be at least 8 characters." >&2
  exit 1
fi
read -r -s -p "Confirm keystore password: " STORE_PW_CONFIRM
echo
if [ "$STORE_PW" != "$STORE_PW_CONFIRM" ]; then
  echo "ABORT: Passwords do not match." >&2
  exit 1
fi

keytool -genkeypair -v \
  -keystore "$KEYSTORE_PATH" \
  -keyalg RSA \
  -keysize 2048 \
  -validity 10000 \
  -alias "$KEY_ALIAS" \
  -storepass "$STORE_PW" \
  -keypass "$STORE_PW" \
  -dname "CN=LIFE OS AI, O=Abhay Gaikwad, C=IN"

chmod 600 "$KEYSTORE_PATH"

cat > "$KEY_PROPS" <<EOF
storePassword=$STORE_PW
keyPassword=$STORE_PW
keyAlias=$KEY_ALIAS
storeFile=$KEYSTORE_PATH
EOF
chmod 600 "$KEY_PROPS"

echo "=== UPLOAD CERTIFICATE FINGERPRINTS (SAVE FOR OAUTH / PLAY SIGNING) ==="
keytool -list -v -keystore "$KEYSTORE_PATH" -alias "$KEY_ALIAS" -storepass "$STORE_PW" | grep -E "(Owner:|Valid from:|SHA1:|SHA256:)"

echo "✓ Keystore created at: $KEYSTORE_PATH (chmod 600)"
echo "✓ Config written to:   $KEY_PROPS (chmod 600, git-ignored)"
echo "IMPORTANT: Back up $KEYSTORE_PATH and passwords OFFLINE immediately!"
