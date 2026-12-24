#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../.."

binary="build/linux/subbar"
if [[ ! -x "$binary" ]]; then
    echo "Run make app first." >&2
    exit 1
fi

exec "$binary" "$@"
