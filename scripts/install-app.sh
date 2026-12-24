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
ditto build/Subbar.app "$staged"
pkill -ax Subbar || true
for _ in {1..50}; do
    pgrep -ax Subbar > /dev/null || break
    sleep 0.1
done
rm -rf "$folder/Subbar.app"
mv "$staged" "$folder/Subbar.app"
open "$folder/Subbar.app"
