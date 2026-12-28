# e-PANTAU MDJ — Design System (Master)

Source of truth for the Flutter UI. Tokens live in `lib/theme/clay_theme.dart`
(class names keep the historical `Clay*` prefix). Direction from ui-ux-pro-max:
**"Accessible & Ethical"** style for government / public-sector apps.

## Principles
1. **Status first.** Traffic-light colours (HIJAU / KUNING / MERAH + oren, indigo) are
   reserved for task status. Never use them for decoration or for actions.
2. **Readable outdoors.** Body text ≥ 14px, nothing below 12px, every text pair ≥ 4.5:1.
3. **One action colour.** Civic blue `primaryAccent` = tappable. Navy = structure.
4. **Brand lightly.** MDJ crest red/yellow appears only as the `BrandStripe` under
   headers, the login tagline and the tab indicator.

## Colour
| Token | Hex | Use |
|---|---|---|
| `heroBanner` | #0B2545 | Headers, app bars, login band |
| `primaryAccent` | #0369A1 | Buttons, links, selected nav (5.9:1 on white) |
| `secondaryAccent` | #1E3A5F | Secondary emphasis |
| `pageBackground` | #F1F5F9 | Scaffold |
| `cardSurface` | #FFFFFF | Cards, panels, nav bar |
| `borderColor` / `borderStrong` | #DCE3EA / #B6C2CF | Card borders / input borders |
| `textPrimary` / `textSecondary` / `textMuted` | #0F172A / #475569 / #64748B | Text hierarchy |
| `brandRed` / `brandYellow` | #B3261E / #E3CF2B | Brand stripe, "ARAHAN YDP" tag |

Status (`StatusColors` in `lib/widgets/epantau_widgets.dart`): fg on tint, all ≥ 4.5:1:
SELESAI #15803D/#DCFCE7 · BELUM SELESAI #92400E/#FEF3C7 · LEWAT #B91C1C/#FEE2E2 ·
SELESAI LEWAT #C2410C/#FFEDD5 · AKAN DATANG #4338CA/#E0E7FF · BATAL #475569/#F1F5F9.

## Type (system font: Roboto / SF)
pageTitle 22/700 · sectionTitle 17/700 · cardTitle 15/600 · body 14/400 ·
bodySmall 13 · metadata 12/500 · button 15/600 · statValue 28/700 tabular.

## Shape & spacing
4pt scale (4, 8, 16, 24, 32, 48), page padding 16. Radius: card 16, overlap card 20,
hero bottom 28, nav capsule 24, button/input 12, chip pill, dialog/sheet 20.
Flat surfaces + 1px borders. Shadows only on the overlap card (`ClayShadows.overlap`)
and the floating nav (`ClayShadows.floating`).

## Look (2026-11-16 redesign: layout "Civic Kemas" + header/nav "Kaca Biru")
- **Hero header** (`HeroHeader`, dashboards only): `ClayGradients.hero` (navy -> #0F3A6B ->
  civic blue) with two slowly drifting glows, curved 28px bottom, avatar (opens profile),
  eyebrow / title / subtitle, round glass `ClayHeaderAction`s. Optional `bottom:` glass panel
  (`GlassPanel`, e.g. YDP `ComplianceHero` ring) and `overlap:` card that hangs 44px below
  the gradient (`ClayCard(raised: true, borderRadius: 20)`). It scrolls with the page: put it
  as the first child of the page `ListView` with `padding: EdgeInsets.only(bottom: 24)`.
- Other pages keep a plain `AppBar` (navy) or `ClayHeaderBanner` (compact gradient).
- **Floating nav** (`ClayBottomNav`): navy 95% capsule, 14px side margin, blue gradient pill
  slides to the active tab (380ms easeOutCubic), active icon scales 1.08. Not `extendBody`.
- **Cards**: white, 16 radius, hairline border. `TaskTile` = status icon tile (40px) + title +
  meta + pill row; no coloured side stripes. `KpiTile` = white tile, tinted icon, rolling
  number in status colour, 3px status bar that grows in.

## Motion (`lib/widgets/motion.dart`)
| Moment | Widget | Timing |
|---|---|---|
| Screen entrance | `Reveal` / `staggered([...])` | 450ms easeOutCubic, 60ms stagger (max 10) |
| Press | `Pressable` (built into `ClayCard(onTap)`, `KpiTile`, header actions) | 0.97 scale, 90ms in / 180ms out |
| Numbers | `CountUp` | 800ms easeOutQuart |
| Progress | `ProgressRing`, `GrowBar` | 1000ms easeOutCubic |
| Needs action | `PulseHalo` (attendance not checked in) | 2s loop |
| Loading | `SkeletonList` / `SkeletonBox` (shimmer) | loop |
- Everything is instant when `MediaQuery.disableAnimations` is on.
- Looping decor (glows, pulse, shimmer) checks `Motion.ambient`; tests set it to `false`
  so `pumpAndSettle` can finish.
- Don't add Reveal inside list item widgets (it would replay while scrolling); stagger
  the dashboard's top-level sections only.

## Components
- `HeroHeader` — dashboard gradient header (see Look).
- `ClayHeaderBanner` — compact gradient header + brand stripe, auto back button, glass actions, `CountBadge`.
- `ClayBottomNav` — floating capsule with sliding pill, 12px labels, safe-area aware, ≤5 items.
- `ClayCard` — Material + InkWell ripple + press scale when tappable; `raised` for overlap cards.
- `ClayButton` — 48px min height, loading spinner, disabled = slate-200 bg.
- `TaskTile` — status icon tile, title, meta row, status pill + tags.
- `KpiTile` — tinted status tile; place in `IntrinsicHeight` rows or fixed-ratio grids.
- `SectionLabel`, `PanelCard`, `EmptyMessage` — dark text on the light page background.
- TabBars always live in the navy `AppBar.bottom`: white labels, yellow indicator.

## Rules
- Bottom nav ≤ 5 tabs per role; overflow goes into a "Lagi" `MorePage`. No `extendBody` with the solid nav.
- App bars: plain `AppBar(title: Text(...))` — never override background/foreground (theme is navy).
  Actions in app bars use `ClayHeaderAction` with a Malay `semanticLabel`.
- SnackBars: no custom text style; errors use `ClayColors.clayRed` (or `showAppSnackBar(isError: true)`).
- Error/empty states: `EmptyMessage` with a `FilledButton`/`OutlinedButton` action — never full-width buttons.
- Destructive menu items (Nyahaktif, Padam) in `ClayColors.clayRed`.
- Reuse `ReportMenu` for report pickers; `OfficerStatusCard` for team members.
- No raw hex in pages — add a token first.
- Touch targets ≥ 48×48 (IconButton / InkWell, never bare GestureDetector for actions).
- Icon-only buttons need `tooltip` / semantic label (Malay).
- Text in a `Row` must be wrapped in `Expanded`/`Flexible`.
- Visual check: `flutter test test_screens/screens_test.dart --update-goldens` → `test_screens/out/*.png`.
