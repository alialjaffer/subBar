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
version="$(sed -n 's|.*<key>CFBundleShortVersionString</key><string>\(.*\)</string>.*|\1|p' "$root/Resources/Info.plist")"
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

mkdir -p "$new/Resources/linux"
install -m 755 "$stage/subbar" "$new/subbar"
install -m 755 "$stage/subbar-statusline" "$new/subbar-statusline"
cp -R "$root/Resources/Themes" "$root/Resources/Fonts" "$new/Resources/"
cp -R "$root/Resources/linux/icons" "$new/Resources/linux/"
printf '{\n  "SubbarSourceFolder": "%s",\n  "SubbarSourceCommit": "%s",\n  "SubbarVersion": "%s"\n}\n' \
    "$(escape_json "$root")" "$(escape_json "$commit")" "$(escape_json "$version")" > "$new/build-info.json"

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

app_icon="$icons_dir/scalable/apps/com.subbar.app.svg"
mkdir -p "$(dirname "$app_icon")"
cp "$root/Resources/linux/icons/hicolor/scalable/apps/com.subbar.app.svg" "$app_icon.tmp.$$"
mv -f "$app_icon.tmp.$$" "$app_icon"
touch "$icons_dir"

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
    printf '%s\n' "$line"
done < "$root/Resources/linux/com.subbar.app.desktop.in" > "$desktop_tmp"
mv -f "$desktop_tmp" "$desktop_file"

nohup "$app_dir/subbar" >/dev/null 2>&1 </dev/null &
