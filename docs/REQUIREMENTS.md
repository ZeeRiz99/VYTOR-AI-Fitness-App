# VYTOR AI requirements

**Tagline:** Train Smarter. Eat Better. Become Stronger.
A personal fitness and nutrition companion that builds weekly workout and diet plans, tracks
progress and gives AI-assisted guidance, with two tailored experiences (Men / Women) in one app.

Status key: **MVP** = Phases 1–7 (offline) · **FULL** = Phases 8–12 · **LATER** = optional
after launch.

---

## 1. Users

| Persona | Needs | What the app does for them |
|---|---|---|
| **Beginner** (new to training) | Not knowing where to start; fear of doing it wrong | Short full-body plans, step-by-step instructions, common mistakes, conservative loads |
| **Intermediate** (trains 2–4×/week) | Plateaus; inconsistent nutrition | Split programs, progressive overload, macro targets, meal swaps |
| **Advanced** (trains 4–6×/week) | Wants control and data | PPL / Upper-Lower templates, PR tracking, volume charts, exercise swaps |
| **Busy professional** | 20–30 min sessions; quick meals | Session-length filter, low cooking-time meals, grocery list |
| **Home trainee** | No gym | Bodyweight / dumbbell / band variants of every template |

Split Mode is chosen per user as a **preference**. Every user can access all content.

## 2. Functional requirements

### 2.1 App shell and theming
| ID | Requirement | Phase |
|---|---|---|
| APP-1 | Animated splash; routes to onboarding (first run) or Home | MVP-3/4 |
| APP-2 | Split toggle (Men/Women) on the Home header and in Settings, with the circular reveal animation; persisted | MVP-3 |
| APP-3 | Theme toggle (Dark/Light/System) with the sun/moon morph; persisted | MVP-3 |
| APP-4 | 4 themes render correctly on every screen; no hardcoded colours | MVP-3 → all |
| APP-5 | Bottom nav: Home · Workout · Nutrition · Progress · Profile | MVP-5 |
| APP-6 | AI Assistant FAB on Home, Workout and Nutrition | FULL-9 (MVP shows FAB → "Assistant arrives with online mode" screen; no fake chat) |
| APP-7 | Respects reduce motion, text scale up to 1.3×, screen readers | MVP-3 → all |

### 2.2 Onboarding
| ID | Requirement | Phase |
|---|---|---|
| ONB-1 | Welcome screen ("Your Fitness Journey Starts Here.", subheading, Get Started) | MVP-4 |
| ONB-2 | Step 1: choose experience (Men's / Women's Fitness), which sets Split Mode | MVP-4 |
| ONB-3 | Step 2: primary goal + optional secondary goal (8 options) | MVP-4 |
| ONB-4 | Step 3: age, height, weight, target weight (optional), activity level, experience, units | MVP-4 |
| ONB-5 | Step 4: environment, equipment, days/week (2–6), session length (20/30/45/60) | MVP-4 |
| ONB-6 | Step 5 (optional): physical limitations (knee, lower back, shoulder, wrist, hip, neck, ankle) | MVP-4 |
| ONB-7 | Step 6: diet type, allergies, intolerances, foods to avoid, meals/day (3–5), budget, cooking time, cuisine | MVP-4 |
| ONB-8 | Step 7: safety screen + disclaimer. "Yes" to pregnancy / medical condition / eating-disorder history → gentle referral + conservative mode (maintenance kcal, no deficit) | MVP-4 |
| ONB-9 | Step 8: plan generation with real steps (targets → program → meals → validation), then a summary | MVP-4 (uses engines from 6/7; the steps are wired as the engines land) |
| ONB-10 | Progress bar, back navigation, skippable nonessential questions, input validation | MVP-4 |

