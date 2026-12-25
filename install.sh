#!/usr/bin/env bash
set -euo pipefail

repo="https://github.com/alialjaffer/subBar"
dir="${SUBBAR_DIR:-$HOME/subBar}"

fail() {
    printf 'subBar: %s\n' "$1" >&2
    exit 1
}

use_latest_release() {
    local tag
    git -C "$dir" fetch --quiet --tags --force < /dev/null || return 1
    tag="$(git -C "$dir" describe --tags --abbrev=0 --match 'v[0-9]*' '@{upstream}' 2> /dev/null)" || return 1
    git -C "$dir" "$@" "$tag" < /dev/null || return 1
    printf 'Using subBar %s.\n' "$tag"
}

main() {
    export GIT_TERMINAL_PROMPT=0

    local os
    os="$(uname -s)"
    if [[ "$os" == "Darwin" ]]; then
        local version major
        version="$(sw_vers -productVersion)"
        major="${version%%.*}"
        if [[ ! "$major" =~ ^[0-9]+$ ]] || (( major < 14 )); then
            fail "subBar requires macOS 14 or later (found ${version:-unknown})."
        fi

        if ! xcode-select -p > /dev/null 2>&1; then
            fail "Xcode Command Line Tools are required. Run 'xcode-select --install', wait for it to finish, then run this script again."
        fi

        local cmd
        for cmd in git make; do
            if ! command -v "$cmd" > /dev/null 2>&1; then
                fail "$cmd was not found. Run 'xcode-select --install', wait for it to finish, then run this script again."
            fi
        done
    elif [[ "$os" == "Linux" ]]; then
        if ! command -v git > /dev/null 2>&1; then
            fail "git was not found. Install git and run this script again."
        fi
    else
        fail "subBar supports macOS and Linux."
    fi

    if [[ -e "$dir" || -L "$dir" ]]; then
        if [[ ! -d "$dir" || ! -e "$dir/.git" ]]; then
            fail "$dir already exists and is not a git repository. Move it or set SUBBAR_DIR to another folder."
        fi
        local status remote remote_lc
        status="$(git -C "$dir" status --porcelain < /dev/null)" || fail "Could not check git status in $dir."
        if [[ -n "$status" ]]; then
            fail "$dir has uncommitted changes. Commit or stash them, or set SUBBAR_DIR to another folder."
        fi
        remote="$(git -C "$dir" remote get-url origin 2> /dev/null || true)"
        remote_lc="$(printf '%s' "$remote" | tr '[:upper:]' '[:lower:]')"
        if [[ -n "$remote" && "$remote_lc" != *"alialjaffer/subbar"* ]]; then
            fail "$dir points to a different repository ($remote). Move it or set SUBBAR_DIR to another folder."
        fi
        printf 'Updating %s...\n' "$dir"
        use_latest_release merge --quiet --ff-only || fail "Could not fast-forward $dir. Update it manually and run make install there."
    else
        printf 'Cloning subBar into %s...\n' "$dir"
        git clone "$repo" "$dir" < /dev/null
        use_latest_release reset --quiet --hard || fail "Could not find a released version in $dir."
    fi

    printf 'Building and installing subBar...\n'
    cd "$dir"
    if [[ "$os" == "Linux" ]]; then
        ./scripts/linux/check-tools.sh || fail "Install the missing packages above and run this script again."
    fi
    make install < /dev/null

    if [[ "$os" == "Darwin" ]]; then
        printf 'subBar is installed in /Applications and running. Keep %s so subBar can update itself.\n' "$dir"
    else
        printf 'subBar is installed in ~/.local/lib/subbar (linked in ~/.local/bin) and running. Keep %s so subBar can update itself.\n' "$dir"
    fi
}

main "$@"
