---
name: ZZZ Enigma Router
description: Native macOS Liquid Glass overlay and floating companion HUD for Zenless Zone Zero Enigma of the Labyrinth Boss and Elite routing.
colors:
  route-accent: "#007aff"
  boss-crimson: "#ff383c"
  cacophony-cyan: "#00c0e8"
  special-slate: "#5c6b82"
  elite-amber: "#ff8d28"
  cacophony-teal: "#00c3d0"
  cleared-green: "#34c759"
  player-amber: "#ff8d28"
  destructive-red: "#ff383c"
  floor-energy-blue: "#0088ff"
  floor-lab-teal: "#00c3d0"
  floor-shrine-indigo: "#6155f5"
  pin-casing-white: "#ffffff"
  tag-surface-white: "rgba(255, 255, 255, 0.94)"
  tag-ink: "#14171c"
  lock-scrim-dark: "rgba(20, 23, 31, 0.68)"
  ink-primary: "rgba(0, 0, 0, 0.85)"
  ink-secondary: "rgba(0, 0, 0, 0.50)"
  hairline-separator: "rgba(0, 0, 0, 0.10)"
  surface-window-opaque: "#ffffff"
typography:
  metric-numeral:
    fontFamily: "\"SF Pro Rounded\", -apple-system, BlinkMacSystemFont, sans-serif"
    fontSize: "21px"
    fontWeight: 700
    lineHeight: 1.15
    fontFeature: "tnum"
  panel-title:
    fontFamily: "-apple-system, BlinkMacSystemFont, \"SF Pro Text\", sans-serif"
    fontSize: "16px"
    fontWeight: 600
    lineHeight: 1.25
  popover-headline:
    fontFamily: "-apple-system, BlinkMacSystemFont, \"SF Pro Text\", sans-serif"
    fontSize: "13px"
    fontWeight: 700
    lineHeight: 1.25
  body:
    fontFamily: "-apple-system, BlinkMacSystemFont, \"SF Pro Text\", sans-serif"
    fontSize: "13px"
    fontWeight: 500
    lineHeight: 1.3
  pin-numeral:
    fontFamily: "\"SF Pro Rounded\", -apple-system, BlinkMacSystemFont, sans-serif"
    fontSize: "12px"
    fontWeight: 700
    lineHeight: 1
    fontFeature: "tnum"
  tag-pill:
    fontFamily: "\"SF Pro Rounded\", -apple-system, BlinkMacSystemFont, sans-serif"
    fontSize: "11px"
    fontWeight: 600
    lineHeight: 1.15
  caption:
    fontFamily: "-apple-system, BlinkMacSystemFont, \"SF Pro Text\", sans-serif"
    fontSize: "10px"
    fontWeight: 500
    lineHeight: 1.3
    fontFeature: "tnum"
rounded:
  pin-mini: "2.2px"
  viewport-frame: "4px"
  pin-boss: "4.5px"
  tag-pill: "5.5px"
  badge: "6px"
  inset: "10px"
  row-lifted: "12px"
  stat-tile: "13px"
  card: "14px"
  popover: "16px"
  panel: "22px"
  capsule: "9999px"
spacing:
  3xs: "3px"
  2xs: "4px"
  xs: "6px"
  sm: "8px"
  md: "10px"
  lg: "12px"
  xl: "14px"
  2xl: "24px"