### 2.3 Home dashboard
| ID | Requirement | Phase |
|---|---|---|
| HOME-1 | Greeting (time of day + name), Split toggle | MVP-5 |
| HOME-2 | Daily progress ring (workout done + calories + water, weighted) | MVP-5 |
| HOME-3 | Today's workout card + **Start Workout** (rest day → recovery card) | MVP-5/6 |
| HOME-4 | Calories eaten/target, protein progress, macro bars | MVP-5/7 |
| HOME-5 | Water tracker (tap = +1 glass of 250 ml; long-press = undo) | MVP-5 |
| HOME-6 | Weekly goal progress, streak, next meal | MVP-5 |
| HOME-7 | One short insight, chosen by rules from real data (e.g. "3 sessions this week, 1 to go") | MVP-5 |
| HOME-8 | Steps shown **only** if a health platform is connected | LATER |
| HOME-9 | Only real user data; empty states when there's none | MVP-5 |

### 2.4 Workouts
| ID | Requirement | Phase |
|---|---|---|
| WK-1 | Exercise library: search + filters (muscle, equipment, difficulty) | MVP-6 |
| WK-2 | Exercise detail: muscles, equipment, difficulty, steps, common mistakes, safety notes, default sets/reps/rest, demo, alternatives | MVP-6 |
| WK-3 | Rule-based weekly program generator (section 4) | MVP-6 |
| WK-4 | Weekly plan: Mon–Sun selector, focus + duration + meals per day, distinct rest days, mark complete, drag to reschedule | MVP-6 |
| WK-5 | Workout detail: exercises, sets × reps, rest, estimated duration, swap exercise | MVP-6 |
| WK-6 | Active workout: big timer, current exercise + demo, log weight/reps per set, rest countdown ring, previous/next preview, pause/resume, finish | MVP-6 |
| WK-7 | Summary: duration, exercises, total sets and volume, new PRs, difficulty rating (easy/right/hard) | MVP-6 |
| WK-8 | Progressive overload applied weekly from logs + ratings | MVP-6 |
| WK-9 | History and personal records | MVP-6 |
| WK-10 | Pain report → "Stop this exercise and seek medical advice"; never diagnose | MVP-6 |

### 2.5 Nutrition
| ID | Requirement | Phase |
|---|---|---|
| NUT-1 | Target calculator: BMR (Mifflin-St Jeor) → TDEE → goal adjustment → floors → macros → water | MVP-7 |
| NUT-2 | Curated local food DB (incl. South Asian), with the source stored per item | MVP-7 |
| NUT-3 | Weekly meal plan generated from recipes, scaled to targets by code | MVP-7 |
| NUT-4 | Meal detail: ingredients, serving, kcal, protein, carbs, fat, prep steps | MVP-7 |
| NUT-5 | Swap meal: alternative within ±10% kcal that respects every restriction | MVP-7 |
| NUT-6 | Food diary, including custom foods | MVP-7 |
| NUT-7 | Weekly meal calendar + auto-generated grocery list | MVP-7 |
| NUT-8 | Allergies and restrictions are **hard filters** everywhere | MVP-7 |
| NUT-9 | Every number labelled as an **estimate** | MVP-7 |

### 2.6 Progress
| ID | Requirement | Phase |
|---|---|---|
| PRG-1 | Weight trend, body measurements | MVP-5 (log) / FULL-10 (charts) |
| PRG-2 | Workout frequency, weekly training time, strength progression per exercise, PRs | MVP-6 (data) / FULL-10 (analytics) |
| PRG-3 | Nutrition adherence | FULL-10 |
| PRG-4 | Milestones | FULL-10 |
| PRG-5 | Progress photos: explicit consent, stored on-device only by default; cloud upload opt-in | FULL-10 |

### 2.7 AI Assistant
| ID | Requirement | Phase |
|---|---|---|
| AI-1 | Chat with suggested prompts | FULL-9 |
| AI-2 | Meal ideas/substitutions, exercise explanations/alternatives, weekly summaries, schedule adjustments, budget meals | FULL-9 |
| AI-3 | Output validated by the deterministic engines before display | FULL-9 |
| AI-4 | "AI-generated: estimates" label on every AI response | FULL-9 |
| AI-5 | Graceful fallback when offline, rate-limited or invalid | FULL-9 |

