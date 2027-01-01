#!/usr/bin/env bash
set -euo pipefail

# LIFE OS AI — Guarded Google Cloud Run Deployment Script (Backend + Flutter Web)
# Refuses to run without explicit GCP_PROJECT_ID, CORS_ORIGIN, and CONFIRM_DEPLOY=yes.
# Uses Artifact Registry (not deprecated gcr.io) and Secret Manager references.
# Usage: GCP_PROJECT_ID=my-proj REGION=asia-south1 CORS_ORIGIN=https://your-web-domain CONFIRM_DEPLOY=yes ./scripts/deploy_cloud_run.sh

GCP_PROJECT_ID="${GCP_PROJECT_ID:?Set GCP_PROJECT_ID}"
REGION="${REGION:-asia-south1}"
CONFIRM_DEPLOY="${CONFIRM_DEPLOY:-no}"
CORS_ORIGIN="${CORS_ORIGIN:?Set CORS_ORIGIN=https://your-web-domain}"
AR_REPO="${AR_REPO:-lifeos}"

if [ "$CONFIRM_DEPLOY" != "yes" ]; then
  echo "ABORT: Pass CONFIRM_DEPLOY=yes to authorize Cloud Run deployments (may incur billing)." >&2
  exit 1
fi

case "$CORS_ORIGIN" in
  https://*) ;;
  *)
    echo "ABORT: Production CORS_ORIGIN must start with https:// (got: $CORS_ORIGIN)" >&2
    exit 1
    ;;
esac

for secret in lifeos-db-url lifeos-jwt-secret lifeos-gemini-key; do
  if ! gcloud secrets describe "$secret" --project="$GCP_PROJECT_ID" --quiet >/dev/null 2>&1; then
    echo "ABORT: Missing Secret Manager secret '$secret' in project '$GCP_PROJECT_ID'." >&2
    echo "Create it first with: printf '%s' '<VALUE>' | gcloud secrets create $secret --data-file=- --project=$GCP_PROJECT_ID" >&2
    exit 1
  fi
done

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

echo "Deploying backend to Cloud Run ($GCP_PROJECT_ID / $REGION)..."
gcloud run deploy lifeos-backend \
  --project="$GCP_PROJECT_ID" \
  --source=./backend \
  --region="$REGION" \
  --allow-unauthenticated \
  --quiet \
  --set-env-vars="NODE_ENV=production,STORAGE_MODE=postgres,CORS_ORIGIN=$CORS_ORIGIN" \
  --set-secrets="DATABASE_URL=lifeos-db-url:latest,JWT_SECRET=lifeos-jwt-secret:latest,GEMINI_API_KEY=lifeos-gemini-key:latest"

BACKEND_URL="$(gcloud run services describe lifeos-backend --project="$GCP_PROJECT_ID" --region="$REGION" --format='value(status.url)' --quiet)"
echo "Backend live at: $BACKEND_URL"

echo "Ensuring Artifact Registry repository '$AR_REPO' exists..."
gcloud artifacts repositories describe "$AR_REPO" --project="$GCP_PROJECT_ID" --location="$REGION" --quiet >/dev/null 2>&1 || \
  gcloud artifacts repositories create "$AR_REPO" --project="$GCP_PROJECT_ID" --location="$REGION" --repository-format=docker --quiet

echo "Building Flutter Web pointing to $BACKEND_URL..."
cd "$ROOT/app"
flutter build web --release --dart-define="API_BASE_URL=$BACKEND_URL"

cd "$ROOT"
IMAGE="$REGION-docker.pkg.dev/$GCP_PROJECT_ID/$AR_REPO/lifeos-web:latest"
gcloud auth configure-docker "$REGION-docker.pkg.dev" --quiet
docker build -f web_deploy/Dockerfile -t "$IMAGE" .
docker push "$IMAGE"

gcloud run deploy lifeos-web \
  --project="$GCP_PROJECT_ID" \
  --image="$IMAGE" \
  --region="$REGION" \
  --allow-unauthenticated \
  --quiet

WEB_URL="$(gcloud run services describe lifeos-web --project="$GCP_PROJECT_ID" --region="$REGION" --format='value(status.url)' --quiet)"
echo "Web app live at: $WEB_URL"
echo "Verifying live endpoints..."
curl -fsS "$BACKEND_URL/health" && echo
curl -fsS "$BACKEND_URL/api/health/ready" && echo
curl -fsS "$BACKEND_URL/api/ai/health" && echo
