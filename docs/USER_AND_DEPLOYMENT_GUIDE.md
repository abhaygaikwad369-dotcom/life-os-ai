# LIFE OS AI — Installation, Deployment & User Guide

Developed by **Abhay Gaikwad**

## 1. Local Development Setup

### Prerequisites
- Flutter 3.47+ (built & verified on **Flutter 3.50.0 / Dart 3.14.0**)
- Node.js 20+ (verified on **Node.js v22.23.5**)
- Android SDK (platforms 34–36, Java 17–21)
- PostgreSQL 16 (or Docker Desktop / Compose)

### Start Backend + PostgreSQL
```bash
cd life_os_ai
cp .env.example .env
# Edit .env: set JWT_SECRET=$(openssl rand -hex 32) and optional GEMINI_API_KEY
docker compose up -d
```

Or run the backend directly:
```bash
cd life_os_ai/backend
npm install
npm run build
STORAGE_MODE=postgres DATABASE_URL=postgresql://... JWT_SECRET=... npm start
```

### Run Flutter App (Web / Android)
```bash
cd life_os_ai/app
flutter pub get
flutter run -d chrome      # Responsive Web
flutter run                # Connected Android device/emulator
```

## 2. Production Build Commands

```bash
cd life_os_ai/app
flutter build web --release
flutter build apk --release
flutter build appbundle --release
```

## 3. Quick User Guide

1. **First Launch:** Choose **Create Account** (Local Device or Cloud API), **Sign In**, or **Quick Start on This Device**.
2. **Optional Sample Data:** On an empty Home dashboard, tap **Load Sample Data** to explore Civil Engineering syllabus goals, habits, ₹ finance charts, workouts, notes, and projects. Clear anytime in **Profile → Data & Export**.
3. **5 Primary Tabs (Bottom Nav on Mobile / Sidebar on Desktop):**
   - **Home:** Life Score ring, streaks, quick actions, today's habits & priorities, AI Assistant shortcut, Core Modules grid, and customizable section reordering (top-right dashboard icon).
   - **Habits:** Daily/Weekly/Monthly/Custom weekday habits, build/avoid polarity, pause/archive/resume, streaks, and 35-day completion heatmap. Unscheduled days are never counted as missed.
   - **Goals:** 11 categories, 6 horizons, automatic progress capped at 100% (overachievement displayed separately), milestones checklist, and status management.
   - **Analytics:** Week/Month/Year consistency line chart, Life Score pillar breakdown with customizable weights, monthly INR financial snapshot, deterministic observations, and **PDF + CSV** report export.
   - **Profile:** Real achievements, **10 switchable themes** + Light/Dark/System mode, notifications, AI privacy & backend URL settings, JSON/CSV exports, subscription plan info, account deletion, and About.
4. **Workspace Modules (via Home Grid or Desktop Sidebar):**
   - **Planner** (Daily/Weekly/Monthly/Yearly vision + tasks)
   - **AI Assistant** (Backend Gemini integration with explicit `GEMINI_API_KEY` status + conversation history)
   - **Focus Timer** (Pomodoro / Study / Break timer + manual focus & distraction logs)
   - **Finance (₹)** (Income/Expenses/Savings, PieChart breakdown, Emergency Fund, Debt, Subscriptions)
   - **Learning & Career** (Civil Engineering 6-subject template, study hours, mock tests, job tracker)
   - **Health & Fitness** (Workouts, water, sleep, steps, weight chart, rest days — general wellness only)
   - **Journal & Notes** (Daily reflections, quick notes, ideas, reviews, search, tags, favorites)
   - **Projects** (List, Kanban board, Deadlines view, milestones, budgets)
