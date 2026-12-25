set -e
root="$(cd "$(dirname "$0")/../.." && pwd)"
out="$1"
mkdir -p "$out"
SUBBAR_STYLE_DUMP="$out" swift test --scratch-path "${SCRATCH:-$root/.build}" --filter testStylesheetHasCompleteClassesAndFonts 2>&1 | grep -E "Executed .* tests|error:" | tail -1
mkdir -p ~/.local/share/fonts && cp "$root"/Resources/Fonts/*.ttf ~/.local/share/fonts/
fc-cache -f >/dev/null 2>&1 || true
Xvfb :9 -screen 0 1280x1000x24 >/tmp/xvfb.log 2>&1 & XPID=$!
export DISPLAY=:9 GDK_BACKEND=x11 GSK_RENDERER=cairo
openbox >/tmp/openbox.log 2>&1 & sleep 1
for mode in light dark picture; do
  case $mode in picture) css=sample-picture.css; backdrop=backdrop-picture;; *) css=sample-$mode.css; backdrop=backdrop-wash;; esac
  timeout 8 dbus-run-session -- python3 "$root/Tests/SubbarLinuxStyleTests/render_sample.py" "$out/$css" "$backdrop" >/tmp/s-$mode.log 2>&1 &
  SPID=$!; sleep 3; import -window root "$out/style-$mode.png"; kill $SPID 2>/dev/null || true; wait $SPID 2>/dev/null || true
done
kill $XPID 2>/dev/null || true
python3 -c "import gi; gi.require_version('Gtk','4.0'); from gi.repository import Gtk; print('GTK', Gtk.get_major_version(), Gtk.get_minor_version(), Gtk.get_micro_version())"
grep -h "CRITICAL\|WARNING" /tmp/s-*.log | grep -v "reported min" || echo "no GTK warnings in render"
ls -l "$out"
