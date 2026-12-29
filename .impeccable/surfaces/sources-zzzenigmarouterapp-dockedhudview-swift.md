---
version: 1
slug: "sources-zzzenigmarouterapp-dockedhudview-swift"
primary_target: "Sources/ZZZEnigmaRouterApp/DockedHUDView.swift"
related_targets: ["Sources/ZZZEnigmaRouterApp/AlignedOverlayView.swift","Sources/ZZZEnigmaRouterApp/MenuBarPopoverView.swift","Sources/ZZZEnigmaRouterApp/OverlayPanels.swift"]
---

# Surface Brief: ZZZ Enigma Router Native macOS Liquid Glass Redesign

- **Scope:** All user-facing surfaces of the native macOS Swift app (`AlignedOverlayView`, `DockedHUDView`, `MenuBarPopoverView`, `OverlayPanels`, `PreviewScreenshotView`).
- **Mode:** Operate (controller-first macOS gaming utility).
- **Audience & Job:** Apple Silicon Mac player running Zenless Zone Zero via PlayCover (`com.HoYoverse.Nap`) on a controller, opening the Enigma map for 2–4 seconds mid-run to spot Bosses & Elites and follow an uncrossed sweep route, then closing the map to zero screen clutter.
- **Constraints:** Anti-cheat safe (screen-only), Bosses & Elites only, macOS 26+ native Liquid Glass with automatic native material fallback on macOS 14–15, **zero CSS/SwiftUI gradients anywhere** (user steer: pure native Liquid Glass materials and flat semantic colors only).

## Direction contract

- **THESIS:** Replace the dark neon gaming HUD with a genuine first-party macOS 26+ Liquid Glass utility where Boss/Elite hierarchy reads in two seconds at controller distance through native tinted glass capsules, shape+geometry states, and zero decorative gradients.
- **OWN-WORLD:** Pure native macOS Liquid Glass (`NSGlassEffectView`, SwiftUI `.glassEffect`, `GlassEffectContainer`, `.buttonStyle(.glass)` on macOS 26+; flat native `.regularMaterial` / `.ultraThinMaterial` fallback on macOS 14–15), SF Pro + SF Pro Rounded tabular numerals, SF Symbols (`crown.fill`, `bolt.fill`, `star.fill`, `flame.fill`), semantic system colors (ruby crimson for Boss, cyan for Cacophony, silver-slate for Special Boss, amber for Elite, system accent blue for route ribbon), zero gradients anywhere.
- **STORY:** Player opens the Enigma map in ZZZ; the floating glass status pill and numbered Boss/Elite markers lock onto pan & zoom in under 50 ms while the companion Liquid Glass HUD blooms beside the map showing Boss/Cacophony/Elite counts, proportional floor-zone extent, minimap with live viewport frame, and lifted Next-Up target cards; closing the map hides everything cleanly.
- **FIRST VIEWPORT:** Top-left floating Liquid Glass lock pill over the live map viewport (`Janus Illusion · 12 Bosses · 16 Elites · 77%`), crisp vector route ribbon with white casing and shape-coded pins (rounded-diamond Bosses, circular Elites, dashed ring for conditional RNG spawns, dimmed receded cleared pins); right-side floating Liquid Glass HUD (`NSGlassEffectView` panel backing) holding header + Bosses Only glass pill, native segmented map picker, 3 semantic-tinted Liquid Glass count capsules, proportional zone bar, clean minimap with live viewport box & player ping, lifted Next-Up target list with zero duplicate labels, and an isolated bottom bar separating Lock HUD from destructive Reset Run.
- **FORM:** Tinted Glass HUD (grounded candidate #4, `seed:03e41684524ca033`), raised with geometry-independent states (Exposure Record), isolated destructive Reset Run (Dev Console), proportional floor-zone bar (Acetate Tab Board), lifted next-target focus (Streaming Wall), and zero duplicate labels (Saville Sleeve), strictly honoring user steer to eliminate all gradients.
- **FINISH:** "unreviewed and undocumented is unfinished; this build ends with the finish review, the verdict, DESIGN.md, and every shipping raster carrying its provenance"
