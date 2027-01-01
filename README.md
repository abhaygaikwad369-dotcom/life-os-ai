# LIFE OS AI

**An intelligent personal operating system for goals, habits, planning, analytics, finance, learning, health, journal, and projects.**

Developed by **Abhay Gaikwad** · Version `1.0.0`

## Repository Structure

```text
life_os_ai/
├── app/                     # Flutter 3.50 (Android + Web + iOS-ready architecture)
│   ├── lib/
│   │   ├── domain/          # Immutable models & pure calculation engines
│   │   ├── data/            # SharedPreferences persistence, REST API client, sample data, repository
│   │   └── ui/              # 10 themes, shared widgets, 5-tab AppShell, all feature screens
│   └── test/                # Unit, PDF, persistence, and widget tests
├── backend/                 # Node.js 22 + TypeScript + PostgreSQL + Gemini REST API
│   ├── migrations/          # 001_initial_schema.sql (20+ tables + Row-Level Security)
│   └── src/                 # Auth (scrypt/JWT/sessions), RLS store, Gemini provider, HTTP server & tests
├── docs/
│   ├── EXTERNAL_API_SETUP.md
│   ├── SECURITY_REPORT.md
│   └── USER_AND_DEPLOYMENT_GUIDE.md
├── docker-compose.yml       # PostgreSQL 16 + Backend container stack
└── .env.example             # Documented environment variable template (zero secrets)
```

## Primary Navigation (Mobile Bottom Bar / Desktop Sidebar)

1. **HOME** — Life Score ring, streaks, daily summary, quick actions, AI Assistant banner, customizable layout, Core Modules grid
2. **HABITS** — Daily/weekly/monthly/custom schedules, build/avoid polarity, pause/archive/resume, streaks, 35-day heatmap
3. **GOALS** — 11 categories, 6 horizons, automatic progress (capped at 100% + separate overachievement), milestones
4. **ANALYTICS** — Week/Month/Year line chart, Life Score pillar weights, INR snapshot, CSV & PDF reports
5. **PROFILE** — Achievements, **10 switchable themes**, Light/Dark/System mode, notifications, privacy/backend config, exports, About

Workspace modules accessible from Home & Desktop Sidebar: **Planner**, **AI Assistant**, **Focus Timer**, **Finance (₹)**, **Learning & Career**, **Health & Fitness**, **Journal & Notes**, and **Projects (List / Kanban / Deadlines)**.

## Honest External Dependency Status

- **`GEMINI_API_KEY`:** Not configured yet. The backend returns HTTP `503 AI_NOT_CONFIGURED` and the app never simulates AI responses. Configure it in `backend/.env` to activate AI immediately without rebuilding Flutter.
- **PostgreSQL:** Full migration & RLS schema included (`backend/migrations/001_initial_schema.sql`). Run via Docker Compose or any PostgreSQL 16 host.
- **Google Sign-In / Cloud Run:** Requires selecting a Google Cloud project and configuring OAuth client IDs (see `docs/EXTERNAL_API_SETUP.md`).
- **iOS Store Build:** Flutter project includes `ios/` directory; App Store builds require macOS/Xcode.
