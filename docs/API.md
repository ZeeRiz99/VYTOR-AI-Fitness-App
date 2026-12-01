# VYTOR AI API (OpenAPI outline)

Base URL `/v1` · JSON only · FastAPI generates the full OpenAPI spec at `/docs` (dev only)
and `/openapi.json`. This file is the contract to build against in Phase 8.

## Conventions
| Topic | Rule |
|---|---|
| Auth | `Authorization: Bearer <access JWT>` on every route except `/auth/*` and `/health` |
| IDs | UUID v4 (client-generated for user-owned rows); content uses slugs |
| Time | ISO 8601 UTC (`2026-11-29T10:15:00Z`); dates as `YYYY-MM-DD` |
| Units | Metric only on the wire |
| Pagination | `?limit=50&cursor=<opaque>` → `{items, next_cursor}` |
| Errors | `{"error": {"code": "validation_error", "message": "…", "details": [...]}}` with the matching HTTP status |
| Idempotency | `PUT` upserts by id; `POST` creation accepts `Idempotency-Key` |
| Rate limits | 100 req/min per user, auth 10/min per IP, AI 30/hour per user → `429` + `Retry-After` |
| Versioning | Breaking changes → `/v2`; additive fields are allowed in `/v1` |

Error codes: `validation_error 422 · unauthorized 401 · forbidden 403 · not_found 404 ·
conflict 409 · rate_limited 429 · consent_required 403 · ai_unavailable 503 · internal 500`.

---

## Health
| Method | Path | Description |
|---|---|---|
| GET | `/health` | Liveness + DB check → `{status, version}` |

## Auth (`api/v1/auth`)
| Method | Path | Body → Response |
|---|---|---|
| POST | `/auth/register` | `{email, password}` → `201 {user, access_token, refresh_token}`. Password ≥ 10 chars and checked against a common-password list |
| POST | `/auth/login` | `{email, password}` → `{access_token, refresh_token, expires_in}` |
| POST | `/auth/refresh` | `{refresh_token}` → new pair (rotation; reusing an old token revokes the whole family) |
| POST | `/auth/logout` | `{refresh_token}` → `204` |
| POST | `/auth/password/forgot` | `{email}` → `202` (always, to prevent email enumeration) |
| POST | `/auth/password/reset` | `{token, new_password}` → `204` |

## Users and profile (`users`, `profiles`)
| Method | Path | Description |
|---|---|---|
| GET | `/users/me` | Account summary |
| DELETE | `/users/me` | Start account deletion → `202` (tokens revoked, hard delete ≤ 24 h) |
| GET | `/users/me/export` | Full JSON export (streamed) |
| GET / PUT | `/profiles/me` | `UserProfile` |
| GET / PUT | `/profiles/me/settings` | `UserSettings` |
| GET / PUT | `/profiles/me/goals` | `[FitnessGoal]` (primary + optional secondary) |
| GET / PUT | `/profiles/me/fitness-preferences` | `FitnessPreferences` |
| GET / PUT | `/profiles/me/dietary-preferences` | `DietaryPreferences` |
| GET / PUT | `/profiles/me/limitations` | `[PhysicalLimitation]` |
| GET | `/profiles/me/consents` | Current consent state per type |
| POST | `/profiles/me/consents` | `{type, version, granted: bool}` → appends a record |

## Exercises (content, read-only; `exercises`)
| Method | Path | Description |
|---|---|---|
| GET | `/exercises?q=&muscle=&equipment=&difficulty=&pattern=` | List (paginated) |
| GET | `/exercises/{id}` | Detail incl. instructions, mistakes, safety, media |
| GET | `/exercises/{id}/alternatives?reason=&limitations=` | Filtered alternatives |
| GET | `/programs` | Program templates (all users see all of them) |
| GET | `/content/version` | `{exercises, programs, foods, recipes}` versions, so the app knows when to refresh seed data |

