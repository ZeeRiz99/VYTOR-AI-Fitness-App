# VYTOR AI architecture

```
D:\Projects\Fitness App\
  app/                 Flutter app (Android + iOS)
  backend/             FastAPI service (Phase 8+)
  docs/                requirements, design, architecture, DB, API, checklist, backlog, credits
  scripts/             tooling (contrast check, seed validation)
  .github/workflows/   CI
  README.md
```

One framework (Flutter). The backend is a separate service the app talks to over HTTPS. No
business rule lives only in the UI, and no API key ever ships in the app.

---

## 1. Mobile app

### 1.1 Layers (feature-first clean architecture)
```
app/lib/
  core/
    theme/        app_palettes.dart, app_colors.dart (ThemeExtension), app_spacing.dart,
                  app_typography.dart, build_theme.dart, theme_controller.dart
    router/       app_router.dart (go_router + ShellRoute), guards
    network/      dio_client.dart, interceptors (auth, retry, timeout, logging-redacted)
    storage/      app_database.dart (Drift), tables/, daos/, secure_store.dart
    constants/    env.dart (--dart-define), durations.dart
    utils/        units.dart, dates.dart, result.dart, id.dart (UUID)
    widgets/      V* design-system components (docs/DESIGN_SYSTEM.md §6)
  features/
    onboarding/ auth/ home/ workouts/ exercise_library/ nutrition/
    weekly_plan/ progress/ assistant/ profile/ settings/
      data/          models (freezed + json), datasources (local Drift / remote dio), repositories (impl)
      domain/        entities, repository interfaces, usecases, engine/ (pure Dart)
      presentation/  screens/, widgets/, providers/ (riverpod_generator)
  app.dart          MaterialApp.router + theme wiring
  main_dev.dart     flavor dev  → runApp(ProviderScope(overrides: devEnv))
  main_prod.dart    flavor prod
app/assets/
  data/   exercises.json, programs.json, foods.json, recipes.json, copy_men.json, copy_women.json
  fonts/  Sora, Inter (bundled; offline)
  images/ (openly licensed, see docs/CREDITS.md)
  lottie/
```

**Dependency rule:** `presentation → domain ← data`. `domain` imports no Flutter, Drift or dio,
so the engines are plain Dart and unit-test in milliseconds.

### 1.2 State and navigation
- **Riverpod** with `riverpod_generator` (`@riverpod`). Repositories are providers, and screens
  watch `AsyncValue`s, which gives the loading / data / error states for free.
- **go_router**: a `StatefulShellRoute.indexedStack` for the 5 tabs (each tab keeps its own stack).
  Full-screen routes (active workout, onboarding, assistant) sit outside the shell. A redirect
  guard sends users with no profile to `/welcome`.
- **Theme:** a `ThemeController` notifier holds `(SplitMode, ThemeModePref)`, persisted in the
  Drift `user_settings` row. `buildTheme(mode, brightness)` returns a `ThemeData` carrying
  `AppColors`, `AppSpacing`, `AppRadius` and `AppTypography` extensions.
- **Circular reveal:** an `Overlay` holds a snapshot of the old frame (`RepaintBoundary.toImage`)
  over the new theme and clips it with an expanding circle `CustomClipper` from the toggle's
  global centre (450 ms, `easeInOutCubic`). Under reduce motion it falls back to `AnimatedTheme`.

### 1.3 Offline-first data
- **Drift (SQLite)** is the source of truth on the device. The UI reads only from Drift
  streams, never directly from the network.
- Seed JSON (exercises, programs, foods, recipes) is imported into Drift on first launch and
  whenever its `content_version` increases.
- Every user-owned row has: `id` (UUID v4, generated on the device), `created_at`, `updated_at`,
  `deleted_at` (soft delete), and `sync_state` (`clean | dirty`). Seed content has `id` + `content_version`.

### 1.4 Sync (Phase 8)
1. On sign-in (or when back online), push every `dirty` row to `POST /v1/sync/push`, batched per table.
2. Pull with `GET /v1/sync/pull?since=<cursor>` → upsert the rows the server returns.
3. Conflict: **last-write-wins by `updated_at`** (server clock authoritative; the client sends
   its timestamp and the server re-stamps it on accept). Deletes are tombstones (`deleted_at`).
4. The first sign-in uploads the local profile and history (migration from the account-less MVP).
5. Sync runs in a background isolate-friendly service, triggered on app resume, after a
   workout finishes, and every 15 min while the app is open.