components:
  lock-status-pill:
    backgroundColor: "rgba(255, 255, 255, 0.72)"
    textColor: "{colors.ink-primary}"
    typography: "{typography.body}"
    rounded: "{rounded.capsule}"
    padding: "7px 13px"
  lock-status-pill-dark:
    backgroundColor: "{colors.lock-scrim-dark}"
    textColor: "{colors.pin-casing-white}"
    typography: "{typography.body}"
    rounded: "{rounded.capsule}"
    padding: "7px 13px"
  stat-tile-boss:
    backgroundColor: "rgba(255, 56, 60, 0.14)"
    textColor: "{colors.ink-primary}"
    typography: "{typography.metric-numeral}"
    rounded: "{rounded.stat-tile}"
    padding: "8px 10px"
  stat-tile-cacophony:
    backgroundColor: "rgba(0, 192, 232, 0.14)"
    textColor: "{colors.ink-primary}"
    typography: "{typography.metric-numeral}"
    rounded: "{rounded.stat-tile}"
    padding: "8px 10px"
  stat-tile-elite:
    backgroundColor: "rgba(255, 141, 40, 0.14)"
    textColor: "{colors.ink-primary}"
    typography: "{typography.metric-numeral}"
    rounded: "{rounded.stat-tile}"
    padding: "8px 10px"
  stat-tile-inactive:
    backgroundColor: "rgba(0, 0, 0, 0.05)"
    textColor: "{colors.ink-secondary}"
    typography: "{typography.metric-numeral}"
    rounded: "{rounded.stat-tile}"
    padding: "8px 10px"
  toggle-pill:
    backgroundColor: "rgba(0, 0, 0, 0.09)"
    textColor: "{colors.ink-primary}"
    typography: "{typography.caption}"
    rounded: "{rounded.capsule}"
    padding: "5px 9px"
  toggle-pill-active:
    backgroundColor: "{colors.boss-crimson}"
    textColor: "{colors.pin-casing-white}"
    typography: "{typography.caption}"
    rounded: "{rounded.capsule}"
    padding: "5px 9px"
  icon-button-close:
    backgroundColor: "rgba(0, 0, 0, 0.09)"
    textColor: "{colors.ink-primary}"
    typography: "{typography.caption}"
    rounded: "{rounded.capsule}"
    size: "24px"
  extent-bar:
    rounded: "{rounded.capsule}"
    height: "6px"
  minimap-card:
    backgroundColor: "rgba(0, 0, 0, 0.06)"
    rounded: "{rounded.card}"
    padding: "6px"
    height: "196px"
  target-row:
    textColor: "{colors.ink-primary}"
    typography: "{typography.body}"
    padding: "7px 10px"
  target-row-next:
    backgroundColor: "rgba(255, 56, 60, 0.11)"
    textColor: "{colors.ink-primary}"
    typography: "{typography.body}"
    rounded: "{rounded.row-lifted}"
    padding: "9px 10px"
  target-row-cleared:
    textColor: "{colors.ink-secondary}"
    typography: "{typography.body}"
    padding: "7px 10px"
  footer-lock:
    backgroundColor: "rgba(0, 0, 0, 0.09)"
    textColor: "{colors.ink-primary}"
    typography: "{typography.caption}"
    rounded: "{rounded.capsule}"
    padding: "5px 10px"
  footer-lock-active:
    backgroundColor: "{colors.route-accent}"
    textColor: "{colors.pin-casing-white}"
    typography: "{typography.caption}"
    rounded: "{rounded.capsule}"
    padding: "5px 10px"
  footer-destructive:
    backgroundColor: "{colors.destructive-red}"
    textColor: "{colors.pin-casing-white}"
    typography: "{typography.caption}"
    rounded: "{rounded.capsule}"
    padding: "5px 10px"
  footer-destructive-disabled:
    backgroundColor: "rgba(0, 0, 0, 0.08)"
    textColor: "{colors.ink-secondary}"
    typography: "{typography.caption}"
    rounded: "{rounded.capsule}"
    padding: "5px 10px"
  pin-boss:
    backgroundColor: "{colors.boss-crimson}"
    textColor: "{colors.pin-casing-white}"
    typography: "{typography.pin-numeral}"
    rounded: "{rounded.pin-boss}"
    size: "29px"
  pin-elite:
    backgroundColor: "{colors.elite-amber}"
    textColor: "{colors.pin-casing-white}"
    typography: "{typography.pin-numeral}"
    rounded: "{rounded.capsule}"
    size: "23px"
  pin-cleared:
    backgroundColor: "{colors.cleared-green}"
    textColor: "{colors.pin-casing-white}"
    typography: "{typography.pin-numeral}"
    rounded: "{rounded.capsule}"
    size: "19px"
  map-tag-pill:
    backgroundColor: "{colors.tag-surface-white}"
    textColor: "{colors.tag-ink}"
    typography: "{typography.tag-pill}"
    rounded: "{rounded.tag-pill}"
    padding: "1.5px 5px"
  category-filter-pill:
    backgroundColor: "rgba(255, 56, 60, 0.14)"
    textColor: "{colors.ink-primary}"
    typography: "{typography.caption}"
    rounded: "{rounded.capsule}"
    padding: "5px 6px"
  category-filter-pill-inactive:
    backgroundColor: "rgba(0, 0, 0, 0.05)"
    textColor: "{colors.ink-secondary}"
    typography: "{typography.caption}"
    rounded: "{rounded.capsule}"
    padding: "5px 6px"
---

# Design System: ZZZ Enigma Router

## Overview
**Creative North Star: "The Liquid Glass Cartographer"**

ZZZ Enigma Router replaces dark neon gaming HUD conventions with a first-party macOS 26+ Liquid Glass cartographic utility. When a controller player opens the Enigma map inside PlayCover Zenless Zone Zero, a click-through vector overlay projects white-cased sweep routes and shape-coded target pins directly over the light-gray floorplan while a single-sheet Liquid Glass companion HUD blooms beside the viewport. When the map closes, every surface disappears in 140 ms so combat remains unobstructed.

Every visual decision favors two-second legibility at controller distance over ornamental chrome. The system relies strictly on native Apple frameworks—`NSGlassEffectView` and SwiftUI `.glassEffect` on macOS 26+, automatic `NSVisualEffectView` / `.regularMaterial` fallback on macOS 14–15, opaque `NSColor.windowBackgroundColor` under Reduce Transparency, SF Pro and SF Pro Rounded tabular numerals, SF Symbols, and semantic Apple system colors. Decorative gradients, glass-on-glass nesting, dark gaming borders, raw Unicode icon glyphs, and duplicate text labels are explicitly rejected.

**Key Characteristics:**
- Native macOS 26+ Liquid Glass chrome (`NSGlassEffectView`, `.glassEffect`, `.buttonStyle(.glass)`) with automatic macOS 14–15 material and Reduced Transparency fallbacks.
- Zero CSS or SwiftUI gradients anywhere; hierarchy is carried purely by flat semantic system colors, translucent tints, white map casings, and shape geometry.
- Geometry-independent combat coding: rounded diamonds for Bosses, circles for Elites, dashed collars for conditional RNG spawns, and dimmed checkmark tokens for cleared stops.
- Tabular SF Pro Rounded numerals and de-conflicted vector map annotations engineered for 2–4 second mid-run glances.
- Non-activating, click-through overlay architecture with 160 ms fade-in, 140 ms fade-out, and instant Reduce Motion cutover.

