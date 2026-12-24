#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../.."
source ./scripts/linux/locations.sh

pkill -x subbar 2>/dev/null || true
for _ in {1..50}; do
    pgrep -x subbar >/dev/null 2>&1 || break
    sleep 0.1
done

rm -rf "$app_dir"

for name in subbar subbar-statusline; do
    link="$bin_dir/$name"
    if [[ -L "$link" ]]; then
        target="$(readlink "$link")"
        if [[ "$target" == "$app_dir/"* ]]; then
            rm -f "$link"
        fi
    fi
done

rm -f "$desktop_file"
rm -f "$autostart_file"

if [[ -d "$icons_dir" ]]; then
    find "$icons_dir" -type f -name 'com.subbar.app.*' -delete
    find "$icons_dir" -depth -type d -empty -delete
    rmdir "$(dirname "$icons_dir")" 2>/dev/null || true
fi
