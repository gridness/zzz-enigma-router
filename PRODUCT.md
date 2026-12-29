# Product

<!-- impeccable:product-schema 1 -->

## Platform

ios

## Users
Zenless Zone Zero (ZZZ) players running the game on Apple Silicon Macs via PlayCover (`com.HoYoverse.Nap`) in English, playing the weekly extraction mode (*Enigma of the Labyrinth / Operation Bagel*) primarily with a game controller.

## Product Purpose
Provide a passive, anti-cheat-safe native macOS overlay that detects when the player opens the in-game Enigma map and immediately shows all Boss and Elite spawns plus an uncrossed sweep route—both aligned live onto the in-game map and in a glanceable floating companion HUD—then disappears completely once the map closes.

## Positioning
Zero-injection native macOS vision pipeline (`ScreenCaptureKit` + Apple `Vision` OCR + sub-5ms bit-packed floor-mask tracking) that locks onto pan and zoom on PlayCover ZZZ automatically without reading game memory or cluttering combat.

## Operating Context
- Runs as a lightweight macOS menu-bar utility (`LSUIElement`) alongside PlayCover ZZZ (`com.HoYoverse.Nap`) in fullscreen or windowed Spaces.
- Controller-first workflow: players glance at the map for 2–4 seconds mid-run to plan their next Boss/Elite push; hands-off auto-show/hide and global hotkeys (`⌥⌘M`, `⌥⌘H`, `⌥⌘A`, `⌥⌘R`, `⌥⌘X`, `⌥⌘L`) take precedence over mouse-heavy interaction, with optional click-to-clear when using trackpad/mouse.
- Hides completely when the in-game map closes so combat has zero screen clutter.
- Targets macOS 26+ (Tahoe / 27) with automatic native material fallback for macOS 14–15.

## Capabilities and Constraints
- **Maps supported:** Janus Illusion, Suburbs Illusion, Darkwater Research Center (3 floor zones: Energy Module, Laboratory, Soul Shrine).
- **Target scope:** Bosses and Elites only (`boss`, `boss-cacophony`, `boss-special`, `elite`, `elite-cacophony`), with floor (`F1`–`F3`, `B1`), upgrade/downgrade (`↑B`, `↓E`), and conditional spawn (`?`) metadata.
- **Dual surfaces:** Click-through Aligned Map Overlay (`NSPanel`) projected over the live PlayCover map viewport + Docked Companion HUD (`NSPanel`) + Menu Bar Popover + Offline Screenshot Calibration Preview window.
- **Data sourcing:** Bundled `data/enigma-points.json` refreshed from public GitHub (`gridness/zzz-enigma-router`, licensed under `KPLNC-1.0`); reference `.webp` maps fetched at runtime from `knowaboo.com` (`@KELZERO` attribution) and cached locally.
- **Strict constraint:** Anti-cheat safe (screen capture and non-activating panels only; no memory hooks or injection).

## Brand Commitments
- **Name:** ZZZ Enigma Router
- **Pinned aesthetic:** macOS native, Liquid Glass design (first-party macOS 26+ Liquid Glass materials, SF Pro typography, SF Symbols, semantic system colors, native macOS controls, automatic native material fallback on macOS 14–15).

## Evidence on Hand
- Calibrated real PlayCover ZZZ screenshot (`Janus Illusion`, 2000×1255, English UI, controller prompts) verifying OCR detection and 77% Dice lock in 44 ms cold / 4.9 ms warm.
- Live Boss & Elite dataset in `data/enigma-points.json` (Janus: 28, Suburbs: 19, Darkwater: 26).

## Product Principles
1. **Glanceable at controller distance:** Every Boss vs Elite, modifier, and next step reads in under two seconds without hovering or scrolling.
2. **Disappear during combat:** Zero chrome on screen when the in-game map is closed; stay strictly click-through on the aligned overlay.
3. **Native Mac citizen first:** Feel indistinguishable from a first-party macOS Liquid Glass utility, not a third-party dark gaming HUD.
4. **Honest state:** Lock confidence, active map, permission state, and data freshness are clear without noise.

## Accessibility & Inclusion
- Respect system Light/Dark appearance, Reduced Transparency, and Reduce Motion where applicable while preserving high contrast against ZZZ's light-gray map floorplan.
