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

## Post-MVP (section 13 of the brief)
Health Connect / Apple Health, wearables, push notifications, barcode scanning, food photo
recognition, exercise videos, opt-in cycle-aware insights, home-screen widgets, English/Urdu.

## Closed
_(none yet)_