### 1.5 Networking
`dio` with:
- an **auth interceptor** that attaches the access token and, on 401, refreshes once (single-flight) and retries
- a **retry interceptor** for idempotent requests: 3 attempts with exponential backoff (0.5 s, 1 s, 2 s) plus jitter
- timeouts: connect 10 s, receive 20 s (AI 45 s)
- a logging interceptor in **dev only**, with bodies redacted (no health data, no tokens)

Tokens are kept in `flutter_secure_storage`; nothing else goes there.

### 1.6 Flavors
| | dev | prod |
|---|---|---|
| Entry | `main_dev.dart` | `main_prod.dart` |
| Android `applicationId` | `com.vytor.ai.dev` | `com.vytor.ai` |
| App name | VYTOR AI Dev | VYTOR AI |
| `API_BASE_URL` (`--dart-define`) | `http://10.0.2.2:8000` (emulator) / LAN IP (phone) | `https://api.<domain>` |

---

## 2. Workout engine (deterministic, `features/workouts/domain/engine/`)

### 2.1 Inputs
Goal (primary, secondary), experience, days/week (2–6), session length (20/30/45/60),
environment + equipment, limitations, Split Mode (featured ordering only), and the previous
week's logs + ratings.

### 2.2 Template selection
1. Keep the templates that support `days` and have a variant for the environment.
2. Score each one: `goalFit × 3 + experienceFit × 2 + splitFeatured × 1`.
   Split Mode adds at most 1 point. It changes **ordering**, never availability.
3. The highest score wins; ties break on template `priority`. The user can pick any other
   template from the plan screen.

> **As built (Phase 6):** score = goal fit × 3 + secondary-goal fit + experience fit × 2 +
> preferred day count. Split Mode is a **tie-breaker after priority** that only reorders the
> program list, so it can never change which programs are available or override journey J1
> (beginner fat loss → Full-Body Strength).

### 2.3 Weekly layout
Training days are placed on fixed spacing patterns, with Sunday a rest day by default:

| Days | Pattern |
|---|---|
| 2 | Mon, Thu |
| 3 | Mon, Wed, Fri |
| 4 | Mon, Tue, Thu, Fri |
| 5 | Mon, Tue, Wed, Fri, Sat |
| 6 | Mon–Sat |

**Validator:** a muscle group marked `heavy` on day *n* may not be `heavy` on day *n+1*. If it
is, swap the order of template days, and if that still fails, demote the second day's slot to
`light`. Every week has at least one rest/recovery day.

### 2.4 Exercise selection
Each template day is a list of **slots** (`movement pattern`, `priority`, `muscles`). For each slot:
1. Candidates = exercises with that pattern, **equipment ⊆ available equipment**, and **no
   contraindication tag that matches a limitation** (e.g. `knee:deep_flexion` excluded for a knee limitation).
2. Difficulty must be ≤ experience + 1 step.
3. Pick deterministically: a stable hash of `(userId, weekIndex, slotId)` indexes the sorted
   candidates, so a plan doesn't reshuffle on every launch but still varies week to week.
4. No candidate left → the slot is dropped and the reason is logged into the plan's "notes".

### 2.5 Prescription
| Goal | Sets × reps | Rest |
|---|---|---|
| Strength | 4 × 4–6 | 150 s |
| Muscle building | 3 × 8–12 | 90 s |
| Fat loss / conditioning / weight loss | 3 × 12–15 | 45–60 s |
| Endurance | 2–3 × 15–20 | 45 s |
| General fitness / healthy lifestyle | 3 × 8–12 | 75 s |
| Flexibility | mobility circuits, 2 × 30–45 s holds | 30 s |

Beginners get −1 set on accessories. **Duration fit:** estimated time = warm-up 5 min +
Σ(sets × (work 40 s + rest)) + 30 s transition per exercise. If it exceeds the session length,
remove the lowest-priority slots until it fits; if it's well under, add a set to the top-priority slots.

### 2.6 Progressive overload (applied at week rollover)
Double progression per exercise, conservative:
- All sets hit the **top** of the rep range and the session rating ≠ hard → **+2.5 kg** (upper
  body) / **+5 kg** (lower body), reps reset to the bottom of the range. Bodyweight → +2 reps,
  or the next progression variant once reps exceed 20.
