#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

read -ra archs <<< "${ARCHS:-$(uname -m)}"
identity="${SIGN_IDENTITY:--}"
app=build/Subbar.app

rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Helpers" "$app/Contents/Resources"

folders=()
for arch in "${archs[@]}"; do
    target=(--configuration release --triple "$arch-apple-macosx14.0")
    ./scripts/swiftpm.sh build "${target[@]}" --product Subbar
    ./scripts/swiftpm.sh build "${target[@]}" --product subbar-statusline
    folders+=("$(./scripts/swiftpm.sh build "${target[@]}" --show-bin-path)")
done
lipo -create "${folders[@]/%//Subbar}" -output "$app/Contents/MacOS/Subbar"
lipo -create "${folders[@]/%//subbar-statusline}" -output "$app/Contents/Helpers/subbar-statusline"
strip -Sx "$app/Contents/MacOS/Subbar" "$app/Contents/Helpers/subbar-statusline"

cp Resources/Info.plist "$app/Contents/Info.plist"
cp Resources/AppIcon.icns "$app/Contents/Resources/AppIcon.icns"
cp -R Resources/Themes "$app/Contents/Resources/Themes"

options=(--force --options runtime --sign "$identity")
if [[ "$identity" != "-" ]]; then
    options+=(--timestamp)
fi
codesign "${options[@]}" --identifier com.subbar.app.statusline "$app/Contents/Helpers/subbar-statusline"
codesign "${options[@]}" "$app"
codesign --verify --strict --deep "$app"
echo "Built $app ($(lipo -archs "$app/Contents/MacOS/Subbar"))"
