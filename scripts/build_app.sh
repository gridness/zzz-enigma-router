#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT_DIR="${1:-${ROOT}/dist}"
APP_NAME="ZZZEnigmaRouter"
APP_BUNDLE="${OUT_DIR}/${APP_NAME}.app"
CONTENTS="${APP_BUNDLE}/Contents"
MACOS_DIR="${CONTENTS}/MacOS"
FRAMEWORKS_DIR="${CONTENTS}/Frameworks"
RESOURCES_DIR="${CONTENTS}/Resources"

cd "${ROOT}"

BUILD_CONFIG="${ZZZ_BUILD_CONFIG:-release}"
if [[ "${BUILD_CONFIG}" != "release" && "${BUILD_CONFIG}" != "debug" ]]; then
    echo "error: ZZZ_BUILD_CONFIG must be 'release' or 'debug', got '${BUILD_CONFIG}'" >&2
    exit 1
fi

echo "==> Validating Resources/Info.plist..."
plutil -lint Resources/Info.plist >/dev/null
VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' Resources/Info.plist)"

ICON_TMP_DIR="$(mktemp -d)"
ICON_TMP="${ICON_TMP_DIR}/${APP_NAME}.icns"
trap 'rm -rf "${ICON_TMP_DIR}"' EXIT

echo "==> Generating app icon in background..."
swift "${ROOT}/scripts/generate-icon.swift" "${ICON_TMP}" &
ICON_PID=$!

echo "==> Building ${APP_NAME} v${VERSION} (${BUILD_CONFIG}, arm64)..."
swift build -c "${BUILD_CONFIG}" --arch arm64 --disable-index-store

CANDIDATE_BIN_DIR=".build/arm64-apple-macosx/${BUILD_CONFIG}"
if [[ -x "${CANDIDATE_BIN_DIR}/${APP_NAME}" ]]; then
    BIN_DIR="${CANDIDATE_BIN_DIR}"
else
    BIN_DIR="$(swift build -c "${BUILD_CONFIG}" --arch arm64 --show-bin-path)"
fi
BIN_PATH="${BIN_DIR}/${APP_NAME}"
RESOURCE_BUNDLE="${BIN_DIR}/ZZZEnigmaRouter_ZZZEnigmaCore.bundle"

wait "${ICON_PID}"

if [[ ! -x "${BIN_PATH}" ]]; then
    echo "error: expected built binary at ${BIN_PATH}" >&2
    exit 1
fi

# Locate Sparkle.framework unpacked by SwiftPM
SPARKLE_FW=""
for candidate in \
    "${BIN_DIR}/Sparkle.framework" \
    ".build/artifacts/sparkle/Sparkle/Sparkle.xcframework/macos-arm64_x86_64/Sparkle.framework" \
    $(find .build -path "*/Sparkle.xcframework/macos-*/Sparkle.framework" -maxdepth 6 2>/dev/null || true)
do
    if [[ -d "${candidate}" ]]; then
        SPARKLE_FW="${candidate}"
        break
    fi
done

if [[ -z "${SPARKLE_FW}" ]]; then
    echo "error: could not locate Sparkle.framework inside .build/" >&2
    exit 1
fi

rm -rf "${APP_BUNDLE}"
mkdir -p "${MACOS_DIR}" "${FRAMEWORKS_DIR}" "${RESOURCES_DIR}"

cp "Resources/Info.plist" "${CONTENTS}/Info.plist"
cp "${BIN_PATH}" "${MACOS_DIR}/${APP_NAME}"
chmod +x "${MACOS_DIR}/${APP_NAME}"

echo "==> Embedding Sparkle.framework from ${SPARKLE_FW}..."
ditto "${SPARKLE_FW}" "${FRAMEWORKS_DIR}/Sparkle.framework"

if ! otool -l "${MACOS_DIR}/${APP_NAME}" | grep -q "@executable_path/../Frameworks"; then
    install_name_tool -add_rpath "@executable_path/../Frameworks" "${MACOS_DIR}/${APP_NAME}"
fi

mv "${ICON_TMP}" "${RESOURCES_DIR}/${APP_NAME}.icns"
if [[ -d "${RESOURCE_BUNDLE}" ]]; then
    ditto "${RESOURCE_BUNDLE}" "${RESOURCES_DIR}/ZZZEnigmaRouter_ZZZEnigmaCore.bundle"
fi
cp "${ROOT}/data/enigma-points.json" "${RESOURCES_DIR}/enigma-points.json"

echo "==> Ad-hoc code signing ${APP_BUNDLE} (nested Sparkle XPC/Updater inside-out)..."
SPARKLE_B="${FRAMEWORKS_DIR}/Sparkle.framework/Versions/B"
for nested in \
    "${SPARKLE_B}/XPCServices/Installer.xpc" \
    "${SPARKLE_B}/XPCServices/Downloader.xpc" \
    "${SPARKLE_B}/Autoupdate" \
    "${SPARKLE_B}/Updater.app" \
    "${FRAMEWORKS_DIR}/Sparkle.framework"
do
    if [[ -e "${nested}" ]]; then
        codesign --force --sign - "${nested}"
    fi
done
codesign --force --sign - "${MACOS_DIR}/${APP_NAME}"
codesign --force --sign - --identifier "dev.gridness.zzz-enigma-router" "${APP_BUNDLE}"
codesign --verify --deep --strict "${APP_BUNDLE}"

echo "==> Built ${APP_BUNDLE}"
