#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

# Stops an update on an older Mac before it replaces the app that works there.
if (( $(sw_vers -productVersion | cut -d. -f1) < 26 )); then
    echo "subBar requires macOS 26 or later." >&2
    exit 1
fi

read -ra archs <<< "${ARCHS:-$(uname -m)}"
identity="${SIGN_IDENTITY:--}"
app=build/subBar.app

rm -rf "$app"
widget="$app/Contents/PlugIns/SubbarWidget.appex"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Helpers" "$app/Contents/Resources" "$widget/Contents/MacOS"

folders=()
for arch in "${archs[@]}"; do
    target=(--configuration release --triple "$arch-apple-macosx26.0")
    for product in Subbar SubbarWidget subbar-statusline; do
        ./scripts/swiftpm.sh build "${target[@]}" --product "$product"
    done
    folders+=("$(./scripts/swiftpm.sh build "${target[@]}" --show-bin-path)")
done
lipo -create "${folders[@]/%//Subbar}" -output "$app/Contents/MacOS/Subbar"
lipo -create "${folders[@]/%//subbar-statusline}" -output "$app/Contents/Helpers/subbar-statusline"
lipo -create "${folders[@]/%//SubbarWidget}" -output "$widget/Contents/MacOS/SubbarWidget"
strip -Sx "$app/Contents/MacOS/Subbar" "$app/Contents/Helpers/subbar-statusline" "$widget/Contents/MacOS/SubbarWidget"

cp Resources/Info.plist "$app/Contents/Info.plist"
cp Resources/Widget-Info.plist "$widget/Contents/Info.plist"
for key in CFBundleShortVersionString CFBundleVersion; do
    value="$(/usr/libexec/PlistBuddy -c "Print $key" Resources/Info.plist)"
    /usr/libexec/PlistBuddy -c "Set $key $value" "$widget/Contents/Info.plist"
done
plutil -insert SubbarSourceFolder -string "$PWD" "$app/Contents/Info.plist"
plutil -insert SubbarSourceCommit -string "$(git rev-parse HEAD 2> /dev/null || true)" "$app/Contents/Info.plist"
cp Resources/AppIcon.icns "$app/Contents/Resources/AppIcon.icns"
cp -R Resources/Themes Resources/Fonts "$app/Contents/Resources/"
mkdir -p "$widget/Contents/Resources"
cp -R Resources/Fonts "$widget/Contents/Resources/"

options=(--force --options runtime --sign "$identity")
if [[ "$identity" != "-" ]]; then
    options+=(--timestamp)
fi
codesign "${options[@]}" --identifier com.subbar.app.statusline "$app/Contents/Helpers/subbar-statusline"
codesign "${options[@]}" --entitlements Resources/Widget.entitlements "$widget"
codesign "${options[@]}" "$app"
codesign --verify --strict --deep "$app"
echo "Built $app ($(lipo -archs "$app/Contents/MacOS/Subbar"))"
