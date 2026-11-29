# VYTOR AI design system

Direction: minimalist, futuristic, premium, athletic. Dark and light are designed separately
(they are not inverted from each other). **Split Mode** (Men / Women) and **Brightness**
(Dark / Light / System) are independent, which gives 4 themes.

> Source of truth for colours: this file + `scripts/contrast_check.py`.
> In code: `lib/core/theme/app_palettes.dart` → `buildTheme(SplitMode, Brightness)`.
> Widgets never hardcode a colour; they read `context.colors` (an `AppColors` ThemeExtension).

---

## 1. Palettes

### MEN: "Carbon Volt"
| Token | Dark | Light |
|---|---|---|
| `bg` | `#0E0F12` | `#F4F5F7` |
| `surface` | `#1A1C21` | `#FFFFFF` |
| `primary` | `#C6FF3D` volt lime | `#4F7A00` ¹ |
| `onPrimary` | `#0E0F12` | `#FFFFFF` |
| `secondary` | `#3DD6FF` cyan | `#007A97` ¹ |
| `onSecondary` | `#0E0F12` | `#FFFFFF` |
| `text` | `#F5F7FA` | `#111317` |
| `muted` | `#8A8F98` | `#5E636B` |

### WOMEN: "Coral Bloom"
| Token | Dark | Light |
|---|---|---|
| `bg` | `#120E14` | `#FFF7F9` |
| `surface` | `#1E1822` | `#FFFFFF` |
| `primary` | `#FF6B8B` coral rose | `#DB2751` ¹ |
| `onPrimary` | `#120E14` | `#FFFFFF` |
| `secondary` | `#A78BFA` lavender | `#7A5AE0` ¹ |
| `onSecondary` | `#120E14` | `#FFFFFF` |
| `text` | `#FAF5F8` | `#1A1218` |
| `muted` | `#9A8F9E` | `#6B5F6E` |

### Status colours (shared by both splits)
| Token | Dark | Light |
|---|---|---|
| `success` | `#4ADE80` | `#15803D` |
| `warning` | `#FBBF24` | `#A15C07` |
| `error` | `#FF7A7A` (Men) · `#FF8A8A` (Women) | `#C62828` |

### Derived tokens (computed in code, not separately tuned)
| Token | Dark | Light |
|---|---|---|
| `border` | `text` @ 10% | `text` @ 8% |
| `surfaceElevated` | `surface` + `text` @ 4% overlay | `#FFFFFF` + soft shadow |
| `primaryContainer` | `primary` @ 14% on `surface` | `primary` @ 10% on `surface` |
| `restDay` | `secondary` @ 12% container + `secondary` text | same |
| `gradientHero` | `primary` → `secondary` at 135°, 18% opacity over `surface` | 10% opacity |
| `scrim` | `#000000` @ 60% | `#000000` @ 40% |

¹ **Adjusted from the brief.** The original light accents (`#5B8C00`, `#0091B3`, `#E0466A`,
`#7C5CE0`) passed only the 3:1 large-text level. White button labels and accent-coloured links
scored 3.4–4.0, below the 4.5:1 that AA requires for normal text. Each was darkened by the
smallest lightness step that passes, keeping the same hue and saturation:

| Theme | Brief | Final | As text on bg | White label |
|---|---|---|---|---|
| Men-Light primary | `#5B8C00` | `#4F7A00` | 3.70 → **4.68** | 4.04 → **5.10** |
| Men-Light secondary | `#0091B3` | `#007A97` | 3.38 → **4.55** | 3.68 → **4.96** |
| Women-Light primary | `#E0466A` | `#DB2751` | 3.79 → **4.51** | 4.00 → **4.75** |
| Women-Light secondary | `#7C5CE0` | `#7A5AE0` | 4.46 → **4.56** | 4.70 → **4.81** |

The dark palettes are unchanged. Their accents are bright, so button labels use the dark `bg`
colour (white on volt lime would score only 1.18).

## 2. Contrast results (WCAG 2.1 AA)

`python scripts/contrast_check.py` → **68 / 68 pass** (2026-11-29). Lowest values per theme:

| Theme | Lowest pair | Ratio |
|---|---|---|
| Men-Dark | muted on surface | 5.25 |
| Men-Light | success on bg | 4.60 |
| Women-Dark | muted on surface | 5.62 |
| Women-Light | primary on bg | 4.51 |

Rules that keep this true:
- Normal text (< 18.66 px bold / < 24 px) needs **4.5:1**; large text and UI boundaries need **3:1**.
- Text is never placed on a gradient or photo without a `scrim` or solid chip behind it.
- `border` (10%) is decorative only. Essential boundaries (inputs, focused states) use `muted`
  (≥ 5:1) or `primary`.
- Colour is never the only signal: rest days, PRs and errors also get an icon and a label.
- The checker runs in CI (Phase 3) so a palette edit can't silently break AA.

## 3. Tokens

### Spacing (`AppSpacing`)
`xxs 4 · xs 8 · sm 12 · md 16 · lg 24 · xl 32 · xxl 48`
Screen gutter 16 (phones) / 24 (≥ 600 dp). Card padding 16–24. Section gap 24–32.

