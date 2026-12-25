#!/bin/bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
APP_NAME="FretBox"
APP_BUNDLE="/Applications/${APP_NAME}.app"
ICONSET_DIR="${ROOT_DIR}/.build/AppIcon.iconset"
BASE_ICON_PNG="${ROOT_DIR}/.build/AppIcon-1024.png"

cd "${ROOT_DIR}"
swift build -c release

BIN_DIR="$(swift build -c release --show-bin-path)"
BIN_PATH="${BIN_DIR}/${APP_NAME}"

# Generate guitar fretboard app icon (.icns)
mkdir -p "${ROOT_DIR}/.build"
swift "${ROOT_DIR}/scripts/generate-icon.swift" "${BASE_ICON_PNG}"

rm -rf "${ICONSET_DIR}"
mkdir -p "${ICONSET_DIR}"
for sz in 16 32 128 256 512; do
    sips -z "${sz}" "${sz}" "${BASE_ICON_PNG}" --out "${ICONSET_DIR}/icon_${sz}x${sz}.png" >/dev/null
    dbl=$((sz * 2))
    sips -z "${dbl}" "${dbl}" "${BASE_ICON_PNG}" --out "${ICONSET_DIR}/icon_${sz}x${sz}@2x.png" >/dev/null
done

rm -rf "${APP_BUNDLE}"
mkdir -p "${APP_BUNDLE}/Contents/MacOS" "${APP_BUNDLE}/Contents/Resources"
cp "${BIN_PATH}" "${APP_BUNDLE}/Contents/MacOS/${APP_NAME}"
iconutil -c icns "${ICONSET_DIR}" -o "${APP_BUNDLE}/Contents/Resources/AppIcon.icns"

# Copy SwiftPM resource bundles (contains licks_single.json & licks_overlay.json)
for bundle in "${BIN_DIR}"/*.bundle; do
    if [ -d "${bundle}" ]; then
        cp -R "${bundle}" "${APP_BUNDLE}/Contents/Resources/"
        cp -R "${bundle}" "${APP_BUNDLE}/"
    fi
done

cat > "${APP_BUNDLE}/Contents/Info.plist" <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key>
    <string>FretBox</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>com.nanonigit.FretBox</string>
    <key>CFBundleName</key>
    <string>FretBox</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.1.0</string>
    <key>CFBundleVersion</key>
    <string>2</string>
    <key>LSMinimumSystemVersion</key>
    <string>15.0</string>
    <key>NSHighResolutionCapable</key>
    <true/>
</dict>
</plist>
EOF

echo "Built ${APP_BUNDLE}"