## Colors
The palette pairs flat Apple semantic system hues for enemy classes, route navigation, and multi-floor architecture against adaptive macOS glass inks and crisp white map casings.

### Primary
- **Route Accent** (`#007aff`; `Color.accentColor` / `NSColor.controlAccentColor`, Light `#007aff` / Dark `#007aff`): Primary vector sweep route ribbon (`3.0pt` over `6.0pt` white casing on live map, `1.6pt` over `3.0pt` white casing on minimap), directional route chevrons, active `Locked` click-through footer pill, active menu bar popover `scope` icon, and native macOS switch/segmented accent.

### Secondary
- **Boss Crimson** (`#ff383c`; `NSColor.systemRed`, Light `#ff383c` / Dark `#ff4245`): Standard Boss rounded-diamond pins, active `Bosses` HUD header toggle fill, Bosses summary tile tint and icon, Menu Bar `Boss` filter pill, and Boss segment in single-floor extent bars.
- **Cacophony Cyan** (`#00c0e8`; `NSColor.systemCyan`, Light `#00c0e8` / Dark `#3cd3fe`): Cacophony Boss rounded-diamond pins, Cacophony summary tile tint and icon, Menu Bar `C-Boss` filter pill, and Cacophony segment in single-floor extent bars.
- **Special Slate** (`#5c6b82`; fixed sRGB `Color(red: 0.36, green: 0.42, blue: 0.51)` across Light and Dark): Special Boss rounded-diamond pins and Menu Bar `Special` filter pill, chosen to hold `>= 5.5:1` contrast against white `#ffffff` pin numerals.
- **Elite Amber** (`#ff8d28`; `NSColor.systemOrange`, Light `#ff8d28` / Dark `#ff9230`): Standard Elite circular pins, Elites summary tile tint and icon, Menu Bar `Elite` filter pill, and Elite segment in single-floor extent bars.
- **Cacophony Teal** (`#00c3d0`; `NSColor.systemTeal`, Light `#00c3d0` / Dark `#00d2e0`): Cacophony Elite circular pins and Menu Bar `C-Elite` filter pill.

### Tertiary
- **Cleared Green** (`#34c759`; `NSColor.systemGreen`, Light `#34c759` / Dark `#30d158`): Cleared target pins, minimap dots, and target list badges (paired with white `checkmark` at `42%–48%` opacity), plus high-confidence (`>= 55%`) lock status indicator dots.
- **Player Amber** (`#ff8d28`; `EnigmaTheme.player` via `NSColor.systemOrange`, Light `#ff8d28` / Dark `#ff9230`): Live player beacon on the minimap (`4.8pt` radius with `1.6pt` white border), dashed player-to-next-stop lead line (`2.8pt` over `5.5pt` white casing), low-confidence (`< 55%`) or waiting status dots, and the Screen Recording permission banner tint (`12%` fill) and warning icon.
- **Destructive Red** (`#ff383c`; `EnigmaTheme.destructive` via `NSColor.systemRed`, Light `#ff383c` / Dark `#ff4245`): Solid capsule fill behind white `#ffffff` ink for the isolated `Reset Run` footer button when cleared targets exist, plus Menu Bar destructive reset role.
- **Floor Energy Blue** (`#0088ff`; `NSColor.systemBlue`, Light `#0088ff` / Dark `#0091ff`): Darkwater Research Center Zone 0 (Lower-Level Energy Module) proportional extent bar segment and `6pt` legend dot.
- **Floor Lab Teal** (`#00c3d0`; `NSColor.systemTeal`, Light `#00c3d0` / Dark `#00d2e0`): Darkwater Research Center Zone 1 (Laboratory) proportional extent bar segment and legend dot.
- **Floor Shrine Indigo** (`#6155f5`; `NSColor.systemIndigo`, Light `#6155f5` / Dark `#6d7cff`): Darkwater Research Center Zone 2 (Soul Shrine) proportional extent bar segment and legend dot.

