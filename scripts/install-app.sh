#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ "$(uname -s)" == Linux ]]; then
    exec ./scripts/linux/install-app.sh "$@"
fi
trap '' HUP

folder="${DESTINATION:-/Applications}"
staged="$folder/.Subbar-new.app"

rm -rf "$staged"
ditto build/subBar.app "$staged"
pkill -ax Subbar || true
for _ in {1..50}; do
    pgrep -ax Subbar > /dev/null || break
    sleep 0.1
done
rm -rf "$folder/Subbar.app" "$folder/subBar.app"
mv "$staged" "$folder/subBar.app"
open "$folder/subBar.app"
