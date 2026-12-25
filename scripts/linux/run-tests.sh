#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../.."

export SUBBAR_TEST_KEYRING=1
export GTK_A11Y=none
export XDG_RUNTIME_DIR="$(mktemp -d)"
mkdir -p "$HOME/.cache" "$HOME/.local/share"
xvfb-run -a dbus-run-session -- bash -c '
    printf test | gnome-keyring-daemon --unlock --components=secrets > /dev/null
    exec ./scripts/linux/test.sh'
