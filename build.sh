#!/usr/bin/env bash
# Builds Pomodoor.app in this folder. Needs macOS 14 and Apple's command line tools.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"

swift build -c release
bin="$(swift build -c release --show-bin-path)"
app="Pomodoor.app"

pkill -x Pomodoor || true      # close a running copy, so the new one can open
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$bin/Pomodoor" "$app/Contents/MacOS/"
cp Info.plist "$app/Contents/"
cp -R Resources/. "$app/Contents/Resources/"
codesign --force --sign - "$app"

echo "Built $app. To install it: cp -R $app /Applications/"
