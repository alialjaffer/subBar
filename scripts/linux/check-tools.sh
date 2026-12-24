#!/bin/bash
set -euo pipefail

missing=()
apt_packages=()
dnf_packages=()

add_missing() {
    missing+=("$1")
    apt_packages+=("$2")
    dnf_packages+=("$3")
}

if ! command -v swift >/dev/null 2>&1; then
    add_missing "swift" "swiftlang" "swift-lang"
fi

if ! command -v pkg-config >/dev/null 2>&1; then
    add_missing "pkg-config" "pkg-config" "pkgconf-pkg-config"
fi

if command -v pkg-config >/dev/null 2>&1; then
    if ! pkg-config --atleast-version=4.14 gtk4; then
        add_missing "GTK 4.14 or later development files" "libgtk-4-dev" "gtk4-devel"
    fi
    if ! pkg-config --exists libsecret-1; then
        add_missing "libsecret development files" "libsecret-1-dev" "libsecret-devel"
    fi
else
    add_missing "GTK 4.14 or later development files" "libgtk-4-dev" "gtk4-devel"
    add_missing "libsecret development files" "libsecret-1-dev" "libsecret-devel"
fi

if ! command -v make >/dev/null 2>&1; then
    add_missing "make" "make" "make"
fi

if [[ ${#missing[@]} -eq 0 ]]; then
    exit 0
fi

manager="apt"
if [[ -r /etc/os-release ]]; then
    . /etc/os-release
    case " ${ID:-} ${ID_LIKE:-} " in
        *fedora*|*rhel*|*centos*) manager="dnf" ;;
    esac
fi

packages=("${apt_packages[@]}")
if [[ "$manager" == "dnf" ]]; then
    packages=("${dnf_packages[@]}")
fi

printf 'Missing: %s\n' "${missing[*]}" >&2
printf 'Run: sudo %s install -y %s\n' "$manager" "${packages[*]}"
exit 1
