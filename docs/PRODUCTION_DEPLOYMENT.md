# LIFE OS AI — Production Deployment Guide (Web + Backend + PostgreSQL)

## Recommended Production Architecture

- **Frontend (Web):** Compiled Flutter Web (`app/build/web`) served over HTTPS via Nginx ([web_deploy/Dockerfile](file:///home/antigravity/life_os_ai/web_deploy/Dockerfile)) on Cloud Run, Cloudflare Pages, or Docker hosting.
- **Backend API:** Node.js 22 + TypeScript ([backend/Dockerfile](file:///home/antigravity/life_os_ai/backend/Dockerfile)) running as non-root `node` user on Cloud Run or Docker host.
- **Database:** Managed PostgreSQL 16 (Cloud SQL, Neon, RDS, or secured private VM) — **never** publicly exposed without TLS and firewall restrictions.

## Option A — Docker Compose (Single Server / Staging)

```bash
cd life_os_ai
cp backend/.env.example .env
# Edit .env with strong unique passwords and JWT_SECRET (openssl rand -hex 32)
docker compose up -d --build
docker compose ps
curl -s http://127.0.0.1:8080/api/health/ready
```

Note: `docker-compose.yml` binds PostgreSQL and Backend strictly to `127.0.0.1`. Place a TLS reverse proxy (Caddy / Nginx / Cloudflare Tunnel) in front for public HTTPS traffic.

## Option B — Google Cloud Run (Requires Selected GCP Project + Billing)

> No paid cloud resources were created automatically in this environment.

```bash
# 1. Select your GCP project
gcloud config set project YOUR_PROJECT_ID

# 2. Build & deploy Backend API (keep secrets in Secret Manager)
gcloud run deploy lifeos-backend \
  --source ./backend \
  --region asia-south1 \
  --allow-unauthenticated \
  --set-env-vars "NODE_ENV=production,STORAGE_MODE=postgres,CORS_ORIGIN=https://YOUR_WEB_DOMAIN" \
  --set-secrets "DATABASE_URL=lifeos-db-url:latest,JWT_SECRET=lifeos-jwt-secret:latest,GEMINI_API_KEY=lifeos-gemini-key:latest"

# 3. Build Flutter Web pointing to the real HTTPS backend URL
cd app
flutter build web --release --dart-define=API_BASE_URL=https://YOUR_BACKEND_URL

# 4. Deploy Flutter Web container
cd ..
docker build -f web_deploy/Dockerfile -t gcr.io/YOUR_PROJECT_ID/lifeos-web .
docker push gcr.io/YOUR_PROJECT_ID/lifeos-web
gcloud run deploy lifeos-web \
  --image gcr.io/YOUR_PROJECT_ID/lifeos-web \
  --region asia-south1 \
  --allow-unauthenticated
```

## Verification Checklist After Deploy
- `GET /api/health` returns `200` and `"status": "ok"`.
- `GET /api/health/ready` returns `200` and `"databaseReady": true`.
- `GET /api/ai/status` reports `"configured": true` once `GEMINI_API_KEY` is attached.
- Confirm HTTPS redirects, HSTS header, and strict `CORS_ORIGIN` (no `*` in production).
