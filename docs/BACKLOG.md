# VYTOR AI backlog and known limits

Each phase logs its known limits here. All of them are fixed or consciously documented after
the last build phase (Phase 12), per the owner's working rule.

## Open
| # | Since | Limit | Plan |
|---|---|---|---|
| 1 | P1 | Laptop has 7.8 GB RAM; emulator + VS Code + Docker together is tight | Test on the physical phone; start Docker only in Phase 8 |
| 2 | P1 | Local Python is 3.14 (very new) | Backend runs Python 3.12 in Docker |
| 4 | P2 | Exercise demo media: no ready-made open library matches the design | Phase 6: vector illustrations / openly licensed images, credited in `docs/CREDITS.md` |
| 5 | P2 | AI assistant is online-only | MVP shows an honest "arrives with online mode" screen; deterministic swaps work offline |
| 6 | P2 | iOS cannot be built on Windows | Phase 12: written instructions for a Mac/CI build |
| 8 | P3 | Native Android launch screen is the default (white/black) before Flutter draws. Phase 4 added the animated Flutter splash, but the brief moment before Flutter starts is still the default | Phase 12: branded native splash in both brightness modes (needs `flutter_native_splash`, not in the approved package list → ask the owner first) |
| 9 | P3 | Debug APK is 169 MB (all CPU types + debug runtime) | Normal for debug; release build per-ABI/AAB in Phase 12 should be far smaller (target < 40 MB) |
| 10 | P3 | First Android build takes ~20 min (Gradle installed NDK + CMake for SQLite) | One-time; later builds use the cache |
| 11 | P3 | CI workflow written but not run yet (no GitHub remote); Phase 8 added a backend job with Postgres | Runs once the repo is pushed to GitHub (owner decides when) |
| 12 | P3 | Owner wants an easy way to try the app without USB | Options agreed for later: slim release APK shared via Drive/WhatsApp (real device), and a web preview link for portfolio/client demos (around Phase 5–7) |

