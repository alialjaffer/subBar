#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

tag="${1:?usage: release-notes.sh <tag, such as v0.2.0>}"
repository="https://github.com/alialjaffer/subBar"
if git rev-parse -q --verify "refs/tags/$tag" > /dev/null; then
    end="$tag"
    start="$tag^"
else
    end=HEAD
    start=HEAD
fi
previous="$(git describe --tags --abbrev=0 --match 'v*' "$start" 2> /dev/null || true)"
notes="$(awk -v heading="## $tag" '$0 == heading { found = 1; next } /^## / { found = 0 } found' CHANGELOG.md)"

if [[ -z "${notes//[[:space:]]/}" ]]; then
    echo "CHANGELOG.md has no text for $tag, so the notes use the commit titles." >&2
    notes="### Changes"$'\n\n'"$(git log --no-merges --pretty='- %s' "${previous:+$previous..}$end")"
fi

printf '%s\n' "$notes" | sed '/./,$!d'
if [[ -n "$previous" ]]; then
    printf '\n**All commits:** %s/compare/%s...%s\n' "$repository" "$previous" "$tag"
fi
