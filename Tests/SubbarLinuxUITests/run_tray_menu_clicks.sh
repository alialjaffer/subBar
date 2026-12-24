set -euo pipefail
cd "$(dirname "$0")/../.."
scratch="${SCRATCH:-.build}"
swift build --scratch-path "$scratch" --product subbar
bin="$(swift build --scratch-path "$scratch" --show-bin-path)"
mkdir -p "$bin/Resources"
cp -R Resources/Themes Resources/Fonts Resources/linux "$bin/Resources/"
log="$(mktemp)"
export DISPLAY="${DISPLAY:-:9}" GDK_BACKEND=x11 GSK_RENDERER=cairo
dbus-run-session -- bash -c '
    python3 Tests/SubbarTrayTests/FakeWatcher.py "$1" > /dev/null 2>&1 &
    watcher=$!
    sleep 2
    "$2/subbar" > /dev/null 2>&1 &
    sleep 5
    status=0
    python3 Tests/SubbarLinuxUITests/tray_menu_clicks.py "$1" || status=$?
    pkill -x subbar 2>/dev/null || true
    kill "$watcher" 2>/dev/null || true
    exit $status
' _ "$log" "$bin"