| 13 | P4 | "Foods to avoid" (ONB-7) picker not built yet; the engine already honours `avoid_food_ids` | Phase 11: food search picker in onboarding and settings |
| 14 | P4 | Onboarding answers live in memory until the last step; if Android kills the app mid-onboarding, the user starts again at Welcome | Phase 5: persist the draft to Drift (or accept: the flow takes ~3 min) |
| 15 | P4 | Preferred training days aren't asked up front (the weekly plan can be rearranged by drag since Phase 6) | Optional: ask in onboarding later |
| 17 | P4 | Screenshot tests hang if both files run in parallel | Always run them with `--concurrency=1` (documented in both test files) |
| 18 | P4 | Free CC0 hero photos are only 960 px wide, slightly soft in the Home photo box on 3× phones | Owner may supply higher-res Pexels/Unsplash photos (≥ 1200 × 1350); swap takes minutes |
| 21 | P5 | Consents are recorded but nothing uses them yet | Enforced when the features arrive (photos, Health Connect, AI) |
| 22 | P5 | Widget tests that open a Drift database must close it with `closeDb(tester, db)` (plain `db.close()` hangs under the fake clock once live queries exist) | Helper in `test/helpers/pump_themed.dart`; keep using it |
| 23 | P6 | Bodyweight overload adds +2 reps (capped at 30); switching to a harder progression variant after 20 reps isn't automatic yet | Phase 11 (polish): use the "harder" alternative as the next variant |
| 24 | P6 | The rest countdown restarts from zero after the app is killed (the session, sets and timer are restored) | Accept, or persist the rest end time in Phase 11 |
| 25 | P6 | Exercise and program content ships as typed Dart data (content_version 1), not Drift tables | Phase 8 can sync content versions from the server if needed |
| 26 | P7 | Paneer isn't in USDA SR Legacy, so no paneer dishes yet (no substitute under a false name) | Add from a documented source (e.g. IFCT 2017) with source id |
| 27 | P7 | The week's meal plan keeps the targets it was built with; a new weigh-in updates targets from the next week (Edit plan rebuilds immediately) | Option to rebuild the rest of the week after a big target change |
| 28 | P7 | Custom foods are diary-only and never auto-planned (so user-entered allergen data never affects safety filters) | By design; revisit if users ask to plan with them |
| 29 | P7 | Some days land just outside ±5 % kcal because whole units (rotis, eggs) round; tests require ≥ 90 % of days within 5 % | Finer portion steps or a balancing side item |
| 30 | P8 | Password-reset emails aren't sent yet (tokens are created and work; no mail provider) | Pick a provider at deploy time (Phase 12) |
| 31 | P8 | Rate limiter is in-memory (one API process) | Redis when running more than one instance |
| 32 | P8 | Server-side plan generation, grocery, progress summary and photo routes from API.md aren't built; the device generates plans and syncs them | Build where the AI needs them (Phase 9) or with analytics (Phase 10) |
| 34 | P8 | Docker Compose stack not run locally (RAM); the same API + Postgres 16 is verified with portable Postgres and in CI | Run `docker compose up` once at deploy time |
| 35 | P9 | AI `meal-substitutions`, `weekly-summary` and `schedule-adjust` routes not built; the app UI uses chat only (meal ideas, alternatives and explain exist as API routes) | Wire into meal/exercise screens in Phase 10, or after the owner tries chat |
| 36 | P9 | Real Gemini not yet called: no API key on this machine. Demo provider answers are labelled "Demo AI" | Owner adds `GEMINI_API_KEY` to `backend/.env`; run one live chat and the e2e test |
| 37 | P9 | Chat history is per app session on the phone (server keeps every thread); no thread list screen yet | Add a history sheet using `GET /ai/conversations` |
| 38 | P9 | Text safety filters are keyword based (banned advice, daily kcal below floor, symptom words) | Review wording against real Gemini output; add cases as found |
| 40 | P10 | "Planned workouts done" uses the plan days' completion; sessions started outside the plan count in Training but not in consistency | By design; revisit if users train off-plan a lot |
| 41 | P10 | Health Connect (steps) not started | Post-MVP, or with the `health` package if approved |
| 43 | P10 | Reminders are scheduled at a fixed UTC time (the device's zone name needs another package, `flutter_timezone`). Correct in zones without daylight saving (e.g. Pakistan); would drift by 1 h across a DST change | Add `flutter_timezone` if the app ships to DST countries |
| 44 | P10 | Progress photos are device-only; the `cloud_photo_upload` consent exists but upload isn't built | Build with storage (S3/GCS) after launch, behind that consent |
| 45 | P10 | Android compileSdk raised to 37 (needed by flutter_local_notifications 23); targetSdk unchanged | Check Flutter's default before release (Phase 12) |

## Post-MVP (section 13 of the brief)
Health Connect / Apple Health, wearables, push notifications, barcode scanning, food photo
recognition, exercise videos, opt-in cycle-aware insights, home-screen widgets, English/Urdu.

## Closed
| # | Limit | Resolution |
|---|---|---|
| 33 | Signing into a different account on the same phone merges that account with the local data | Phase 11: the Account screen asks keep or replace before the first sync with a different account; tested both ways |
| 42 | `workout_repository_test` "week rollover" failed once in a full run under load, passes alone and on rerun (flaky, pre-existing) | Phase 11: not timing. The carry-over let an untrained duplicate of an exercise overwrite the trained one's progress; fixed, regression test added, 8/8 reruns green |
| 20 | Server export and delete | Phase 8: `GET /v1/users/me/export`, `DELETE /v1/users/me` (24 h purge) |
| 3 | Food values from USDA FDC with source ids | Phase 7: 165 foods generated from SR Legacy with FDC ids; energy sanity test in CI |
| 19 | Daily ring without meals | Phase 7: calories eaten count in `dailyProgress` |
| 16 | Editing the profile not reachable from the UI | Phase 5: Profile → Edit goals and plan |
| 7 | Not yet run on a real device | 2026-11-30: owner installed the slim release APK on their phone; light/dark and the Women palette confirmed good |
| 12 (part) | Easy way to try the app without USB | Slim release APK via `flutter build apk --release --split-per-abi --flavor dev -t lib/main_dev.dart` (arm64 20.8 MB), copied to `D:\Projects\Releases\VYTOR-AI\`. Web preview link still planned for Phase 5–7 |
