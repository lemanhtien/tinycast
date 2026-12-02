#!/bin/bash
# Build this fork, sign it, and install it as /Applications/Tinycast Fork.app. Usage: build-fork.sh
set -euo pipefail
cd "$(dirname "$0")/.." || exit 1

# Gitignored: names CODE_SIGN_IDENTITY and DEVELOPMENT_TEAM, which belong to a borrowed account.
CONFIG="Config/Fork.xcconfig"
# Any id but upstream's makes ReleaseChannel `.development`, so the updater never runs.
BUNDLE_ID="com.tienle.tinycast"
DERIVED="build/ForkDerivedData"
INSTALLED="/Applications/Tinycast Fork.app"

[ -f "$CONFIG" ] || {
    echo "✗ $CONFIG not found. It needs CODE_SIGN_IDENTITY and DEVELOPMENT_TEAM." >&2
    exit 1
}

echo "▸ Building Tinycast ($BUNDLE_ID, Release)…"
xcodebuild -project Tinycast.xcodeproj -scheme Tinycast -configuration Release \
    -derivedDataPath "$DERIVED" -xcconfig "$CONFIG" \
    ARCHS=arm64 ONLY_ACTIVE_ARCH=NO CODE_SIGN_STYLE=Manual OTHER_CODE_SIGN_FLAGS="--timestamp=none" \
    TINYCAST_BUNDLE_IDENTIFIER="$BUNDLE_ID" \
    -quiet build

APP="$DERIVED/Build/Products/Release/Tinycast.app"
codesign --verify --deep --strict "$APP"

echo "▸ Installing $INSTALLED"
osascript -e "tell application id \"$BUNDLE_ID\" to quit" 2>/dev/null || true
for _ in $(seq 40); do
    pgrep -f "$INSTALLED/Contents/MacOS/" >/dev/null || break
    sleep 0.5
done
if pgrep -f "$INSTALLED/Contents/MacOS/" >/dev/null; then
    echo "✗ Tinycast Fork is still running; quit it and run this again." >&2
    exit 1
fi
rm -rf "$INSTALLED"
ditto "$APP" "$INSTALLED"
open "$INSTALLED"
echo "✓ $INSTALLED"