## Workouts (`workouts`)
| Method | Path | Description |
|---|---|---|
| POST | `/workouts/plans/generate` | `{week_start, template_id?}` → `WorkoutPlan` (server runs the same rules as the device engine; used for AI-adjusted weeks) |
| GET | `/workouts/plans?week_start=` | Plan for a week |
| GET | `/workouts/plans/current` | Active plan with days + exercises |
| PATCH | `/workouts/days/{id}` | Reschedule (`weekday`, `position`) or mark complete |
| PUT | `/workouts/days/{id}/exercises/{weId}` | Swap exercise `{exercise_id}`; validated against equipment and limitations |
| PUT | `/workouts/sessions/{id}` | Upsert a session (with nested `set_logs`) |
| GET | `/workouts/sessions?from=&to=` | History |
| GET | `/workouts/records?exercise_id=` | Personal records |

## Nutrition (`nutrition`)
| Method | Path | Description |
|---|---|---|
| POST | `/nutrition/targets/calculate` | Profile → `{bmr, tdee, target_kcal, protein_g, carbs_g, fat_g, water_ml, floor_applied, cap_applied, estimate: true}` |
| POST | `/nutrition/plans/generate` | `{week_start}` → `NutritionPlan` |
| GET | `/nutrition/plans/current` | Plan with meals + items |
| GET | `/nutrition/meals/{id}/swaps` | ≤ 5 alternatives (±10% kcal, hard filters applied) |
| PUT | `/nutrition/meals/{id}` | Apply swap `{recipe_id}` → recomputed meal |
| GET | `/nutrition/foods?q=&category=` | Search foods (global + the user's custom foods) |
| PUT | `/nutrition/foods/{id}` | Upsert a custom food (kcal sanity check applied) |
| PUT | `/nutrition/food-logs/{id}` · GET `/nutrition/food-logs?date=` | Diary |
| PUT | `/nutrition/water-logs/{id}` · GET `/nutrition/water-logs?date=` | Water |
| GET | `/nutrition/grocery-list?week_start=` | Aggregated, grouped list |

## Progress (`progress`)
| Method | Path | Description |
|---|---|---|
| PUT / GET | `/progress/measurements/{id}` · `/progress/measurements?from=&to=` | Body measurements |
| GET | `/progress/summary?range=4w\|12w\|1y` | Server-computed aggregates (frequency, training time, volume, adherence) |
| GET | `/progress/milestones` | Earned milestones |
| POST | `/progress/photos/upload-url` | **Requires `cloud_photo_upload` consent** → `{photo_id, upload_url, expires_in: 300}` |
| GET | `/progress/photos/{id}/url` | Signed download URL (5 min) |
| DELETE | `/progress/photos/{id}` | Removes metadata + object |

## AI (`ai`), Phase 9
Every AI route requires the `ai_profile_use` consent. Every response carries
`{ai_generated: true, estimate: true, validation: {removed: [...]}}`.

| Method | Path | Body → Response |
|---|---|---|
| POST | `/ai/chat` | `{conversation_id?, message}` → `{conversation_id, reply, suggestions[]}` |
| GET | `/ai/conversations` · DELETE `/ai/conversations/{id}` | History management |
| POST | `/ai/meal-ideas` | `{slot, budget?, max_minutes?}` → `[MealSuggestion]` (nutrition recomputed by code) |
| POST | `/ai/meal-substitutions` | `{meal_id, reason}` → `[MealSuggestion]` |
| POST | `/ai/exercise-explain` | `{exercise_id}` → `{explanation, cues[], mistakes[]}` |
| POST | `/ai/exercise-alternatives` | `{exercise_id, reason}` → `[ExerciseAlternative]` (only exercises in the DB) |
| POST | `/ai/weekly-summary` | `{week_start}` → `WeeklySummary` (built from logged data only) |
| POST | `/ai/schedule-adjust` | `{constraint: "busy Wed, Thu"}` → proposed `WorkoutPlan` diff (the user must accept it) |

When the AI is unavailable or its output fails validation after a retry, the route returns
`503 ai_unavailable` with a friendly `message`, and the app shows the deterministic alternative
(e.g. engine-picked swaps).

> **As built (Phase 9):** `/ai/chat`, `GET /ai/conversations`, `GET`/`DELETE /ai/conversations/{id}`,
> `/ai/meal-ideas` (`{slot}`), `/ai/exercise-alternatives` (`{exercise_id, reason}`) and
> `/ai/exercise-explain`. Each response carries `provider`, `demo`, `fallback`, `estimate: true`
> and `removed` (what validation dropped). Instead of a 503 on model failure, routes return
> `200` with `fallback: true` and the deterministic answer (library recipes scaled to the slot,
> engine-style swaps, the exercise's own instructions, or a fixed chat message), so the app
> never shows an empty screen. `503 ai_unavailable` is used only in prod when no Gemini key is
> set. Calls: one retry after a provider error or timeout (30 s), one corrective retry after
> invalid JSON, then fallback. `meal-substitutions`, `weekly-summary` and `schedule-adjust` are
> in the backlog (#35).

## Sync (`sync`), Phase 8
| Method | Path | Description |
|---|---|---|
| POST | `/sync/push` | `{changes: {table: [row…]}}` → `{accepted: [{table, id, updated_at}], rejected: [{table, id, reason}]}`. Each row is validated like its normal endpoint. Last-write-wins: a row older than the server copy is rejected with `stale` and the current server row returned. |
| GET | `/sync/pull?since=<cursor>&tables=` | `{changes: {table: [row…]}, deleted: {table: [id…]}, cursor}` |

Synced tables: everything marked **D** in `docs/DATABASE.md` that is user-owned.

> **As built (Phase 8):** the cursor is the per-user change sequence (a string); pull pages are
> 500 rows with `has_more`; tombstones are returned both in `deleted` and as rows with
> `deleted_at`; a push is capped at 2000 rows (`413`). Grocery checks use the id
> `"<week_start>|<food_id>"`. Built routes: health, auth (all six), users/me (+ export, delete),
> profiles/me (+ settings, goals, fitness/dietary preferences, limitations, consents), sync,
> exercises, programs, nutrition/foods, content/version. The remaining routes are listed in
> `docs/BACKLOG.md` #32.

---

## Core schemas (Pydantic v2 ↔ freezed)
```text
UserProfile        { id, display_name?, birth_year, height_cm, weight_kg, target_weight_kg?,
                     activity_level, experience_level, bmr_formula, conservative_mode, updated_at }
UserSettings       { split_mode, theme_mode, weight_unit, length_unit, reminders, locale }
WorkoutPlan        { id, week_start, template_id, days: [WorkoutDay], notes[] }
WorkoutDay         { id, weekday, kind, focus, est_minutes, position, completed_at?,
                     exercises: [WorkoutExercise] }
WorkoutExercise    { id, exercise_id, order_index, sets, reps_min, reps_max,
                     target_weight_kg?, rest_s, swapped_from_exercise_id? }
WorkoutSession     { id, day_id?, started_at, ended_at?, active_seconds, rating?, set_logs: [SetLog] }
SetLog             { id, exercise_id, set_index, reps?, weight_kg?, duration_s?, completed, pain_flag }
NutritionTargets   { bmr, tdee, target_kcal, protein_g, carbs_g, fat_g, water_ml,
                     adjustment_pct, floor_applied, cap_applied, estimate: true }
Meal               { id, day_date, slot, recipe_id?, scale, kcal, protein_g, carbs_g, fat_g,
                     items: [{food_id, grams}] }
MealSuggestion     { name, slot, items: [{food_id, grams}], steps[], prep_minutes,
                     computed: {kcal, protein_g, carbs_g, fat_g}, estimate: true }
ExerciseAlternative{ exercise_id, reason, note }
WeeklySummary      { week_start, sessions_done, sessions_planned, volume_kg, adherence_pct,
                     highlights[], suggestions[] }
```
