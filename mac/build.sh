#!/bin/sh
# Builds mac/build/Board.app, a native window onto this repo's board (it runs server.py itself; no Docker needed).
# Rebuild only if the repo or python3 moves: the app reads index.html and server.py from the repo each launch.
set -e
cd "$(dirname "$0")"
REPO=$(cd .. && pwd)
PY=$(command -v python3) || { echo "python3 not found"; exit 1; }
APP=build/Board.app
rm -rf "$APP" build/Board.iconset
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
swiftc -O Board.swift -o "$APP/Contents/MacOS/Board"
swift icon.swift build/Board.iconset
iconutil -c icns build/Board.iconset -o "$APP/Contents/Resources/Board.icns"
cat > "$APP/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleName</key><string>Board</string>
  <key>CFBundleDisplayName</key><string>Board</string>
  <key>CFBundleIdentifier</key><string>local.board</string>
  <key>CFBundleExecutable</key><string>Board</string>
  <key>CFBundleIconFile</key><string>Board</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>1.0</string>
  <key>LSMinimumSystemVersion</key><string>13.0</string>
  <key>NSHighResolutionCapable</key><true/>
  <key>NSAppTransportSecurity</key><dict><key>NSAllowsLocalNetworking</key><true/></dict>
  <key>BoardRepo</key><string>$REPO</string>
  <key>BoardPython</key><string>$PY</string>
</dict></plist>
EOF
codesign -s - --force "$APP"
echo "Built $(pwd)/$APP"
