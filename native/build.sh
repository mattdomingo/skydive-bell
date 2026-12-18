#!/bin/zsh
# Run with zsh native/build.sh from a local checkout.
set -eu
cd "${0:A:h:h}"
app="build/Skydive Bell.app"
resources="$app/Contents/Resources"
mkdir -p build/AppIcon.iconset "$app/Contents/MacOS" "$resources"
plutil -lint native/Info.plist
xcrun swift native/Assets.swift
iconutil -c icns build/AppIcon.iconset -o build/AppIcon.icns
cp -X native/Info.plist "$app/Contents/"
cp -X native/LocalVoice.swift build/{chime.wav,Bell.png,AppIcon.icns} "$resources/"
xcrun swiftc -parse-as-library -target arm64-apple-macos15.0 -O \
    native/SkydiveBell.swift -o "$app/Contents/MacOS/SkydiveBell"
# Finder metadata on a generated bundle can interfere with local signing.
/usr/bin/xattr -d com.apple.FinderInfo "$app" 2>/dev/null || true
codesign --force --sign - --timestamp=none "$app"
codesign --verify --verbose=2 "$app"
echo "Built $app"
