#!/bin/bash
set -e
cd "$(dirname "$0")"
APP=CleanKeyboard.app
rm -rf $APP; mkdir -p $APP/Contents/MacOS
swiftc -O main.swift -o $APP/Contents/MacOS/CleanKeyboard
mkdir -p $APP/Contents/Resources
S=$(mktemp -d)
swiftc gen_icon.swift -o $S/gen && $S/gen $S/AppIcon.iconset && iconutil -c icns $S/AppIcon.iconset -o $APP/Contents/Resources/AppIcon.icns
cat > $APP/Contents/Info.plist <<P
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleName</key><string>CleanKeyboard</string>
<key>CFBundleIdentifier</key><string>com.local.cleankeyboard</string>
<key>CFBundleIconFile</key><string>AppIcon</string>
<key>CFBundleExecutable</key><string>CleanKeyboard</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleVersion</key><string>1</string>
<key>LSMinimumSystemVersion</key><string>11.0</string>
<key>NSPrincipalClass</key><string>NSApplication</string>
</dict></plist>
P
# Set SIGN_ID to a codesign identity (see: security find-identity -v -p codesigning). Defaults to ad-hoc.
codesign --force --sign "${SIGN_ID:--}" $APP
echo "Built $APP"
if [ "$1" = "zip" ]; then ditto -c -k --keepParent $APP CleanKeyboard.zip && echo "Created CleanKeyboard.zip"; fi