### Neutral
- **Pin Casing White** (`#ffffff`; `Color.white`): Pin order numerals and cleared checkmarks (`pinForegroundColor`), white text and SF Symbols on solid active pills and micro-badges (`Bosses`, `Locked`, `Reset Run`, `Next`, stat-tile `20×20px` icon badges), `2.3pt` pin collars, `92%` / `85%` route line casings, `90%` dashed live viewport rectangle, and leader-stem anchor dots.
- **Tag Surface White** (`rgba(255, 255, 255, 0.94)`; `Color.white.opacity(0.94)`): Background fill for non-redundant metadata pills floating beside pins on the live map canvas, bordered by `1pt` category color at `60%` opacity.
- **Tag Ink** (`#14171c`; `Color(red: 0.08, green: 0.09, blue: 0.11)`): High-contrast dark ink inside `Tag Surface White` map metadata pills regardless of Light or Dark system appearance.
- **Lock Scrim Dark** (`rgba(20, 23, 31, 0.68)`; `Color(red: 0.08, green: 0.09, blue: 0.12).opacity(0.68)`): Dark Mode contrast scrim placed behind the floating `lockStatusPill` glass capsule (combined with `Color.black.opacity(0.56)` glass tint) so white numerals clear `>= 7:1` contrast over ZZZ's light-gray map.
- **Primary Ink** (`rgba(0, 0, 0, 0.85)`; `NSColor.labelColor`, Dark `rgba(255, 255, 255, 0.85)`): Map titles, active target names, switch labels, active pill labels, and active summary counts in both Light and Dark Mode. Also used at low opacity (`5%`, `6%`, `8%`, `9%`, `16%`) for neutral flat fills inside the glass HUD.
- **Secondary Ink** (`rgba(0, 0, 0, 0.50)`; `NSColor.secondaryLabelColor`, Dark `rgba(255, 255, 255, 0.55)`): Status subtitles, lock confidence percentage, section labels, keyboard shortcut hints, row metadata, cleared target titles, and inactive control labels.
- **Hairline Separator** (`rgba(0, 0, 0, 0.10)`; `NSColor.separatorColor` / `EnigmaTheme.hairline`, Dark `rgba(255, 255, 255, 0.12)`): Section dividers, inactive tile/pill borders (`35%` opacity), minimap card border (`45%`), macOS 14–15 material border (`55%`, `0.75pt`), and Reduced Transparency solid outline (`100%`, `1pt`).
- **Opaque Window Surface** (`#ffffff`; `NSColor.windowBackgroundColor`, Dark `#1e1e1e`): Reduced Transparency backing for `DockedHUDPanel` and `.nativeGlass(...)`, and canvas backdrop in `PreviewScreenshotView`.

### Named Rules
**The Zero-Gradient Semantic Rule.** Every surface in the app uses native macOS Liquid Glass (or its flat material/opaque fallback) combined with flat semantic Apple system colors—never `LinearGradient`, `RadialGradient`, `AngularGradient`, or `MeshGradient`. Enemy threat hues (`boss-crimson`, `cacophony-cyan`, `special-slate`, `elite-amber`, `cacophony-teal`) remain strictly disjoint from multi-floor architectural hues (`floor-energy-blue`, `floor-lab-teal`, `floor-shrine-indigo`) so Darkwater floor splits are never misread as Boss or Elite ratios.

**The Single-Source Label Rule.** Shape and color already communicate Boss versus Elite; map metadata pills (`nonRedundantTag`) and target list rows (`rowMetadata`) never repeat "Boss" or "Elite" in secondary badges, displaying only additive distinctions (`Cacophony`, `Special`, floor `F1`–`F3`/`B1`, modifier `↑B`/`↓E`, and conditional `?`).

## Typography
**Display / Body / Label-Mono Fonts:** Native macOS **SF Pro** (`-apple-system, BlinkMacSystemFont, "SF Pro Text", sans-serif`) for UI prose, titles, and controls paired with **SF Pro Rounded** (`"SF Pro Rounded", -apple-system, BlinkMacSystemFont, sans-serif`) for all numeric counters, map pin order numbers, and floating map metadata pills. All icons are native **SF Symbols** (`crown.fill`, `bolt.fill`, `star.fill`, `flame.fill`, `wind`, `scope`, `viewfinder.circle.fill`, `checkmark`, `lock.fill`, `lock.open`, `arrow.counterclockwise`, `xmark`, `exclamationmark.triangle.fill`, `checkmark.circle.fill`, `photo.on.rectangle.angled`).

### Hierarchy
- **Metric Numeral** (`metric-numeral` — Bold 700, 21px, 1.15 line-height, SF Pro Rounded, `tnum`): Large Bosses / Cacophony / Elites summary tile counts in `DockedHUDView`.
- **Panel Title** (`panel-title` — Semibold 600, 16px, 1.25 line-height, SF Pro, `minimumScaleFactor: 0.8` single line): Active map name in `DockedHUDView` header (with `15px` `.title3` semibold used for the `scope` symbol in `MenuBarPopoverView`).
- **Popover Headline** (`popover-headline` — Bold 700, 13px, 1.25 line-height, SF Pro via `.headline`): Utility title in `MenuBarPopoverView`.
- **Body** (`body` — Medium 500 / Semibold 600, 13px, 1.3 line-height, SF Pro): Target list row names (`600` when Next, `500` otherwise, strikethrough when cleared) and `lockStatusPill` map name (`600`); Menu Bar switch labels step slightly down to `12.5px` Regular (`400`) to fit keyboard shortcuts on one line.
- **Pin Numeral** (`pin-numeral` — Bold 700, 12px, 1.0 line-height, SF Pro Rounded, `tnum`): Boss map pin order numerals (`12px` Bold) and lock pill category counts (`12px` Semibold); scales proportionally to `11px` Bold inside HUD list badges and `10.5px` Bold inside Elite pins and cleared checkmarks.
- **Tag Pill** (`tag-pill` — Semibold 600, 11px, 1.15 line-height, SF Pro Rounded): On-map non-redundant metadata pills (`>= 11pt` legibility floor over textured map tiles); lock pill confidence percentage sits at `11.5px` Medium SF Pro (`tnum`), and `PreviewScreenshotView` status toolbar uses `.subheadline` (`11px` Medium, `tnum`).
- **Caption** (`caption` — Regular 400 / Medium 500 / Semibold 600, 10px, 1.3 line-height, SF Pro via macOS `.caption` and `.caption2`, `tnum`): Status subtitles, section headers ("Next Targets", "Overlays", "Map & Targets"), `Bosses` toggle, stat tile labels, zone legend, `Next` badge, shortcut hints (`⌥⌘M`, `⌥⌘H`, `⌥⌘A`, `⌥⌘R`, `⌥⌘X`, `⌥⌘L`), footer capsules, and telemetry readouts.

