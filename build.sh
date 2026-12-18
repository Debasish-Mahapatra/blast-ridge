#!/bin/zsh
set -eu
cd "${0:A:h}"
app="Blast Ridge.app"
mkdir -p "$app/Contents/"{MacOS,Resources}
cp art/* "$app/Contents/Resources/"
cat > "$app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleName</key><string>Blast Ridge</string>
<key>CFBundleIdentifier</key><string>local.blastridge.game</string>
<key>CFBundleExecutable</key><string>BlastRidge</string>
<key>CFBundleIconFile</key><string>Launcher</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>3.0</string>
<key>CFBundleVersion</key><string>3</string>
<key>LSMinimumSystemVersion</key><string>14.0</string>
<key>NSHighResolutionCapable</key><true/>
<key>NSPrincipalClass</key><string>NSApplication</string>
<key>LSApplicationCategoryType</key><string>public.app-category.games</string>
</dict></plist>
PLIST
swiftc -target arm64-apple-macos14.0 "${1:--Onone}" Arena.swift Engine.swift Orbit.swift Paint.swift View.swift Lobby.swift Tests.swift main.swift -o "$app/Contents/MacOS/BlastRidge"
codesign --force --sign - "$app"
mkdir -p .build/test-output
(
    cd .build/test-output
    "../../$app/Contents/MacOS/BlastRidge" --test
)
