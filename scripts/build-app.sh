#!/bin/bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
APP_NAME="FretBox"
APP_BUNDLE="${APP_BUNDLE_OVERRIDE:-/Applications/${APP_NAME}.app}"
STAGING_BUNDLE="${ROOT_DIR}/.build/staging/${APP_NAME}.app"
OFFICIAL_ICNS="${ROOT_DIR}/Resources/AppIcon/AppIcon.icns"
OFFICIAL_PNG="${ROOT_DIR}/Resources/AppIcon/FretBox.png"
ICONSET_DIR="${ROOT_DIR}/.build/AppIcon.iconset"

cd "${ROOT_DIR}"
swift build -c release

BIN_DIR="$(swift build -c release --show-bin-path)"
BIN_PATH="${BIN_DIR}/${APP_NAME}"

# Prepare staging app bundle first so /Applications is only replaced after build & verification
rm -rf "${STAGING_BUNDLE}"
mkdir -p "${STAGING_BUNDLE}/Contents/MacOS" "${STAGING_BUNDLE}/Contents/Resources"
cp "${BIN_PATH}" "${STAGING_BUNDLE}/Contents/MacOS/${APP_NAME}"

# Use official provided ICNS verbatim; fallback to iconutil from official PNG if ICNS is absent
if [ -f "${OFFICIAL_ICNS}" ]; then
    cp "${OFFICIAL_ICNS}" "${STAGING_BUNDLE}/Contents/Resources/AppIcon.icns"
elif [ -f "${OFFICIAL_PNG}" ]; then
    rm -rf "${ICONSET_DIR}"
    mkdir -p "${ICONSET_DIR}"
    for sz in 16 32 128 256 512; do
        sips -z "${sz}" "${sz}" "${OFFICIAL_PNG}" --out "${ICONSET_DIR}/icon_${sz}x${sz}.png" >/dev/null
        dbl=$((sz * 2))
        sips -z "${dbl}" "${dbl}" "${OFFICIAL_PNG}" --out "${ICONSET_DIR}/icon_${sz}x${sz}@2x.png" >/dev/null
    done
    iconutil -c icns "${ICONSET_DIR}" -o "${STAGING_BUNDLE}/Contents/Resources/AppIcon.icns"
else
    echo "Error: Official icon assets not found in Resources/AppIcon/" >&2
    exit 1
fi

# Copy SwiftPM resource bundles into Contents/Resources (required for strict macOS codesign)
for bundle in "${BIN_DIR}"/*.bundle; do
    if [ -d "${bundle}" ]; then
        cp -R "${bundle}" "${STAGING_BUNDLE}/Contents/Resources/"
    fi
done

cat > "${STAGING_BUNDLE}/Contents/Info.plist" <<'EOF'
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

# Ad-hoc sign and verify staging bundle before promoting
codesign --force --deep --sign - "${STAGING_BUNDLE}"
codesign --verify --deep --strict "${STAGING_BUNDLE}"

if [ "${APP_BUNDLE}" != "${STAGING_BUNDLE}" ]; then
    rm -rf "${APP_BUNDLE}"
    cp -R "${STAGING_BUNDLE}" "${APP_BUNDLE}"
    codesign --verify --deep --strict "${APP_BUNDLE}"
    # Refresh LaunchServices registration scoped only to this app bundle
    /System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "${APP_BUNDLE}" >/dev/null 2>&1 || true
    touch "${APP_BUNDLE}"
fi

echo "Built ${APP_BUNDLE}"