### Radius (`AppRadius`)
`card 24 · button 16 · chip 12 · input 16 · sheet 28 (top corners) · pill 999`

### Typography (google_fonts)
| Style | Font | Size / line height | Weight | Use |
|---|---|---|---|---|
| `display` | Sora | 34 / 40 | 700 | Hero numbers, welcome heading |
| `h1` | Sora | 28 / 34 | 700 | Screen titles |
| `h2` | Sora | 22 / 28 | 600 | Section and card titles |
| `title` | Inter | 18 / 24 | 600 | List titles, dialog titles |
| `body` | Inter | 16 / 24 | 400 | Default text |
| `bodyStrong` | Inter | 16 / 24 | 600 | Emphasis, button labels |
| `caption` | Inter | 13 / 18 | 500 | Meta, units, labels |
| `metric` | Sora | 28–56 | 700, tabular figures | Timers, calories, weights |

Fonts are **bundled as assets** (not fetched at runtime) so the app stays fully offline.
Text scales with the OS setting up to 1.3×, and layouts are tested at 1.3×.

### Elevation
- **Dark:** no drop shadows. Depth comes from `surfaceElevated`, 1 px `border` and subtle `gradientHero`.
- **Light:** soft shadows: `0 4 16 rgba(17,19,23,0.06)` for cards and `0 8 24 rgba(17,19,23,0.10)` for sheets and FABs.

### Sizes
- Minimum tap target **48 × 48 dp**
- Bottom nav height 72, with a floating pill indicator
- Primary button height 56; secondary 48
- Progress rings: 160 dp (Home), 220 dp (active-workout rest timer)

## 4. Motion

| Interaction | Spec |
|---|---|
| **Split toggle** | Pill switch. On change, a circular colour reveal spreads from the toggle's centre to cover the screen, **450 ms, `easeInOutCubic`**. Built by snapshotting the old theme and clipping the new one with a growing circle. Haptic: `selectionClick`. |
| **Theme toggle** | Three options (Dark / Light / System). The sun/moon icon morphs (rotate + crescent mask) over 350 ms. Colours cross-fade over 250 ms. |
| Card entrance | Stagger **60 ms**; fade + 12 dp slide-up, 320 ms `easeOutCubic` |
| Progress rings | Animate from 0 to their value, 900 ms `easeOutCubic`, on first view only |
| Set completed | Check morph + `lightImpact` haptic |
| Workout finished | Lottie burst + `heavyImpact` haptic |
| Page transitions | Shared-axis (horizontal) for push; fade-through for tab switches |

**Reduce motion** (`MediaQuery.disableAnimations`): the reveal becomes a 150 ms cross-fade,
staggers and slides are removed, rings render at their final value, and Lottie shows its last
frame. Haptics stay, because they aren't visual motion.

**Performance:** target 60 fps on a mid-range Android phone. Use `RepaintBoundary` around rings
and charts, run animations only while they're visible, and keep no more than one Lottie playing at a time.

## 5. Split Mode: what changes and what doesn't

| Changes with Split Mode | Never changes |
|---|---|
| Palette and accents | Available exercises, programs and meals (all users can use all content) |
| Hero imagery and illustrations | Data and history |
| Featured programs on Home and in Weekly Plan (order only) | Navigation and layout |
| Coaching copy tone (from a content table, not hardcoded) | Safety rules and calorie floors |
| BMR formula default (overridable in Settings) | |

Split Mode is a **preference**, not a gender field. The BMR formula has its own setting,
which defaults from the onboarding choice.

## 6. Core components (built in Phase 3)

`VCard` · `VButton` (primary / secondary / ghost / destructive) · `VChip` (filter / choice) ·
`VProgressRing` · `VMacroBar` · `VStatTile` · `VSegmented` · `VSplitToggle` · `VThemeToggle` ·
`VEmptyState` · `VSkeleton` · `VErrorState` · `VBottomNav` · `VAssistantFab` · `VSheet` ·
`VNumberStepper` (sets, reps, weight) · `VTimerDisplay` · `VEstimateBadge` ("Estimate") ·
`VAiBadge` ("AI-generated: estimates")

Every component:
- reads colours only from `AppColors` and spacing only from `AppSpacing`
- has a `Semantics` label when interactive
- has golden or widget tests in all 4 themes (Phase 11)

## 7. States

| State | Pattern |
|---|---|
| Loading | Skeleton shapes matching the final layout; shimmer is removed under reduce motion |
| Empty | Illustration + one-line explanation + one primary action (e.g. "Log your first workout") |
| Error | Plain-language message, what the user can do, and a Retry button. No stack traces. |
| Offline | A small top banner only when an online-only action is attempted. Offline features never show it. |

## 8. Imagery

- Openly licensed images only (Unsplash / Pexels licence, or CC0 / CC-BY via Openverse).
  Every file is listed in `docs/CREDITS.md` with its source URL, author and licence.
- Exercise demos: simple vector illustrations or Lottie, consistent across splits, recoloured
  through theme tokens where possible.
- Photos are compressed to WebP (≤ 200 KB each) so the APK stays small.