### 2.8 Profile and settings
| ID | Requirement | Phase |
|---|---|---|
| SET-1 | Edit profile and goals → regenerate plan (with confirmation) | MVP-5 |
| SET-2 | Split Mode, theme, units, BMR formula override | MVP-5 |
| SET-3 | Reminders: workout, water, meals (local notifications) | FULL-10 |
| SET-4 | Consents: progress photos, cycle insights, health connections, AI use of profile | MVP-5 (screen) / FULL (enforced server-side) |
| SET-5 | Export my data (JSON) | MVP-5 (local) / FULL-8 (server) |
| SET-6 | Delete my account (local wipe; server delete in FULL-8) | MVP-5 / FULL-8 |
| SET-7 | Disclaimer, about, open-source licences, image credits | MVP-5 |
| SET-8 | Optional cycle-aware insights toggle (opt-in; never assumed; never forces plan changes) | LATER |

### 2.9 Accounts and sync
| ID | Requirement | Phase |
|---|---|---|
| ACC-1 | The MVP works with no account (local profile) | MVP |
| ACC-2 | Sign up / sign in (email + password), JWT access + refresh | FULL-8 |
| ACC-3 | Local data uploads on first sign-in; afterwards two-way sync (last-write-wins on `updated_at`) | FULL-8 |

## 3. Non-functional requirements

| Area | Requirement |
|---|---|
| Offline | Phases 1–7 work with no network at all (fonts, images and seed data bundled) |
| Performance | 60 fps on a mid-range Android phone; cold start < 2.5 s; plan generation < 1 s |
| Accessibility | WCAG AA contrast, tap targets ≥ 48 dp, Semantics labels, text scale 1.3×, reduce motion |
| Screens | 360 dp phones → tablets (2-column layouts ≥ 600 dp) |
| Platforms | Android (minSdk 24) first; iOS buildable (instructions in Phase 12) |
| Privacy | Health data is sensitive; minimum collection; explicit opt-ins; export + delete; nothing sensitive in logs |
| Security | No API keys in the app; tokens in secure storage; HTTPS in production; rate limits |
| Quality | `flutter analyze` 0 issues; tests green in CI; no placeholder buttons; no fake data |
| Content | Exercises, programs, foods and recipes are data (seed JSON / DB), so they're white-label ready |
| Size | Release APK target < 40 MB |

## 4. Safety rules (enforced by code, covered by unit tests)

1. Calorie deficit never more than **20%** of TDEE.
2. Calorie floor: **1500 kcal** (male formula) / **1200 kcal** (female formula), whichever applies.
3. Planned weight loss ≤ **~1% of body weight per week**. If the target implies faster loss, the deficit is reduced.
4. Safety screen "yes" → **maintenance calories, no deficit**, plus a professional-referral notice.
5. Allergies, intolerances and diet type are **hard filters**: no generator, swap or AI output can include a conflicting food.
6. Exercises that conflict with a reported limitation are excluded or replaced.
7. Pain → stop and seek medical advice. No diagnosis, no treatment advice.
8. No crash diets, detox, supplement or medical claims, in any copy or AI output.
9. Every calculated number is labelled an **estimate**; measured data (logs, weigh-ins) is labelled as measured.

## 5. User journeys

### J1: First run → first plan (beginner, Women split, home)
1. Splash → Welcome → **Get Started**
2. Picks **Women's Fitness**; the theme changes to Coral Bloom
3. Goal: fat loss (+ flexibility) → 28 y, 165 cm, 68 kg, target 62 kg, lightly active, beginner, kg/cm
4. Home, dumbbells + bands, 3 days, 30 min → limitation: knee
5. Balanced diet, lactose intolerance, 4 meals, medium budget, ≤ 20 min cooking, South Asian
6. Safety screen: "No" to all → plan generation shows 4 real steps
7. Summary: Full-Body Strength (home, 3-day), ~1,650 kcal estimate, 120 g protein, 2.4 L water → **Go to Home**

