# ZZZ Enigma Router

Native macOS Liquid Glass menu-bar overlay for **Zenless Zone Zero — Enigma of the Labyrinth (Operation Bagel)** running via PlayCover (`com.HoYoverse.Nap`).

Built with first-party macOS 26+ Liquid Glass (`NSGlassEffectView`, SwiftUI `.glassEffect`, `.buttonStyle(.glass)`) with automatic native material fallback on macOS 14–15, plus Reduced Transparency and Reduce Motion support. Anti-cheat safe: uses `ScreenCaptureKit` + Apple `Vision` + non-activating `NSPanel` windows only (zero process or memory injection).

## What It Does
- **Auto-detects** when the Enigma map screen (`Legend` + `Mission`/`Wishlist`) is open in PlayCover ZZZ and identifies the active map (**Janus Illusion**, **Suburbs Illusion**, **Darkwater Research Center**).
- **Aligned Map Overlay (AR):** locks onto pan & zoom in real time (bit-packed floor-mask matching) and projects **Boss & Elite** pins, floor/modifier tags (`F2`, `B1`, `↑B`, `↓E`, `?`), and an uncrossed sweep route directly over the in-game map.
- **Docked Companion HUD:** floating minimap + clickable Boss/Elite route checklist with live viewport box, detected player ping, and run progress tracking.
- **GitHub-backed POI Data:** ships with bundled Boss & Elite coordinates (`data/enigma-points.json`) and refreshes automatically from this repository's `main` branch. Reference map images are cached locally in `~/Library/Caches/ZZZEnigmaRouter/maps/`.

## Install (Homebrew)
```bash
brew install --cask gridness/oosama/zzz-enigma-router
xattr -dr com.apple.quarantine /Applications/ZZZEnigmaRouter.app
```
Includes **Sparkle 2** automatic updates from GitHub Releases (`appcast.xml`).

## Build from Source
Requires macOS 14+ (Apple Silicon recommended) and Xcode Command Line Tools (`swift`).

```bash
just build      # builds release app with Sparkle & icon -> dist/ZZZEnigmaRouter.app
just dmg        # packages dist/ZZZEnigmaRouter_<version>_arm64.dmg + .sha256
just run        # builds and opens dist/ZZZEnigmaRouter.app
just test       # runs ZZZEnigmaCore unit tests
just sync       # refreshes data/enigma-points.json from knowaboo.com
```

On first launch, grant **Screen Recording** permission in **System Settings → Privacy & Security → Screen & System Audio Recording** so the app can read the PlayCover ZZZ window.

You can also test alignment offline anytime from the menu bar via **Test Screenshot…**.

## Global Hotkeys
| Shortcut | Action |
|---|---|
| `⌥⌘M` | Toggle Aligned Map Overlay |
| `⌥⌘H` | Toggle Docked Companion HUD |
| `⌥⌘A` | Toggle Auto-Detect Map Open vs Pinned |
| `⌥⌘R` | Force Re-align |
| `⌥⌘X` | Reset Cleared Targets (New Run) |
| `⌥⌘L` | Lock / Unlock HUD Click-Through |

## Pin Legend
- **Crimson Rounded Diamond** — Boss
- **Cyan Rounded Diamond** — Cacophony Boss
- **Slate Rounded Diamond** — Special Boss
- **Amber Circle** — Elite
- **Teal Circle** — Cacophony Elite
- **Badges:** `F1`–`F3` / `B1` (floor), `↑B` (may become Boss), `↓E` (may drop to Elite), `?` + dashed collar (conditional spawn)

## Attribution
Map visuals and enemy coordinate sources are credited to **[@KELZERO](https://www.reddit.com/user/kelzero/)** ([map album](https://imgur.com/a/cTlwhvc)) and **[Knowaboo ZZZ Interactive Map](https://knowaboo.com/map/)**. Reference `.webp` maps are fetched at runtime and cached locally — not redistributed in this repository.

## License
Licensed under **King Public License No Claude Version 1.0 (`KPLNC-1.0`)**. See [LICENSE](LICENSE).
