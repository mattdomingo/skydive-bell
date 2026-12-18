#!/bin/zsh
# Build a local copy. Only replace this project's generated app in build/.
set -eu
cd "${0:A:h:h}"
name="Skydive Bell.app"
output="$PWD/build/$name"
plutil -lint native/Info.plist
if [[ -L build || -L "$output" ]]; then
    echo "Refusing to replace a symlink in the build path." >&2
    exit 1
fi
if [[ -e "$output" ]]; then
    existing=$(plutil -extract CFBundleIdentifier raw "$output/Contents/Info.plist" 2>/dev/null || true)
    expected=$(plutil -extract CFBundleIdentifier raw native/Info.plist)
    if [[ "$existing" != "$expected" ]]; then
        echo "Unexpected app at $output. Move it aside before building." >&2
        exit 1
    fi
fi

# Build and sign outside synced folders. Finder metadata on a reused .app
# can make codesign fail, and reusing Resources can sign obsolete files.
scratch=$(mktemp -d "${TMPDIR:-/tmp}/skydive-bell.XXXXXXXX")
stage=""
cleanup() {
    rm -rf "$scratch"
    if [[ -n "$stage" && ! -e "$stage/previous.app" ]]; then
        rm -rf "$stage"
    fi
}
trap cleanup EXIT
app="$scratch/$name"
resources="$app/Contents/Resources"
mkdir -p "$scratch/web" "$scratch/build/AppIcon.iconset" "$app/Contents/MacOS" "$resources"
cp -X web/index.html "$scratch/web/"
sourceFile="$PWD/native/Assets.swift"
(
    cd "$scratch"
    xcrun swift "$sourceFile"
    iconutil -c icns build/AppIcon.iconset -o build/AppIcon.icns
)
cp -X native/Info.plist "$app/Contents/"
cp -X native/LocalVoice.swift "$scratch"/build/{chime.wav,Bell.png,AppIcon.icns} "$resources/"
xcrun swiftc -parse-as-library -target arm64-apple-macos15.0 -O \
    native/SkydiveBell.swift -o "$app/Contents/MacOS/SkydiveBell"
codesign --force --sign - --timestamp=none "$app"
codesign --verify --strict "$app"

# Verify the copy before moving the old app. Keep both moves on one volume.
mkdir -p build
stage=$(mktemp -d "$PWD/build/.stage.XXXXXXXX")
ditto --norsrc --noextattr "$app" "$stage/$name"
codesign --verify "$stage/$name"
if [[ -e "$output" ]]; then
    mv "$output" "$stage/previous.app"
fi
if ! mv "$stage/$name" "$output"; then
    if [[ -e "$stage/previous.app" ]]; then
        mv "$stage/previous.app" "$output"
    fi
    exit 1
fi
rm -rf "$stage/previous.app"
echo "Built $output"