- Rating = easy but reps not maxed → +1 rep target.
- Rating = hard, or missed reps → keep the load. Missed for 2 consecutive weeks → −10% load.
- A load is never increased more than once per week, and never on a slot the user flagged with pain.

### 2.7 Pain and safety
A "pain" action on any set ends that exercise, shows "Stop this exercise and seek medical advice
if pain persists", and offers an alternative that avoids the affected area. It is never a diagnosis.

---

## 3. Nutrition engine (deterministic, `features/nutrition/domain/engine/`)

### 3.1 Targets
```
BMR  = 10·kg + 6.25·cm − 5·age + 5     (male formula)
BMR  = 10·kg + 6.25·cm − 5·age − 161   (female formula)   ← formula setting, defaults from Split
TDEE = BMR × activity {1.2, 1.375, 1.55, 1.725, 1.9}

goal adjustment:  fat loss / weight loss  −15% (default) … −20% (max, user-selectable)
                  muscle building          +10%
                  others                    0%
conservative mode (safety screen "yes")    0% always

weekly-loss cap:  max deficit/day = (0.01 × kg × 7700 kcal) / 7
target = max(TDEE − deficit, floor)       floor = 1500 (male formula) / 1200 (female formula)
```
If the floor or the weekly-loss cap binds, the plan summary says so in plain words.

Macros:
- **Protein** 1.6 g/kg (default) → 2.0 g/kg for muscle building and fat loss. When BMI ≥ 30,
  protein is based on the weight at BMI 25 to avoid unrealistic targets.
- **Fat** 27.5% of kcal (clamped 25–30%).
- **Carbs** = remainder. If the remainder is under 50 g, fat drops to 25% first, then protein to 1.6 g/kg.
- **Water** = 35 ml/kg, rounded to the nearest 250 ml (one glass).

All results are rounded (kcal to 10, grams to 1) and labelled as **estimates**.

> **As built (Phase 4/7):** the shipped calculator follows acceptance journey J1 in
> REQUIREMENTS §5 (≈ 1,650 kcal, 120 g protein, 2.4 L), which conflicts with a few numbers
> above: protein 1.8 g/kg for loss/muscle/strength goals and 1.4 otherwise (BMI > 30 → weight
> at BMI 27), fat 28 % (25 % if carbs would fall under 50 g), water 35 ml/kg rounded to 100 ml.
> Deficit: 15 % fat loss, 20 % weight loss, always capped at 20 % and 1 %/week, floors as above.

### 3.2 Food data
`foods.json` holds per-100 g values (kcal, protein, carbs, fat, fibre), allergen tags, diet
flags (vegan, vegetarian, …), category (for grocery grouping), cost tier and
`source` (+ `source_id`, e.g. USDA FDC id). Recipes (`recipes.json`) reference foods with gram
amounts; their nutrition is **computed from the items**, never typed in by hand.

### 3.3 Meal plan generation
1. Slot split by meals/day: 3 → 30/40/30 · 4 → 25/10/35/30 · 5 → 25/10/30/10/25 (breakfast,
   morning snack, lunch, evening snack, dinner).
2. Candidate recipes per slot are put through the **hard filters** first: allergens ∩ user
   allergies = ∅, diet type satisfied, no intolerance or avoided food, cooking time ≤ limit,
   budget tier ≤ user budget.
3. Soft score: cuisine preference, protein density for high-protein goals, variety (no repeat
   within 2 days).
4. **Scale** the recipe to the slot kcal with a factor in [0.5, 2.0], rounded to practical portions
   (e.g. 1 or 2 roti, 25 g steps). Out of range → next candidate.
5. Day check: protein ≥ 90% of target, kcal within ±5%. If not met, swap the lowest-protein snack.
6. The output is a `NutritionPlan` (7 days × meals × items) plus validation notes.

### 3.4 Swap meal
Same slot, scaled kcal within **±10%** of the original, and it passes every hard filter. Results
are sorted by soft score; up to 5 alternatives are shown.

### 3.5 Grocery list
Sum item grams for the selected week → group by food category → convert to purchase units where
defined (e.g. eggs → count, milk → L) → checkboxes persisted locally.

---