### Named Rules
**The Tabular Glance Rule.** Every dynamic numeric readout—summary tile counts, lock pill tallies, lock confidence, cleared ratio, alignment latency, and opacity percentage—uses `.monospacedDigit()` (`tnum`) so sub-50 ms live updates never cause horizontal text jitter, while on-map metadata pills maintain an `11pt` minimum size floor.

## Layout
ZZZ Enigma Router operates across four coordinated native AppKit/SwiftUI surfaces with fixed, tight utility proportions rather than responsive web grids:

- **Aligned Map Overlay (`AlignedOverlayPanel`):** Borderless non-activating `NSPanel` synced to the live PlayCover ZZZ window bounds (`100%` click-through, `.statusBar` window level, joins all Spaces and fullscreen auxiliary). All vector rendering clips to the in-game map viewport rect (`x: 1.5%`, `y: 12.5%`, `width: 69.5%`, `height: 74.5%`). The floating `lockStatusPill` sits inset `+12px` from the clip left edge and `+10px` from the clip top edge. Stacked multi-floor pins run an 8-pass deterministic repulsion solver enforcing `30px` minimum center-to-center spacing, steer clear of a `145×96px` bottom-left controller prompt keep-out box, and clamp inside `[+20px X, +46px top, -26px bottom]` clip margins.
- **Docked Companion HUD (`DockedHUDPanel`):** Resizable floating `NSPanel` anchored top-right (`24px` right margin, `104px` top offset from `visibleFrame`), default width `348px`, default height `min(640px, visibleFrame.height - 140px)`, `minSize: 312×440px`. Internal layout is a single vertical stack with `14px` outer padding and `12px` section spacing: header, segmented map picker, 3-column equal-width summary tile row (`8px` gap), proportional extent bar (`5px` single-floor / `6px` multi-floor), aspect-fit minimap card (`minHeight: 165px`, `idealHeight: 196px`, `maxHeight: 240px`, `6px` inner gutter per side), scrollable target list, and isolated footer bar.
- **Menu Bar Popover (`MenuBarPopoverView`):** Transient `NSPopover` fixed at `344px` width with `14px` padding, `12px` section rhythm, and dynamic preferred content height. Category filter pills use `LazyVGrid` with `GridItem(.adaptive(minimum: 84), spacing: 6)` (forming a balanced 3-up / 2-up layout). Secondary toggles collapse inside a native `DisclosureGroup("Display Options")`.
- **Calibration Preview Window (`PreviewWindowController`):** Titled `.fullSizeContentView` `NSWindow` defaulting to `1220×780px` with a `.bar` top strip (`16px` horizontal, `10px` vertical padding) over an aspect-fitted screenshot canvas hosting `AlignedOverlayView`.

Spacing rhythm scales in compact macOS increments: `3px` (`3xs`), `4px` (`2xs`), `6px` (`xs`), `8px` (`sm`), `10px` (`md`), `12px` (`lg`), `14px` (`xl`), and `24px` (`2xl`).

## Elevation & Depth
Depth is achieved through three-tier progressive macOS translucency, flat semantic tint wells inside glass panels, crisp white cartographic casings over live game frames, and tight ambient shadows—with zero decorative gradients.

### Material & Fallback Stack
1. **macOS 26+ Native Liquid Glass (Default):** `DockedHUDPanel` is backed directly by `NSGlassEffectView` (`style = .regular`, `cornerRadius = 22`). Standalone floating chrome (`lockStatusPill`) uses SwiftUI `.glassEffect(.regular, in: Capsule())`, and `MenuBarPopoverView` action buttons use `.buttonStyle(.glass)` / `.buttonStyle(.glassProminent)`. `NativeGlassContainer(spacing: 10)` wraps `GlassEffectContainer` for future sibling glass merging.
2. **macOS 14–15 Material Fallback:** `DockedHUDPanel` falls back to `NSVisualEffectView` (`material = .hudWindow`, `blendingMode = .behindWindow`, `state = .active`, `cornerRadius = 22`). `.nativeGlass(...)` falls back to `.regularMaterial` (or `.ultraThinMaterial` when `clear: true`) plus optional `24%` tint fill and `0.75pt` `separatorColor` border at `55%` opacity; `.nativeGlassButton` falls back to `.bordered` / `.borderedProminent`.
3. **Reduced Transparency Fallback (`accessibilityReduceTransparency`):** `DockedHUDPanel` switches to an opaque `NSView` filled with `NSColor.windowBackgroundColor` (`22px` radius); `.nativeGlass(...)` renders `windowBackgroundColor` with optional `16%` tint overlay and a `1pt` `separatorColor` border at `100%` opacity.

