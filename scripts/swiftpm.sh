#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

if [[ "$(uname)" != Darwin ]]; then
    exec swift "$@"
fi

command="$1"
shift

flags=()
developer_dir="$(xcode-select -p)"
headers="$developer_dir/usr/include/swift"

if [[ -f "$headers/module.modulemap" && -f "$headers/bridging.modulemap" ]]; then
    mkdir -p .build/toolchain-fix
    fix="$PWD/.build/toolchain-fix"
    : > "$fix/empty.modulemap"
    cat > "$fix/overlay.yaml" <<YAML
{"version": 0, "case-sensitive": false, "roots": [
  {"type": "directory", "name": "$headers", "contents": [
    {"type": "file", "name": "module.modulemap", "external-contents": "$fix/empty.modulemap"}]}]}
YAML
    flags+=(-Xswiftc -vfsoverlay -Xswiftc "$fix/overlay.yaml")
    flags+=(-Xswiftc -Xcc -Xswiftc -ivfsoverlay -Xswiftc -Xcc -Xswiftc "$fix/overlay.yaml")
fi

manifest_libs="$developer_dir/usr/lib/swift/pm"
if compgen -G "$manifest_libs/ManifestAPI/PackageDescription.swiftmodule/*.private.swiftinterface" > /dev/null; then
    mkdir -p .build/toolchain-fix
    rsync -a --delete --exclude '*.private.swiftinterface' "$manifest_libs/" .build/toolchain-fix/pm/
    export SWIFTPM_CUSTOM_LIBS_DIR="$PWD/.build/toolchain-fix/pm"
fi

frameworks="$developer_dir/Library/Developer/Frameworks"
if [[ "$command" == test && -d "$frameworks/Testing.framework" ]]; then
    flags+=(-Xswiftc -F -Xswiftc "$frameworks")
    flags+=(-Xlinker -F -Xlinker "$frameworks" -Xlinker -rpath -Xlinker "$frameworks")
    flags+=(-Xlinker -rpath -Xlinker "$developer_dir/Library/Developer/usr/lib")
fi

exec swift "$command" ${flags[@]+"${flags[@]}"} "$@"
