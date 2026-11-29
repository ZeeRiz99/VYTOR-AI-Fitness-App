# VYTOR AI development checklist

Legend: `[x]` done and verified · `[ ]` to do · `(→ n)` lands in phase *n*.
Each phase ends with a session report and the owner's go-ahead before the next phase starts.

## Phase 1: Environment ✅ (2026-11-29)
- [x] Windows 11 Pro 26300, VS Code, Git 2.55, GitHub CLI, Node 24, Python 3.14, Docker 29
- [x] Flutter 3.50.1 / Dart 3.14.0 installed at `D:\dev\flutter`; pub cache on D:
- [x] Android SDK (`D:\dev\AndroidStudio\Sdk`): platforms 35, 36.1; cmdline-tools installed; licenses accepted
- [x] JDK: Android Studio JBR 21 (`JAVA_HOME` set)
- [x] VS Code Dart + Flutter extensions
- [x] `flutter doctor` green for Android (Visual Studio warning = Windows desktop only, not needed)
- [x] Framework decision: **Flutter** (owner confirmed)
- [ ] Physical Android phone connected with USB debugging (owner)

## Phase 2: Product design and architecture ✅ (2026-11-29)
- [x] Requirements with IDs, personas, safety rules → `docs/REQUIREMENTS.md`
- [x] User journeys J1–J7 and navigation map + route table → `docs/REQUIREMENTS.md`
- [x] Design tokens for the 4 themes, motion spec, components, states → `docs/DESIGN_SYSTEM.md`
- [x] WCAG AA check: 68/68 pairs pass; 4 light accents adjusted → `scripts/contrast_check.py`
- [x] Architecture: app layers, engines, sync, AI pipeline, backend, CI, flavors → `docs/ARCHITECTURE.md`
- [x] Database schema (31 domain tables + device tables) → `docs/DATABASE.md`
- [x] API outline → `docs/API.md`
- [x] Git repo initialised, `.gitignore`, README
- [ ] Owner approves companion packages (`docs/ARCHITECTURE.md` §8) (start of Phase 3)

## Phase 3: Project setup ✅ (2026-11-30)
- [x] `flutter create` in `app/` (app id `com.vytor.ai`, Android + iOS only). Flutter 3.50 template uses `material_ui` (`flutter/material.dart` is deprecated since 3.47)
- [x] Flavors dev/prod: Android productFlavors (`com.vytor.ai.dev` "VYTOR AI Dev" / `com.vytor.ai` "VYTOR AI"), `main_dev.dart` / `main_prod.dart`, `--dart-define=API_BASE_URL`
- [x] `very_good_analysis` 11 lints; `flutter analyze` = **No issues found**
- [x] Packages added (only what Phase 3 uses); `build_runner` generates Riverpod + Drift code
- [x] Bundled fonts (Sora 600/700, Inter 400–700), SHA-256 verified, OFL licences in the app's licence page
- [x] Theme system: `AppColors` / `AppSpacing` / `AppTypography` ThemeExtensions + `AppRadius`; `buildTheme(SplitMode, Brightness)` (cached)
- [x] Split toggle with circular reveal (450 ms, easeInOutCubic) + reduce-motion cross-fade + haptic
- [x] Theme controls: header sun/moon morph button + Light/Dark/System selector in Profile
- [x] Split + theme persisted in Drift `user_settings`; restart verified by test
- [x] go_router `StatefulShellRoute` (5 tabs, fade-through, each tab keeps its stack) + shared-axis push transition
- [ ] Onboarding redirect guard (→ Phase 4, needs a profile)
- [x] Drift database with migration strategy + sync columns (seed importer → Phase 6 with the first seed data)
- [x] dio client: retry with backoff/jitter (idempotent only), timeouts, redacted dev logging (auth interceptor → Phase 8)
- [x] Core widgets: VCard, VButton, VChip, VSegmented, VProgressRing, VEmptyState, VSkeleton, VErrorState, VSplitToggle, VThemeButton/Selector, VScreen
- [x] Dev-only design gallery (hidden in prod builds; test verifies)
- [x] Tests: **40 passing**. Gallery in 4 themes × 3 sizes (360 / 390 / 820 dp), WCAG AA on real theme objects, 48 dp tap targets + labels, persistence across restart, retry rules, tab navigation, tab overlap regression, Split switch end-to-end
- [x] Screenshot tool (`test/screenshots`, opt-in) → `docs/screenshots/phase3/` (12 images, 4 themes)
- [x] CI workflow: format + analyze + test + debug APK artifact + contrast check
- [x] Debug APK builds (`app-dev-debug.apk`)
- [x] Runs on the physical phone: owner installed the slim release APK (20.8 MB, arm64) on 2026-11-30 and confirmed both themes and the Women palette look good

