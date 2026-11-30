# VYTOR AI backlog and known limits

Each phase logs its known limits here. All of them are fixed or consciously documented after
the last build phase (Phase 12), per the owner's working rule.

## Open
| # | Since | Limit | Plan |
|---|---|---|---|
| 1 | P1 | Laptop has 7.8 GB RAM; emulator + VS Code + Docker together is tight | Test on the physical phone; start Docker only in Phase 8 |
| 2 | P1 | Local Python is 3.14 (very new) | Backend runs Python 3.12 in Docker |
| 3 | P2 | Food values must come from USDA FDC or similar; curating ≥ 150 foods with source ids is manual work | Phase 7: curate with source ids, sanity-check kcal vs macros in CI |
| 4 | P2 | Exercise demo media: no ready-made open library matches the design | Phase 6: vector illustrations / openly licensed images, credited in `docs/CREDITS.md` |
| 5 | P2 | AI assistant is online-only | MVP shows an honest "arrives with online mode" screen; deterministic swaps work offline |
| 6 | P2 | iOS cannot be built on Windows | Phase 12: written instructions for a Mac/CI build |
| 8 | P3 | Native Android launch screen is the default (white/black) before Flutter draws. Phase 4 added the animated Flutter splash, but the brief moment before Flutter starts is still the default | Phase 12: branded native splash in both brightness modes (needs `flutter_native_splash`, not in the approved package list → ask the owner first) |
| 9 | P3 | Debug APK is 169 MB (all CPU types + debug runtime) | Normal for debug; release build per-ABI/AAB in Phase 12 should be far smaller (target < 40 MB) |
| 10 | P3 | First Android build takes ~20 min (Gradle installed NDK + CMake for SQLite) | One-time; later builds use the cache |
| 11 | P3 | CI workflow written but not run yet (no GitHub remote) | Runs once the repo is pushed to GitHub (owner decides when) |
| 12 | P3 | Owner wants an easy way to try the app without USB | Options agreed for later: slim release APK shared via Drive/WhatsApp (real device), and a web preview link for portfolio/client demos (around Phase 5–7) |

| 13 | P4 | "Foods to avoid" (ONB-7) has no picker yet: `avoid_food_ids` needs the food catalogue | Phase 7: food search picker in onboarding and settings |
| 14 | P4 | Onboarding answers live in memory until the last step; if Android kills the app mid-onboarding, the user starts again at Welcome | Phase 5: persist the draft to Drift (or accept: the flow takes ~3 min) |
| 15 | P4 | Preferred training days not asked (DB column exists). Name: done in Phase 5 | Phase 6: pick training days with the weekly program |
| 17 | P4 | Screenshot tests hang if both files run in parallel | Always run them with `--concurrency=1` (documented in both test files) |
| 18 | P4 | Free CC0 hero photos are only 960 px wide, slightly soft in the Home photo box on 3× phones | Owner may supply higher-res Pexels/Unsplash photos (≥ 1200 × 1350); swap takes minutes |
| 19 | P5 | Daily ring counts water only; "This week" shows 0 sessions and Home has no "Start Workout" yet, because workout and food logging don't exist yet | Phase 6 (workouts) and Phase 7 (meals) plug into `dailyProgress` and the week card |
| 20 | P5 | Export is local JSON only; delete is a local wipe | Phase 8: server export and account deletion |
| 21 | P5 | Consents are recorded but nothing uses them yet | Enforced when the features arrive (photos, Health Connect, AI) |
| 22 | P5 | Widget tests that open a Drift database must close it with `closeDb(tester, db)` (plain `db.close()` hangs under the fake clock once live queries exist) | Helper in `test/helpers/pump_themed.dart`; keep using it |

## Post-MVP (section 13 of the brief)
Health Connect / Apple Health, wearables, push notifications, barcode scanning, food photo
recognition, exercise videos, opt-in cycle-aware insights, home-screen widgets, English/Urdu.

## Closed
| # | Limit | Resolution |
|---|---|---|
| 16 | Editing the profile not reachable from the UI | Phase 5: Profile → Edit goals and plan |
| 7 | Not yet run on a real device | 2026-11-30: owner installed the slim release APK on their phone; light/dark and the Women palette confirmed good |
| 12 (part) | Easy way to try the app without USB | Slim release APK via `flutter build apk --release --split-per-abi --flavor dev -t lib/main_dev.dart` (arm64 20.8 MB), copied to `D:\Projects\Releases\VYTOR-AI\`. Web preview link still planned for Phase 5–7 |