### Inner Surface Layering (No Glass-on-Glass)
Inside `DockedHUDPanel`, inner controls never apply `.nativeGlass(...)`. Instead they use flat semantic alpha washes:
- Active summary tiles & Menu Bar filter pills: `tint` fill `14%` (Light) / `24%` (Dark), `1pt` border `tint` `30%` (Light) / `42%–44%` (Dark).
- Inactive tiles & filter pills: `primary` fill `5%`, `1pt` `hairline` border `35%`, view opacity `58%`.
- Neutral utility capsules (`Bosses` off, close `xmark`, `Lock HUD` unlocked): `primary` fill `9%`.
- Lifted `Next` target row: `tint` fill `11%` (Light) / `16%` (Dark), `1pt` `tint` border `45%`.
- Minimap well: `primary` fill `6%`, `0.75pt` `hairline` border `45%`.

### Shadow Vocabulary
- **Panel Window (`panel-window`):** Native AppKit floating panel shadow (`DockedHUDPanel.hasShadow = true`; approximate `0 18px 48px rgba(0, 0, 0, 0.28)`). `AlignedOverlayPanel` sets `hasShadow = false`.
- **Map Pin (`map-pin`):** `0 2px 3.5px rgba(0, 0, 0, 0.28)` scaled by pin alpha (`0.98` active, `0.42` cleared) to lift markers off ZZZ's light-gray floorplan.
- **Map Tag Pill (`map-tag-pill`):** `0 1px 2.5px rgba(0, 0, 0, 0.18)` softly separating white metadata pills from underlying routes.

### Motion & Reduce Motion
Panels fade smoothly via AppKit `NSAnimationContext` (`160ms` `easeOut` entering from `alphaValue 0 -> 1`; `140ms` `easeIn` exiting from `1 -> 0` before `orderOut`). When `NSWorkspace.shared.accessibilityDisplayShouldReduceMotion` is enabled, panel show/hide transitions cut instantaneously (`0ms`). No idle pulsing or looping animations exist.

### Named Rules
**The Single-Sheet Glass Rule.** Never nest Liquid Glass on top of Liquid Glass. `DockedHUDPanel` carries one root `NSGlassEffectView` sheet (`22px` continuous corners); every interior tile, well, row, and footer pill uses flat tinted fills and `0.75px–1px` hairlines so specular refraction stays calm and legible.

## Shapes
Every rounded container uses Apple's `.continuous` squircle corner geometry (`RoundedRectangle(cornerRadius:style:.continuous)`), with radii scaled proportionally from `2.2px` micro-markers to `22px` floating chrome:

- **Floating Panel & Popover Chrome:** `22px` continuous radius on `DockedHUDPanel`; `16px` continuous radius on the popover glass container.
- **Cards, Tiles & Rows:** `14px` minimap card housing a `10px` inset map image (also `10px` for the Screen Recording warning banner); `13px` summary stat tiles containing `20×20px` (`6px` continuous radius) icon micro-badges; `12px` lifted Next target row.
- **Capsules & Circular Controls:** Full capsule (`9999px`) for `lockStatusPill`, `Bosses` toggle, `Lock HUD`, `Reset Run`, Menu Bar filter pills, `Next` badge, and proportional extent bar segments; `24px` circle for the HUD close button.
- **Geometry-Coded Target Markers:** Bosses (`boss`, `boss-cacophony`, `boss-special`) are always 45°-rotated continuous rounded squares (diamonds): `4.5px` corner radius on live map pins (`5.5px` on the concentric Next focus ring), `6px` on HUD list badges (`22×22px`), and `2.2px` on minimap markers (`8.5px` / `11.5px`). Elites (`elite`, `elite-cacophony`) are always true circles (`23px` live map, `24px` list badge, `6.5px` / `11.5px` minimap). Map metadata pills use `5.5px` continuous corners; the minimap live viewport frame uses `4px` dashed corners (`[4, 3]`).

### Named Rules
**The Geometry-First State Rule.** Enemy hierarchy and spawn state never depend on hue alone: Bosses are 45°-rotated rounded diamonds, Elites are circles, conditional RNG spawns carry a dashed `2.3pt` white collar (`[4, 2.5]`), cleared stops shrink and swap their order numeral for a white SF Symbol `checkmark` at `42%–48%` opacity, and displaced multi-floor pins draw a white-cased leader stem back to their true anchor dot.

## Components

### Lock Status Pill (`lock-status-pill`, `lock-status-pill-dark`)
A single-line floating Liquid Glass capsule summarizing active map, disjoint enemy counts, and Vision lock confidence directly over the live game viewport.
- **Anatomy:** `8px` status dot (`cleared-green` when confidence `>= 55%`, `player-amber` below) -> map name (`13px` Semibold) -> `12px` vertical divider -> disjoint counts (`crown.fill` Bosses, optional `bolt.fill` Cacophony when `> 0`, `flame.fill` Elites in `12px` SF Pro Rounded `tnum`) -> confidence `%` (`11.5px` Medium secondary `tnum`).
- **Surface & Padding:** `7px 13px` padding, `8px` HStack spacing, `Capsule()` `.nativeGlass(...)`. In Dark Mode, layered over `lock-scrim-dark` (`rgba(20, 23, 31, 0.68)`) with `Color.black.opacity(0.56)` glass tint to protect white text against ZZZ's light-gray floorplan. Strictly click-through (`allowsHitTesting(false)`).

