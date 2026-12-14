#!/bin/bash
set -eu
cd "$(dirname "$0")"
app="$HOME/Applications/LidOpen.app"
mkdir -p "$app/Contents/MacOS"
swiftc -O Display.swift Settings.swift main.swift -o "$app/Contents/MacOS/LidOpen"
cat > "$app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>local.qfzc.LidOpen</string>
<key>CFBundleExecutable</key><string>LidOpen</string>
<key>CFBundleName</key><string>LidOpen</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>LSUIElement</key><true/>
</dict></plist>
PLIST
codesign --force -s - "$app"
