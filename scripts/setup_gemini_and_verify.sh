#!/usr/bin/env bash
set -euo pipefail

# LIFE OS AI — Turnkey Gemini API Activation & Verification Script
# Supports interactive prompt OR existing GEMINI_API_KEY env var.
# Does NOT print or leak your API key. Does NOT rebuild Flutter APK.

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ENV_FILE="$ROOT/backend/.env"
BACKEND_URL="${BACKEND_URL:-http://127.0.0.1:8080}"

if [ ! -f "$ENV_FILE" ]; then
  cp "$ROOT/backend/.env.example" "$ENV_FILE"
  chmod 600 "$ENV_FILE"
  echo "Created $ENV_FILE from template (chmod 600)."
fi

INPUT_KEY="${GEMINI_API_KEY:-}"
if [ -z "$INPUT_KEY" ] && [ -t 0 ]; then
  read -r -s -p "Enter your real GEMINI_API_KEY (input hidden, Enter to keep existing): " INPUT_KEY
  echo
fi

if [ -n "$INPUT_KEY" ]; then
  python3 - "$ENV_FILE" "$INPUT_KEY" <<'PY'
import sys, pathlib
p = pathlib.Path(sys.argv[1])
key = sys.argv[2].strip()
lines = p.read_text().splitlines()
out, replaced = [], False
for line in lines:
    if line.startswith("GEMINI_API_KEY="):
        out.append(f"GEMINI_API_KEY={key}")
        replaced = True
    else:
        out.append(line)
if not replaced:
    out.append(f"GEMINI_API_KEY={key}")
p.write_text("\n".join(out) + "\n")
PY
  chmod 600 "$ENV_FILE"
  echo "Updated GEMINI_API_KEY in backend/.env (value not logged)."
else
  echo "No new GEMINI_API_KEY supplied (env unset / non-interactive shell)."
fi

echo "Checking backend AI health at $BACKEND_URL/api/ai/health ..."
if curl -fsS "$BACKEND_URL/api/ai/health"; then
  echo
  echo "To run live verification after login, POST $BACKEND_URL/api/ai/verify with Authorization: Bearer <TOKEN>."
else
  echo "Backend not running yet. Start with: docker compose up -d --build"
fi
