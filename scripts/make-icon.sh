#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

folder="$(mktemp -d)"
trap 'rm -rf "$folder"' EXIT
./scripts/swiftpm.sh run MakeIcon Resources/AppIcon.svg "$folder/AppIcon.iconset"
iconutil --convert icns "$folder/AppIcon.iconset" --output Resources/AppIcon.icns
