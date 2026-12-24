#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../.."

./scripts/linux/check-tools.sh

scratch="${SCRATCH:-.build}"
static_flags=()
resource="$(swift -print-target-info 2>/dev/null | sed -n 's/.*"runtimeResourcePath": "\(.*\)".*/\1/p' | tail -n 1)"
if [[ -n "$resource" && -f "$(dirname "$resource")/swift_static/linux/static-stdlib-args.lnk" ]]; then
    static_flags=(--static-swift-stdlib)
fi
flags=(--scratch-path "$scratch" --configuration release "${static_flags[@]}")
./scripts/swiftpm.sh build "${flags[@]}" --product subbar
./scripts/swiftpm.sh build "${flags[@]}" --product subbar-statusline
bin="$(./scripts/swiftpm.sh build --scratch-path "$scratch" --configuration release --show-bin-path)"

stage="build/linux"
rm -rf "$stage"
mkdir -p "$stage"
cp "$bin/subbar" "$stage/subbar"
cp "$bin/subbar-statusline" "$stage/subbar-statusline"
chmod 755 "$stage/subbar" "$stage/subbar-statusline"
echo "Built $stage"
