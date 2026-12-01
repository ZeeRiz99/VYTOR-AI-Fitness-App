# VYTOR AI build log

Active build time per phase, in local time (PKT, UTC+5). Waiting for owner approval
between phases is **not** counted. Phases 1–2 were reconstructed from file and git timestamps.

| Phase | Start | End | Duration | Commit | Notes |
|---|---|---|---|---|---|
| 1 Environment | 2026-11-29 20:17 | 2026-11-29 20:40 | 23 min | none | Flutter 3.50.1 SDK clone, cmdline-tools (one interrupted download resumed), licenses, flutter doctor |
| 2 Design & architecture | 2026-11-29 20:43 | 2026-11-29 20:52 | 9 min | `687422a` | 9 docs + contrast checker (68/68 AA) |
| 3 Project setup | 2026-11-29 23:10 | 2026-11-30 00:21 | 71 min | see git log | Includes ~40 min of Android build time: a first Gradle build that failed after 18 min (AGP 9 flag) and a 22 min first successful build (NDK + CMake auto-install) |
| 4 Onboarding | 2026-11-30 04:05 | 2026-11-30 09:55 | 5 h 50 min | see git log | Domain + safety engine, Drift v2, 7 steps + splash/welcome/generation/summary, 41 new tests, 52 screenshots. Includes ~45 min of debugging (a real setState-during-build bug, a double-dispose in the Phase 3 reveal, test scrolling) and a ~10 min stuck parallel screenshot run |
| 5 Home and navigation | 2026-11-30 10:31 | 2026-11-30 12:58 | 2 h 27 min | see git log | Dashboard, water + weight logging, Progress chart, profile/settings, consents, export/wipe, edit plan, assistant placeholder; 16 new tests. ~25 min went to a test hang (Drift streams vs. fake clock), fixed with a shared helper |
| 6 Workout engine | 2026-11-30 14:30 | 2026-11-30 15:22 | 0 h 52 min | see git log | 140 exercises, 8 templates, generator + validator + overload + PRs, weekly plan, library, active workout with resume, summary, history; 37 new tests. Found and fixed a live-update bug (constant trigger query swallowed by Drift's de-duplication) |
| 7 Nutrition engine | 2026-11-30 15:45 | 2026-11-30 19:42 | 3 h 57 min | see git log | USDA SR Legacy download + generator script (165 foods with FDC ids), 73 recipes, meal planner with hard filters + scaling + swaps, grocery list, diary + custom foods, Nutrition tab, meal detail, Home integration; 29 new tests. Two real UI bugs fixed (grocery ink, loading flash) |
| 8 Backend and sync | 2026-12-01 09:20 | 2026-12-01 14:50 | 5 h 30 min | see git log | FastAPI + Postgres 16 (portable, no Docker: RAM), auth with rotation, validated sync for 20 tables, export/delete, content export, Flutter sync service + Account screen; 21 backend + 8 app tests + live e2e. Includes ~1 h of downloads and a slow machine (1.3–1.9 GB free RAM) |
| 9 Gemini AI coach | 2026-12-01 14:50 | 2026-12-01 15:08 | 0 h 18 min | see git log | Provider interface, Gemini REST provider (key in header), labelled demo provider, guardrail prompts, Pydantic schemas, validator (allergens/diet/limits/equipment/known ids/banned advice/kcal floor/referral, nutrition recomputed), retries + fallbacks + 30/h limit + consent gate, conversations + migration 2, coach chat UI; 18 backend + 9 app tests + live e2e. Real Gemini not called yet (no key) |
| 10 Progress analytics (part 1) | 2026-12-01 15:08 | 2026-12-01 15:28 | 0 h 20 min | see git log | fl_chart charts (weight 7-day average, weekly workouts/minutes, strength e1RM, consistency), tape measurements (schema v6 + server), milestones, honest empty states; 13 unit/storage + 6 widget tests, backend tape test, live e2e with tape. Photos and reminders wait on package approval |
| 10 Progress (part 2) | 2026-12-01 19:24 | 2026-12-01 19:50 | 0 h 26 min | see git log | Progress photos (private folder, consent, compare) and local reminders (workout on training days, water, meals); schema v7; Android desugaring + boot receivers + compileSdk 37; 8 new tests (205 total), 8 screenshots |

**Total build time so far:** 21 h 23 min (Phases 1–10). The photo work between Phases 3 and 4 (~1 h 30 min, 00:21–02:55 with gaps) is not counted in any phase.