### J2: Daily training session
Home → **Start Workout** → active workout → logs 3 sets per exercise → rest ring between sets
→ swaps lunges for glute bridges (knee-friendly alternative) → Finish → summary (volume, 1 new PR)
→ rates "Right" → Home ring updates, streak +1.

### J3: Eating to plan
Home "Next meal: Lunch" → Nutrition → Lunch → **Swap** → picks daal + roti (within ±10% kcal,
lactose-free) → logs it → macro bars update → taps water twice.

### J4: Weekly adaptation
Sunday: the week is complete → the engine applies progressive overload (sets rated "easy" get +1 rep
or +2.5 kg; "hard" stays the same) → the new week appears in Weekly Plan with a short "What changed" note.

### J5: Switching experience
Home header → Split toggle → circular reveal → Men palette, featured programs reorder;
the current plan, data and history are untouched.

### J6: Privacy
Profile → Privacy → **Export my data** (JSON file to share/save) → **Delete my account**
(two-step confirmation; wipes local DB + secure storage; server account in FULL).

### J7: Asking the assistant (FULL)
Nutrition FAB → "Give me a cheaper high-protein dinner" → backend → Gemini returns structured JSON
→ the nutrition engine validates allergens and kcal → card with "AI-generated: estimates" → **Add to plan**.

## 6. Navigation map

```mermaid
flowchart TD
  S[Splash] -->|first run| W[Welcome]
  S -->|profile exists| H
  W --> O1[1 Experience] --> O2[2 Goal] --> O3[3 Body] --> O4[4 Training] --> O5[5 Limitations] --> O6[6 Nutrition] --> O7[7 Safety] --> O8[8 Generating] --> OS[Plan summary] --> H

  subgraph Shell [Bottom nav shell]
    H[Home]
    WK[Workout]
    N[Nutrition]
    P[Progress]
    PR[Profile]
  end

  H --> AW[Active workout] --> SUM[Workout summary]
  H --> WP[Weekly plan]
  WK --> WP
  WK --> LIB[Exercise library] --> EX[Exercise detail]
  WK --> WD[Workout detail] --> AW
  WD --> SW[Swap exercise sheet]
  WK --> HIS[History & PRs]
  N --> MD[Meal detail] --> MS[Swap meal sheet]
  N --> DI[Food diary] --> CF[Custom food]
  N --> MC[Meal calendar]
  N --> GL[Grocery list]
  P --> LOGW[Log weight / measurements]
  P --> PH[Progress photos]
  PR --> ST[Settings] --> PRIV[Privacy & data]
  PR --> EP[Edit profile & goals]
  H & WK & N -.FAB.-> AI[AI Assistant]
```

### Route table (go_router)
| Path | Screen | Notes |
|---|---|---|
| `/splash` | Splash | initial |
| `/welcome`, `/onboarding/:step` | Onboarding | redirect guard: no profile → here |
| `/home` | Home | shell tab 0 |
| `/workout` | Workout hub (today + week + library entry) | shell tab 1 |
| `/workout/plan` | Weekly plan | |
| `/workout/library`, `/workout/library/:exerciseId` | Library / detail | |
| `/workout/day/:dayId` | Workout detail | |
| `/workout/session/:sessionId` | Active workout | full screen, outside the shell |
| `/workout/session/:sessionId/summary` | Summary | |
| `/workout/history` | History & PRs | |
| `/nutrition` | Nutrition today | shell tab 2 |
| `/nutrition/meal/:mealId` | Meal detail | |
| `/nutrition/diary`, `/nutrition/calendar`, `/nutrition/grocery` | | |
| `/progress` | Progress | shell tab 3 |
| `/profile`, `/profile/edit`, `/settings`, `/settings/privacy` | | shell tab 4 |
| `/assistant` | AI Assistant | modal route |

## 7. Out of scope for MVP (see `docs/BACKLOG.md`)
Health Connect / Apple Health, wearables, push notifications, barcode scanning, food photo
recognition, exercise videos, cycle-aware insights, home widgets, Urdu localisation, payments.
