# VYTOR AI: case study

![VYTOR AI](portfolio/1-hero.png)

## The brief
Build a premium fitness and nutrition app that creates a personal weekly workout program and
meal plan, tracks progress, and adds AI guidance, with two designed experiences (Men and Women)
in light and dark. It had to be safe by default, private by design, and usable with no internet.

## What I built
- **Flutter app (Android, iOS-ready).**
  - Onboarding with a safety screen.
  - Workout plan with live set logging and progressive overload.
  - Meal plan built from 165 USDA foods and 73 recipes, plus a grocery list.
  - Progress charts, measurements, private progress photos and milestones.
  - Reminders.
  - An AI coach chat.
  - Optional account with two-way sync.
- **FastAPI backend.**
  - PostgreSQL storage.
  - Rotating refresh tokens (reuse revokes the whole family) and argon2id passwords.
  - Validated sync of 20 tables with last-write-wins.
  - Data export and account deletion.
  - Gemini behind a provider interface.
- **Split Mode.**
  - 4 hand-tuned themes, all of them meeting WCAG AA contrast.
  - A circular colour-reveal transition between modes.

![Split Mode](portfolio/2-split-mode-themes.png)

## Key decisions
| Problem | Decision |
|---|---|
| AI can invent unsafe advice | AI never decides anything that matters. Plans, calorie targets and limits come from tested rules. Every AI answer is re-checked in code: allergens, diet, injuries, equipment, known ids only, no crash diets, nothing under the calorie floor, and pain triggers a referral to a professional. Nutrition is recalculated from the food database. If the model fails, the user gets a safe built-in answer. |
| Fitness apps break offline | Offline-first. Drift (SQLite) holds everything, and the server is an optional mirror. Sync pulls before it pushes, rejects stale rows, and validates every row against a strict schema. |
| Health data is sensitive | Minimal fields, explicit consents (AI, photos), photos never uploaded, export and 24-hour hard delete, logs redact emails and tokens, the Gemini key stays on the server, and safety answers are never stored. |
| Calorie advice can harm | Mifflin-St Jeor with a deficit capped at 20 % and 1 %/week, floors of 1,200 and 1,500 kcal, and a maintenance-only "conservative mode" for pregnancy, medical conditions or eating-disorder history. |

## Quality
- 218 app tests and 41 backend tests. 97.4 % coverage of the engine code.
- Every main screen is tested in all 4 themes at 360 dp with 1.3× text, on phone and tablet,
  against Flutter's accessibility guidelines.
- Live end-to-end tests run the app's sync and AI client against the real API and database.
- Testing found and fixed real bugs, for example:
  - Drift streams that never refreshed.
  - Progression lost when an exercise was planned on two days.
  - Account data mixing when a different account signed in on the same phone.

![Feature tour](portfolio/3-feature-tour.png)

## Stack
Flutter 3.50 · Riverpod 3 · go_router · Drift · dio · fl_chart · FastAPI · SQLAlchemy 2 ·
Alembic · PostgreSQL 16 · Pydantic v2 · Gemini (REST) · GitHub Actions.

## Build time
About 22 hours (22 h 13 min) of active work over 4 days, across 12 phases (see `BUILD_LOG.md`).
