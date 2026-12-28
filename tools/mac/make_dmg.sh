#!/bin/bash
# Builds Nexo for macOS (Release) and packs it into a DMG on the Desktop: ~/Desktop/Nexo-macOS.dmg
#
#   bash tools/mac/make_dmg.sh
set -euo pipefail
cd "$(dirname "$0")/../.."

OUT="$HOME/Library/Caches/Nexo-Build"
APP="$OUT/Build/Products/Release/AirBridge.app"

echo "== собираю Nexo (Release)…"
xcodebuild -project macOS/AirBridge.xcodeproj -scheme AirBridge -configuration Release \
    -destination 'platform=macOS' -derivedDataPath "$OUT" \
    -allowProvisioningUpdates -allowProvisioningDeviceRegistration \
    build 2>&1 | tail -15

if [ ! -d "$APP" ]; then
    echo "!! сборка не дала приложения ($APP)"
    exit 1
fi

STAGE="$(mktemp -d)"
cp -R "$APP" "$STAGE/Nexo.app"
ln -s /Applications "$STAGE/Applications"

DMG="$HOME/Desktop/Nexo-macOS.dmg"
rm -f "$DMG"
echo "== собираю DMG…"
hdiutil create -volname "Nexo" -srcfolder "$STAGE" -ov -format UDZO "$DMG" >/dev/null
rm -rf "$STAGE"

echo "готово: $DMG"