## 4. AI layer (Phase 9, backend only)
```
backend/app/ai/
  provider.py     class AIProvider(Protocol): async def generate(prompt, schema) -> dict
  gemini.py       GeminiProvider (model from settings, e.g. GEMINI_MODEL)
  prompts/        system.md (guardrails), task templates
  schemas.py      Pydantic output models (MealSuggestion, ExerciseAlternative, WeeklySummary…)
  validator.py    calls the same rules as the engines (allergens, kcal floors, limitations)
  service.py      orchestration: build context → call → parse → validate → store → return
```
Pipeline: **minimum context** (approved profile fields + current plan; no names, no free-text
medical notes) → provider call (timeout 30 s, 2 retries with backoff) → **Pydantic parse**
(invalid → one corrective retry → fallback) → **deterministic validation** (a violation removes
the item, and if nothing is left the fallback is used) → nutrition numbers **recomputed by code**
from the food DB → response with `ai_generated: true` + `estimate: true`.

Guardrails: general fitness information only; no diagnosis or treatment; pain, injury or
alarming symptoms → refer to a professional; no supplement, detox or crash-diet advice. Rate
limit: 30 requests/user/hour. Logs record request ids and latency only (never prompts with health data).

---

## 5. Backend (Phase 8)
```
backend/
  app/
    main.py               app factory, CORS, middleware, routers
    api/v1/               auth, users, profiles, workouts, exercises, nutrition, progress, ai, sync
    core/                 config (pydantic-settings), security (JWT, argon2), logging (redacting)
    models/               SQLAlchemy 2.x ORM
    schemas/              Pydantic v2 request/response
    repositories/         DB access
    services/             business logic (route handlers only validate → call service → respond)
    ai/                   §4
    tests/                pytest (+ httpx AsyncClient, test Postgres via Docker)
  alembic/                migrations
  scripts/seed.py         loads exercises/programs/foods/recipes from app/assets/data (single source)
  Dockerfile, docker-compose.yml (api + postgres), .env.example, pyproject.toml (ruff, pytest)
```
- Python **3.12** in Docker (3.14 is installed locally but is too new for some dependencies).
- Auth: access JWT 15 min, refresh JWT 30 days (rotating, stored hashed server-side, revocable).
  Passwords hashed with **argon2id**.
- Rate limiting per IP + per user, CORS allow-list, request size limits, HTTPS in production.

## 6. Security and privacy
| Concern | Measure |
|---|---|
| Secrets | `.env` git-ignored; `.env.example` only; Gemini key on the server only |
| Tokens | `flutter_secure_storage` (Keystore / Keychain) |
| Health data | Minimum collection; limitations stored as tags; safety-screen answers kept on-device and only used to set conservative mode |
| Photos | On-device only by default; cloud upload opt-in, private bucket, signed URLs (5 min) |
| Consent | `consents` table with type, version, granted_at, revoked_at; checked before each use |
| Logs and analytics | Redacting logger; no analytics SDK in the MVP |
| User rights | Export (JSON) and full delete, both local and server |

## 7. CI (GitHub Actions, `.github/workflows/ci.yml`)
On every PR and push to `main`:
1. **app:** `flutter pub get` → `dart run build_runner build` → `flutter analyze` (fail on any issue) → `flutter test` → `flutter build apk --debug --flavor dev -t lib/main_dev.dart` → upload the APK artifact
2. **design:** `python scripts/contrast_check.py`
3. **backend** (from Phase 8): `ruff check` → `pytest` against a Postgres service container

## 8. Packages

**Listed in the brief (approved):** flutter_riverpod + riverpod_generator, go_router, drift,
dio, freezed + json_serializable, fl_chart, flutter_animate, lottie, google_fonts, lucide icons,
flutter_secure_storage, flutter_local_notifications, very_good_analysis, mocktail.

**Companion packages the listed ones need (approval requested at the start of Phase 3):**
| Package | Why |
|---|---|
| `build_runner` (dev) | Runs the code generators for riverpod_generator, freezed, json_serializable and drift |
| `riverpod_annotation`, `freezed_annotation`, `json_annotation` | Annotation halves of the listed generators |
| `drift_dev` (dev), `drift_flutter` | Drift's generator and its Flutter SQLite setup |
| `path_provider` | Locates the app folder for the database and the export file |
| `intl` | Date and number formatting (weekday names, "1,650 kcal") |
| `share_plus` | Lets "Export my data" hand the JSON file to the Android/iOS share sheet |
| `lucide_icons_flutter` | Maintained fork of `lucide_icons` (the original hasn't been updated for years) |

Built into Flutter, so no package needed: haptics (`HapticFeedback`), reduce motion
(`MediaQuery.disableAnimations`), drag-to-reschedule (`ReorderableListView`).
