set shell := ["zsh", "-cu"]

default:
    @just --list

# Sync latest Boss & Elite POI coordinates from knowaboo.com into data/ and bundled app resources
sync:
    python3 scripts/sync_data.py

# Build release binary and package into build/ZZZEnigmaRouter.app
build:
    bash scripts/build_app.sh

# Build and launch the menu-bar overlay app
run: build
    open build/ZZZEnigmaRouter.app

# Install ZZZEnigmaRouter.app into /Applications
install: build
    rm -rf /Applications/ZZZEnigmaRouter.app
    cp -R build/ZZZEnigmaRouter.app /Applications/ZZZEnigmaRouter.app
    @echo "Installed to /Applications/ZZZEnigmaRouter.app"

# Run unit tests (core parsing, routing, OCR detection, alignment)
test:
    swift test

# Clean build outputs
clean:
    rm -rf .build build
