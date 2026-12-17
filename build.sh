#!/bin/bash
set -eu
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
app="$tmp/ScreenPilot.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
icons="$tmp/ScreenPilot.iconset"
mkdir "$icons"
for size in 16 32 128 256 512; do
    for scale in 1 2; do
        pixels=$((size * scale))
        suffix=""
        if [ "$scale" = 2 ]; then suffix="@2x"; fi
        sips -z "$pixels" "$pixels" assets/ScreenPilot.png --out "$icons/icon_${size}x${size}${suffix}.png" >/dev/null
    done
done
iconutil -c icns "$icons" -o "$app/Contents/Resources/ScreenPilot.icns"
cp -R Resources/*.lproj "$app/Contents/Resources/"
cp LICENSE "$app/Contents/Resources/LICENSE"
swiftc -O -target arm64-apple-macosx15.0 Localization.swift Policy.swift Display.swift DDC.swift Gamma.swift Brightness.swift Settings.swift main.swift -o "$app/Contents/MacOS/ScreenPilot"
# Keep the original bundle identifier so existing preferences carry over.
cat > "$app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleDevelopmentRegion</key><string>en</string>
<key>CFBundleIdentifier</key><string>local.qfzc.LidOpen</string>
<key>CFBundleExecutable</key><string>ScreenPilot</string>
<key>CFBundleIconFile</key><string>ScreenPilot.icns</string>
<key>CFBundleName</key><string>ScreenPilot</string>
<key>CFBundleShortVersionString</key><string>0.2.0</string>
<key>CFBundleVersion</key><string>0.2.0</string>
<key>LSMinimumSystemVersion</key><string>15.0</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>LSUIElement</key><true/>
</dict></plist>
PLIST
codesign --force -s - "$app"

install_screenpilot() {
    mkdir -p "$1"
    rsync -a --checksum "$app/" "$1/"
    codesign --verify --strict "$1"
    echo "Installed $1"
}

install_screenpilot "$HOME/Applications/ScreenPilot.app"
# Keep an existing installation in sync when Launch Services prefers it.
system_app="/Applications/ScreenPilot.app"
if [[ -d "$system_app" && "$(plutil -extract CFBundleIdentifier raw "$system_app/Contents/Info.plist" 2>/dev/null)" == local.qfzc.LidOpen ]]; then
    if [[ -w "$system_app/Contents/MacOS" ]]; then
        install_screenpilot "$system_app"
    else
        echo "Cannot update $system_app. Open $HOME/Applications/ScreenPilot.app instead." >&2
    fi
fi
