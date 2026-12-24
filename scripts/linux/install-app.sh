#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../.."
source ./scripts/linux/locations.sh
trap '' HUP

stage="build/linux"
if [[ ! -x "$stage/subbar" || ! -x "$stage/subbar-statusline" ]]; then
    echo "Run make app first." >&2
    exit 1
fi

root="$PWD"
commit="$(git -C "$root" rev-parse HEAD 2>/dev/null || true)"
escape_json() {
    local value="$1"
    value="${value//\\/\\\\}"
    value="${value//\"/\\\"}"
    value="${value//$'\n'/\\n}"
    value="${value//$'\t'/\\t}"
    value="${value//$'\r'/\\r}"
    printf '%s' "$value"
}

new="$HOME/.local/lib/.subbar-new"
old="$HOME/.local/lib/.subbar-old"
rm -rf "$new"
trap 'rm -rf "$new"' EXIT

mkdir -p "$new/Resources"
install -m 755 "$stage/subbar" "$new/subbar"
install -m 755 "$stage/subbar-statusline" "$new/subbar-statusline"
cp -R "$root/Resources/Themes" "$root/Resources/Fonts" "$new/Resources/"
printf '{\n  "SubbarSourceFolder": "%s",\n  "SubbarSourceCommit": "%s"\n}\n' \
    "$(escape_json "$root")" "$(escape_json "$commit")" > "$new/build-info.json"

pkill -x subbar 2>/dev/null || true
for _ in {1..50}; do
    pgrep -x subbar >/dev/null 2>&1 || break
    sleep 0.1
done

mkdir -p "$HOME/.local/lib"
if [[ -e "$app_dir" ]]; then
    rm -rf "$old"
    mv "$app_dir" "$old"
fi
if ! mv "$new" "$app_dir"; then
    if [[ -e "$old" ]]; then
        mv "$old" "$app_dir"
    fi
    exit 1
fi
rm -rf "$old"

mkdir -p "$bin_dir"
for name in subbar subbar-statusline; do
    link="$bin_dir/$name"
    temporary="$bin_dir/.$name.$$"
    rm -f "$temporary"
    ln -s "$app_dir/$name" "$temporary"
    mv -f "$temporary" "$link"
done

if [[ -d "$root/Resources/linux/icons/hicolor" ]]; then
    while IFS= read -r -d '' file; do
        relative="${file#"$root/Resources/linux/icons/hicolor/"}"
        target="$icons_dir/$relative"
        mkdir -p "$(dirname "$target")"
        temporary="$target.tmp.$$"
        cp "$file" "$temporary"
        mv -f "$temporary" "$target"
    done < <(find "$root/Resources/linux/icons/hicolor" -type f -print0)
fi

installed_icon=""
if [[ -f "$icons_dir/scalable/apps/com.subbar.app.svg" ]]; then
    installed_icon="$icons_dir/scalable/apps/com.subbar.app.svg"
elif [[ -d "$icons_dir" ]]; then
    installed_icon="$(find "$icons_dir" -type f -path '*/apps/com.subbar.app.png' | sort -V | tail -n 1)"
fi
if [[ -z "$installed_icon" ]]; then
    installed_icon="com.subbar.app"
fi

desktop_quote() {
    local value="$1"
    value="${value//\\/\\\\}"
    value="${value//\"/\\\"}"
    value="${value//\`/\\\`}"
    value="${value//\$/\\\$}"
    value="${value//%/%%}"
    value="\"$value\""
    printf '%s' "$value"
}

exec_value="$(desktop_quote "$app_dir/subbar")"
mkdir -p "$applications_dir"
desktop_tmp="$applications_dir/.com.subbar.app.desktop.$$"
while IFS= read -r line || [[ -n "$line" ]]; do
    line="${line//@EXEC@/$exec_value}"
    line="${line//@ICON@/$installed_icon}"
    printf '%s\n' "$line"
done < "$root/Resources/linux/com.subbar.app.desktop.in" > "$desktop_tmp"
mv -f "$desktop_tmp" "$desktop_file"

nohup "$app_dir/subbar" >/dev/null 2>&1 </dev/null &
