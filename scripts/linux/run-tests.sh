#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../.."

export SUBBAR_TEST_KEYRING=1
export XDG_RUNTIME_DIR="$(mktemp -d)"
mkdir -p "$HOME/.cache" "$HOME/.local/share"
exec dbus-run-session -- bash -c '
    printf test | gnome-keyring-daemon --unlock --components=secrets > /dev/null
    exec ./scripts/swiftpm.sh test --scratch-path /build'
