set shell := ["zsh", "-cu"]

default:
    @just --list

# Sync latest Boss & Elite POI coordinates from knowaboo.com into data/ and bundled app resources
sync:
    python3 scripts/sync_data.py

# Build release binary with Sparkle + icon into dist/ZZZEnigmaRouter.app
build:
    bash scripts/build_app.sh dist

# Package dist/ZZZEnigmaRouter_<version>_arm64.dmg and .sha256
dmg: build
    bash scripts/package-dmg.sh dist/ZZZEnigmaRouter.app dist

# Build and launch the menu-bar overlay app from dist/
run: build
    open dist/ZZZEnigmaRouter.app

# Run unit tests (core parsing, routing, OCR detection, alignment)
test:
    swift test --disable-index-store

# Clean build outputs
clean:
    rm -rf .build build dist
