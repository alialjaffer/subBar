#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

version="$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' build/Subbar.app/Contents/Info.plist)"
image="build/Subbar-$version.dmg"
folder="$(mktemp -d)"
trap 'rm -rf "$folder"' EXIT

ditto build/Subbar.app "$folder/Subbar.app"
ln -s /Applications "$folder/Applications"
rm -f "$image"
hdiutil create -quiet -volname Subbar -srcfolder "$folder" -format UDZO "$image" >&2
echo "$image"
