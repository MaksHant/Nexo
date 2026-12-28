#!/bin/bash
# Builds Nexo for macOS from this checkout and restarts it - the same thing Xcode's Run does, without the clicks.
#
#   bash tools/mac/rebuild.sh
#
# The app goes to ~/Library/Caches/Nexo-Build (not inside the repo, so nothing shows up in git).
set -euo pipefail
cd "$(dirname "$0")/../.."

OUT="$HOME/Library/Caches/Nexo-Build"
APP="$OUT/Build/Products/Debug/AirBridge.app"

echo "== собираю Nexo (macOS)…"
xcodebuild -project macOS/AirBridge.xcodeproj -scheme AirBridge -configuration Debug \
    -destination 'platform=macOS' -derivedDataPath "$OUT" \
    -allowProvisioningUpdates -allowProvisioningDeviceRegistration \
    build 2>&1 | tail -25

if [ ! -d "$APP" ]; then
    echo "!! сборка не дала приложения ($APP) — смотри ошибки выше"
    exit 1
fi

echo "== перезапускаю Nexo…"
osascript -e 'tell application "AirBridge" to quit' >/dev/null 2>&1 || true
osascript -e 'tell application "Nexo" to quit' >/dev/null 2>&1 || true
sleep 2
open "$APP"
echo "== готово, Nexo запущен"
