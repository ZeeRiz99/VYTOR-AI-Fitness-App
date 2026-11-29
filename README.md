# VYTOR AI

**Train Smarter. Eat Better. Become Stronger.**

A premium AI fitness and nutrition companion for Android and iOS. It builds a personalised
weekly workout program and diet plan, tracks progress, and gives AI-assisted guidance. Its
signature feature is **Split Mode**: two tailored experiences, Men ("Carbon Volt") and Women
("Coral Bloom"), each in dark and light, with a circular colour-reveal transition.

> Status: **Phase 3 of 12 complete** (project setup and 4-theme system). See [docs/CHECKLIST.md](docs/CHECKLIST.md).

## Highlights
- **4 hand-tuned themes** (Men/Women × Dark/Light), all WCAG AA (68/68 contrast checks pass)
- **Offline-first.** The entire MVP (onboarding, workouts, nutrition, logging) works with no network.
- **Deterministic engines.** Workout programs and nutrition targets are computed by tested rules,
  not guessed by an AI. Calorie floors, a 20% deficit cap and allergy filters are hard limits.
- **AI with guardrails.** Gemini runs only on the backend; every suggestion is re-validated by the
  engines and labelled "AI-generated: estimates".
- **Privacy by design.** Minimal health data, explicit opt-ins, on-device photos, export and full delete.

## Tech stack
| Layer | Tech |
|---|---|
| App | Flutter 3.50 · Dart 3.14 · Material 3 · Riverpod · go_router · Drift (SQLite) · dio · freezed |
| UI | fl_chart · flutter_animate · Lottie · Sora + Inter · Lucide icons |
| Backend | FastAPI · PostgreSQL 16 · SQLAlchemy 2 · Pydantic v2 · Alembic · JWT + argon2id |
| AI | Google Gemini behind a provider interface (backend only) |
| DevOps | GitHub Actions (analyze, test, APK, ruff, pytest) · Docker Compose |

## Repository layout
```
app/        Flutter app (from Phase 3)
backend/    FastAPI service (from Phase 8)
docs/       requirements, design system, architecture, database, API, checklist, backlog
scripts/    tooling: contrast_check.py
```

## Documentation
| Doc | Contents |
|---|---|
| [REQUIREMENTS.md](docs/REQUIREMENTS.md) | Personas, requirement IDs, safety rules, user journeys, navigation map |
| [DESIGN_SYSTEM.md](docs/DESIGN_SYSTEM.md) | Palettes, contrast results, tokens, typography, motion, components |
| [ARCHITECTURE.md](docs/ARCHITECTURE.md) | App layers, workout and nutrition engines, offline sync, AI pipeline, backend, CI |
| [DATABASE.md](docs/DATABASE.md) | Full schema (31 domain tables + device tables) |
| [API.md](docs/API.md) | REST API outline (`/v1`) |
| [CHECKLIST.md](docs/CHECKLIST.md) | Phase-by-phase progress |
| [BACKLOG.md](docs/BACKLOG.md) | Known limits and post-MVP features |

## Development setup (Windows)
Requirements: Flutter 3.50+ (stable), Android SDK with cmdline-tools, JDK 21 (the one bundled with
Android Studio is fine), Python 3.12+ and Docker (backend, from Phase 8).

```powershell
# from D:\Projects\Fitness App
flutter doctor -v                    # Android toolchain must be green
python scripts\contrast_check.py     # verifies the 4 palettes meet WCAG AA
```

### Run the app
```powershell
# from D:\Projects\Fitness App\app
flutter pub get
dart run build_runner build                          # Riverpod, Drift, freezed code generation
flutter run --flavor dev -t lib/main_dev.dart        # dev build ("VYTOR AI Dev", com.vytor.ai.dev)
flutter run --flavor prod -t lib/main_prod.dart      # prod build ("VYTOR AI", com.vytor.ai)
```
In VS Code, use the **VYTOR AI (dev)** / **VYTOR AI (prod)** launch configurations.
On a physical phone, pass the laptop's LAN address once the backend exists:
`--dart-define=API_BASE_URL=http://192.168.x.x:8000`.

### Quality checks (also run in CI)
```powershell
# from D:\Projects\Fitness App\app
dart format --output=none --set-exit-if-changed lib test
flutter analyze                                      # must report "No issues found!"
flutter test                                         # unit + widget tests (all 4 themes)
flutter build apk --debug --flavor dev -t lib/main_dev.dart
```

## Disclaimer
VYTOR AI provides general fitness and nutrition information. It is not medical advice and does
not diagnose or treat any condition. All nutrition values are estimates. Consult a qualified
professional before starting a new program, especially if you are pregnant, have a medical
condition or have a history of eating disorders.