## Phase 4: Onboarding
- [ ] Splash + Welcome
- [ ] Steps 1–7 with progress bar, back, skip, validation, unit conversion
- [ ] Safety screen → conservative mode
- [ ] Step 8 plan generation with real steps, then the summary (engines wired in 6/7)
- [ ] Profile persisted to Drift; guard routes to Home once complete
- [ ] Tests: validation, unit conversion, conservative-mode switch

## Phase 5: Home and navigation
- [ ] Bottom nav (5 tabs) + assistant FAB (honest "coming with online mode" screen until Phase 9)
- [ ] Home: greeting, Split toggle, daily ring, today's workout card, calories/protein/macros, water, weekly goal, streak, next meal, rule-based insight
- [ ] Empty / loading / error states with real data only
- [ ] Profile + settings: edit profile, Split, theme, units, BMR formula, consents screen, disclaimer, about, licences
- [ ] Local data export (JSON via share sheet) + local delete (wipe)
- [ ] Weight log (feeds Home + Progress)
- [ ] Widget tests in all 4 themes

## Phase 6: Workout engine
- [ ] Seed: ≥ 120 exercises (instructions, mistakes, safety, contraindications, alternatives)
- [ ] Seed: 8 program templates × variants (gym/home/bodyweight) × 2–6 days
- [ ] Exercise library: search + filters + detail
- [ ] Program generator (selection, layout, validator, slot fill, prescription, duration fit)
- [ ] Weekly plan: day selector, rest styling, mark complete, drag reschedule
- [ ] Workout detail + swap exercise
- [ ] Active workout: timer, set logging, rest ring, prev/next, pause/resume, pain flow, state restore after app kill
- [ ] Summary: duration, sets, volume, PRs, rating
- [ ] Progressive overload at week rollover
- [ ] History + PRs
- [ ] Unit tests: generator (all day counts × environments), consecutive-muscle validator, limitation exclusion, duration fit, overload rules, PR detection

## Phase 7: Nutrition engine
- [ ] Seed: ≥ 150 foods (incl. South Asian) with source ids; ≥ 60 recipes
- [ ] Target calculator (BMR, TDEE, adjustment, floors, weekly-loss cap, macros, water)
- [ ] Meal plan generator with hard filters + scaling
- [ ] Meal detail, swap (±10%), food diary + custom foods, water
- [ ] Weekly meal calendar + grocery list
- [ ] "Estimate" labels everywhere
- [ ] Unit tests: formulas, calorie floors, deficit cap, weekly-loss cap, conservative mode, allergy/diet filters (no violations across all seeds), swap tolerance, scaling bounds
- [ ] **MVP check:** the full journey works in airplane mode on the phone

## Phase 8: Backend and sync
- [ ] FastAPI scaffold, config, redacting logger, health route
- [ ] Docker Compose (api + Postgres 16), `.env.example`
- [ ] SQLAlchemy models + Alembic migrations for `docs/DATABASE.md`
- [ ] Seed script from `app/assets/data`
- [ ] Auth: register/login/refresh rotation/logout, argon2id, rate limits
- [ ] Routes from `docs/API.md` (services hold logic)
- [ ] Sync push/pull + app sync service + first-sign-in migration
- [ ] Server export + delete
- [ ] pytest + ruff in CI

## Phase 9: Gemini AI
- [ ] Provider interface + Gemini provider (model configurable)
- [ ] System guardrails + task prompts; Pydantic output schemas
- [ ] Validation pipeline (allergens, floors, limitations; nutrition recomputed by code)
- [ ] Timeouts, retries, per-user rate limit, fallback
- [ ] Assistant chat UI + suggested prompts + "AI-generated: estimates" badge
- [ ] Tests: invalid JSON, allergen violation, timeout, rate limit, offline

## Phase 10: Progress analytics, notifications, integrations
- [ ] Charts: weight, measurements, frequency, strength per exercise, training time, adherence
- [ ] Milestones
- [ ] Progress photos (consent, on-device, optional cloud)
- [ ] Local notifications: workout, water, meals
- [ ] Optional: Health Connect (steps) behind consent

## Phase 11: Testing
- [ ] Unit coverage of all engines ≥ 90%
- [ ] Widget/golden tests for key screens in all 4 themes
- [ ] API tests, auth, privacy (export/delete), AI failure, offline/poor network
- [ ] Screen sizes 360 dp → tablet; text scale 1.3×; TalkBack pass
- [ ] Performance profile (60 fps) on the phone

## Phase 12: Release and portfolio
- [ ] App icon, native splash
- [ ] Release signing (key outside the repo), APK + AAB
- [ ] iOS build instructions
- [ ] Screenshots: every key screen × 4 themes, framed for the portfolio
- [ ] Demo video incl. the Split toggle reveal
- [ ] README, architecture + API docs, portfolio case study
- [ ] `docs/BACKLOG.md` known limits fixed or documented
