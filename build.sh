#!/bin/bash
set -eu
cd "$(dirname "$0")"
app="$HOME/Applications/LidOpen.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp -R Resources/*.lproj "$app/Contents/Resources/"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
icons="$tmp/LidOpen.iconset"
mkdir "$icons"
for size in 16 32 128 256 512; do
    for scale in 1 2; do
        pixels=$((size * scale))
        suffix=""
        if [ "$scale" = 2 ]; then suffix="@2x"; fi
        sips -z "$pixels" "$pixels" assets/LidOpen.png --out "$icons/icon_${size}x${size}${suffix}.png" >/dev/null
    done
done
iconutil -c icns "$icons" -o "$app/Contents/Resources/LidOpen.icns"
cp -R Resources/*.lproj "$app/Contents/Resources/"
swiftc -O Localization.swift Display.swift Settings.swift main.swift -o "$app/Contents/MacOS/LidOpen"
cat > "$app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleDevelopmentRegion</key><string>en</string>
<key>CFBundleIdentifier</key><string>local.qfzc.LidOpen</string>
<key>CFBundleExecutable</key><string>LidOpen</string>
<key>CFBundleIconFile</key><string>LidOpen.icns</string>
<key>CFBundleName</key><string>LidOpen</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>LSUIElement</key><true/>
</dict></plist>
PLIST
codesign --force -s - "$app"