### Summary Stat Tiles (`stat-tile-boss`, `stat-tile-cacophony`, `stat-tile-elite`, `stat-tile-inactive`)
Three equal-width interactive count tiles (`Bosses`, `Cacophony`, `Elites`) that double as one-tap category group filters inside the HUD.
- **Anatomy:** Top row pairs a `20×20px` continuous rounded-square (`6px` radius) semantic micro-badge holding a `10.5px` Bold white SF Symbol (`primary 16%` fill + secondary symbol when inactive) left with the tabular count (`21px` Bold SF Pro Rounded in primary ink across both Light and Dark Mode) right; bottom row carries the single-line category label (`10px` Medium).
- **Surface & States:** `13px` continuous corners, `8px 10px` padding, `4px` vertical and icon-row spacing. Active uses `tint` at `14%` Light / `24%` Dark fill with `1pt` `tint` border (`30%` Light / `42%` Dark); inactive drops to `primary 5%` fill, `hairline 35%` border, secondary text, and `58%` opacity. Plain button press toggles the category group (guaranteed never to leave zero categories enabled).

### Bosses Only Toggle Pill & Close Button (`toggle-pill`, `toggle-pill-active`, `icon-button-close`)
Compact top-right HUD header controls separated from destructive actions.
- **Bosses Toggle:** `crown.fill` + `"Bosses"` (`10px` Semibold), `5px 9px` padding, full capsule. Off state uses `primary 9%` fill and primary ink; active `bossesOnly` state fills solid `boss-crimson` (`#ff383c`) with white ink.
- **Close HUD Button:** `xmark` (`10px` Semibold) centered in a `24×24px` `primary 9%` circle (`⌥⌘H` tooltip).

### Native Segmented Map Picker
System macOS `.pickerStyle(.segmented)` switching between `Janus`, `Suburbs`, and `Darkwater` in both `DockedHUDView` and `MenuBarPopoverView`, inheriting native macOS Liquid Glass / Aqua segment chrome and selection animation automatically.

### Proportional Extent Bar (`extent-bar`)
Slim horizontal bar (`3px` gaps between `Capsule()` segments) visualizing either multi-floor zone share (Darkwater: `6px` bar height in `floor-energy-blue`, `floor-lab-teal`, `floor-shrine-indigo`, paired with `6px` dot + `10px` `tnum` legend `"Energy 7 · Lab 18 · Shrine 1"`) or single-floor enemy composition (`5px` bar height in `boss-crimson`, `cacophony-cyan`, `elite-amber`).

### Interactive Minimap Card (`minimap-card`)
Aspect-fitted reference map card clipped cleanly inside a `14px` container (`primary 6%` fill, `0.75pt` `hairline 45%` border, `6px` inner gutter, `10px` map clip radius).
- **Vector Layers (strictly clipped to fitted map rect):** Dashed white live viewport box (`1.6pt`, `[4, 3]`, `4px` corners), white-cased `route-accent` sweep line (`1.6pt` over `3.0pt` white), `player-amber` live beacon (`4.8px` radius, `1.6pt` white ring), and clickable `18×18px` hit targets for Boss diamonds (`8.5px` / `11.5px` next) and Elite dots (`6.5px` / `11.5px` next), with a `17px` colored beacon ring + `65%` white halo on the next uncleared stop and `45%` opacity green dots when cleared.

### Target List & Lifted Next Row (`target-row`, `target-row-next`, `target-row-cleared`)
Scrollable ordered route checklist distinguishing the immediate next stop from quiet upcoming rows and receded cleared rows.
- **Lifted Next Row:** `12px` continuous card, `9px 10px` padding (`3px` outer vertical breathing room), `tint` fill (`11%` Light / `16%` Dark), `1pt` `tint 45%` border, Semibold `13px` title plus solid category-tinted `"Next"` capsule (`10px` Semibold white, `1.5px 6px` padding).
- **Upcoming & Cleared Rows:** Flat transparent rows (`7px 10px` padding) separated by `42px`-indented dividers at `45%` opacity. Leading `26×26px` badge slot holds either a `22×22px` rotated Boss diamond (`6px` radius) or `24×24px` Elite circle with `11px` Bold SF Pro Rounded numeral. Cleared rows turn `cleared-green` with white `checkmark`, strikethrough secondary title, and `48%` opacity. Single metadata subtitle line (`10px` secondary) carries floor, modifier hint, and conditional spawn note with zero trailing duplicate badges.

### Isolated Footer Bar (`footer-lock`, `footer-lock-active`, `footer-destructive`, `footer-destructive-disabled`)
Divider-separated bottom action bar isolating frequent click-through locking (left) from destructive run reset (right).
- **Lock HUD (`⌥⌘L`):** `lock.open` / `lock.fill` + label (`10px` Medium), `5px 10px` padding, capsule. Unlocked uses `primary 9%` fill + primary ink; locked switches to solid `route-accent` fill + white ink.
- **Reset Run (`⌥⌘X`):** `arrow.counterclockwise` + `"Reset Run"` (`10px` Semibold), `5px 10px` padding, capsule. Enabled (`!clearedPointIDs.isEmpty`) fills solid `destructive-red` (`#ff383c` Light / `#ff4245` Dark) with crisp white `#ffffff` ink; disabled drops to `primary 8%` fill, secondary text, and `65%` opacity.

