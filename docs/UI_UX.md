# Kaksha — UI/UX Design System

**Brand:** Kaksha — *Plan Smart. Learn Better. Grow Faster.*  
**Design Inspiration:** Notion (clean information hierarchy), TickTick (crisp task management), Google Calendar (timetable clarity), Forest (calm motivation), modern education dashboards.

---

## 1. Color System

All colors are centralized in `lib/app/theme/app_colors.dart` and exposed via Material 3 `ColorScheme` + custom `ThemeExtension<KakshaColors>`. Hardcoded hex colors inside screens are prohibited.

### Semantic Palette
| Token | Hex | Usage |
|---|---|---|
| Deep Teal | `#00796B` | Primary brand, active states |
| Warm Amber | `#FFA000` | Secondary accent, streaks, highlights |
| Soft Mint | `#E0F2F1` | Selected backgrounds (Light) |
| Dark Slate | `#263238` | Strong headings |
| Success Green | `#2E7D32` | Safe attendance, completed items |
| Warning Orange | `#ED9B16` | Borderline attendance, upcoming deadlines |
| Error Red | `#D64545` | Low attendance, overdue tasks, destructive actions |
| Information Blue | `#1976D2` | Info banners, tips |

### Light & Dark Themes
| Role | Light Theme | Dark Theme (Never Pure Black) |
|---|---|---|
| Background | `#F6F8F7` | `#101817` |
| Surface | `#FFFFFF` | `#192522` |
| Elevated Surface | `#FFFFFF` | `#22332F` |
| Primary | `#00796B` | `#4DB6AC` |
| Secondary | `#FFA000` | `#FFCA64` |
| Main Text | `#172B28` | `#F1F5F3` |
| Secondary Text | `#71817D` | `#A2B3AD` |
| Border | `#E4EBE8` | `#30433D` |

### Optional Accent Themes (Phase 3)
Users can switch accents in Settings while keeping the default Kaksha Teal unchanged:
- **Teal (Default):** `#00796B` / `#4DB6AC`
- **Blue:** `#1565C0` / `#64B5F6`
- **Purple:** `#6A1B9A` / `#BA68C8`
- **Emerald:** `#2E7D32` / `#81C784`

---

## 2. Typography

All fonts are **bundled locally** in `assets/fonts/` (no internet font downloads):
- **Primary (English):** `Inter` (400, 500, 600, 700)
- **Hindi Fallback:** `NotoSansDevanagari`
- **Gujarati Fallback:** `NotoSansGujarati`

| Role | Size (sp) | Weight |
|---|---|---|
| Main Screen Title | 26 | 700 |
| Section Title | 20 | 600 |
| Card Title | 16 | 600 |
| Body | 14 | 400 / 500 |
| Supporting Text | 12 | 400 / 500 |
| Large Statistics | 30–36 | 700 |
| Buttons | 14–16 | 600 |

Supports Android system font scaling (`MediaQuery.textScalerOf(context)` without clamping out accessibility sizes).

---

## 3. Spacing, Shapes & Layout Rules

- **8-Point Spacing Grid:** `4, 8, 12, 16, 20, 24, 32, 48` dp.
- **Corner Radii:**
  - Cards: `16 dp`
  - Bottom Sheets (top corners): `24 dp`
  - Inputs: `12 dp`
  - Buttons: `14 dp`
- **Touch Targets:** Minimum `48 × 48 dp` for all interactive elements.
- **Surfaces:** Subtle `1 dp` borders (`Border` token), minimal elevation/shadows, generous whitespace. Avoid heavy gradients, glassmorphism, or blur effects.

---

## 4. Motion & Animation System

Implemented using **built-in Flutter APIs only** (`AnimatedContainer`, `AnimatedSwitcher`, `AnimatedOpacity`, `TweenAnimationBuilder`, `AnimatedSize`, `Hero`, `CustomPainter`). **No Lottie or Rive.**

| Interaction | Duration | Curve |
|---|---|---|
| Card tap / Button feedback | 100–180 ms | `Curves.easeOut` |
| Task completion checkbox | 200 ms | `Curves.easeInOut` |
| Bottom navigation indicator | 180–250 ms | `Curves.easeOutCubic` |
| Screen / Modal transition | 200–280 ms | `Curves.easeOutCubic` |
| Attendance ring / Progress bars | 250–600 ms | `Curves.easeOutCubic` |
| Success feedback | 300–400 ms | `Curves.easeOut` |

- **Reduced Motion:** Respects `MediaQuery.disableAnimationsOf(context)` and the user's in-app "Reduced Motion" toggle, collapsing durations to `Duration.zero` or simple fades.
- **CustomPainter Highlights:** Attendance progress ring, Focus Growing Tree, Study Streak calendar heatmap, Mock test trend chart.

---

## 5. Localization & Accessibility

- **Languages:** English (`en`, default), Hindi (`hi`), Gujarati (`gu`) via Flutter ARB localization (`app_en.arb`, `app_hi.arb`, `app_gu.arb`).
- **Zero Hardcoded Strings:** Every user-facing string lives in ARB files.
- **Screen Readers:** `Semantics` labels on icon buttons, progress rings, attendance buttons, and custom painters.
