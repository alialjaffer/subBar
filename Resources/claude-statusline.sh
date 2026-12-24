#!/bin/bash
set -euo pipefail
folder="$HOME/Library/Application Support/Subbar"
limits="$(jq -c '.rate_limits // empty | {five_hour, seven_day}')"
[[ -n "$limits" ]] || exit 0

mkdir -p "$folder"
draft="$(mktemp "$folder/.claude-usage.XXXXXX")"
printf '%s' "$limits" > "$draft"
mv "$draft" "$folder/claude-usage.json"

jq -r '[(.five_hour | select(.) | "5h \([100 - .used_percentage, 0] | max | round)% left"),
        (.seven_day | select(.) | "week \([100 - .used_percentage, 0] | max | round)% left")] | join("  ")' <<< "$limits"