### Map Target Pins & Metadata Pills (`pin-boss`, `pin-elite`, `pin-cleared`, `map-tag-pill`)
Click-through vector markers drawn directly on the live game map Canvas.
- **Boss Pin:** 45°-rotated rounded diamond (`half = 14.5pt`, radius `1.08×`, `4.5px` corners), category fill at `98%` opacity, `2.3pt` white collar (solid or `[4, 2.5]` dashed if conditional), `map-pin` shadow, upright `12px` Bold SF Pro Rounded stop number.
- **Elite Pin:** Circle (`half = 11.5pt`, `23px` diameter), same collar/shadow grammar, `10.5px` Bold SF Pro Rounded stop number.
- **Next Focus Ring:** Concentric shape-matched outer ring (`half + 5.5pt`, `5.5px` corner radius for Bosses) double-stroked in `4.2pt` white (`95%`) + `2.2pt` category color.
- **Cleared Pin:** Shrinks to `half = 9.5pt` (`19px`), fills `cleared-green` at `42%` opacity, displays `10.5px` Bold white `checkmark`, suppresses metadata pill.
- **Leader Stem:** When screen-space repulsion displaces a pin `> 4px` from its true coordinate, a white-cased stem (`3.2pt` white + `1.5pt` category color) connects back to a `6px` white anchor dot.
- **Metadata Pill:** `5.5px` continuous white pill (`94%` opacity, `1pt` `60%` category border, `map-tag-pill` shadow, `1.5px 5px` padding) with `11px` Semibold SF Pro Rounded `#14171c` ink, placed via 4-direction collision search (below, above, right, left) within the viewport clip.

### Menu Bar Category Filter Pills & Native Controls (`category-filter-pill`, `category-filter-pill-inactive`)
Five adaptive-grid capsule toggles (`Boss`, `C-Boss`, `Special`, `Elite`, `C-Elite`) in `MenuBarPopoverView` using `5px 6px` padding, category SF Symbol (`10px` Semibold), and label (`10px` Medium). Active state mirrors the HUD tile tint recipe (`14%` Light / `24%` Dark fill, `30%` Light / `44%` Dark `1pt` border); inactive drops to `primary 5%` fill, `hairline 35%` border, and `58%` opacity. Paired with `.toggleStyle(.switch)` (`.mini` size) rows, `.nativeGlassButton()` small action buttons (`Re-align`, `Test Screenshot…`, `Reset Run`, `Sync GitHub`), and `.nativeGlassButton(prominent: true)` on the Screen Recording permission `Grant` button.

## Do's and Don'ts

### Do:
- **Do** back floating panels with a single native macOS 26+ `NSGlassEffectView` (`22px` continuous radius), falling back automatically to `NSVisualEffectView(.hudWindow)` on macOS 14–15 and opaque `NSColor.windowBackgroundColor` when Reduce Transparency is enabled.
- **Do** encode every Boss vs Elite and spawn-state difference with geometry as well as color (45° rounded diamonds for Bosses, circles for Elites, `[4, 2.5]` dashed white collars for conditional spawns, and dimmed `checkmark` badges for cleared stops).
- **Do** use `.monospacedDigit()` (`tnum`) on SF Pro Rounded and SF Pro numeric readouts so live OCR and alignment telemetry never shift horizontally.
- **Do** case every map-overlay vector stroke in white (`6.0pt` under `3.0pt` routes, `4.2pt` under `2.2pt` chevrons and focus rings, `2.3pt` pin collars) and back the Dark Mode `lockStatusPill` with `rgba(20, 23, 31, 0.68)` so elements stay legible over ZZZ's light-gray floorplan.
- **Do** isolate destructive `Reset Run` on the trailing side of the footer bar behind a `Divider()`, rendering solid `destructive-red` with white `#ffffff` ink when clears exist and keeping it disabled at `65%` opacity on `primary 8%` fill when empty.
- **Do** honor `accessibilityDisplayShouldReduceMotion` with instant `0ms` show/hide cutovers instead of the `160ms` / `140ms` fade animations.

### Don't:
- **Don't** introduce CSS or SwiftUI gradients (`LinearGradient`, `RadialGradient`, `AngularGradient`, `MeshGradient`) on any surface, card, pill, or route line.
- **Don't** nest `.nativeGlass(...)` surfaces inside `DockedHUDPanel` or other glass containers; keep inner HUD controls as flat semantic tints (`11%–24%`) with `0.75pt–1pt` hairline borders.
- **Don't** duplicate category names in map tags or list rows when shape and color already convey Boss vs Elite.
- **Don't** reuse Boss crimson (`#ff383c`) or Elite amber (`#ff8d28`) for multi-floor zone bars; keep floor zones in distinct architectural blues, teals, and indigo (`#0088ff`, `#00c3d0`, `#6155f5`).
- **Don't** use raw Unicode dots, emoji, or custom icon packs where native SF Symbols exist (`scope`, `viewfinder.circle.fill`, `crown.fill`, `bolt.fill`, `star.fill`, `flame.fill`, `wind`, `checkmark`).
- **Don't** allow live map metadata pills to drop below the `11pt` font floor or overlap neighboring pins and bottom-left controller prompts (`145×96px` keep-out box).
