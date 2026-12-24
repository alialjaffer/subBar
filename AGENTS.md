# Instructions for agents

subBar is a macOS menu bar and Linux GTK 4 app written in Swift. People install it by building it from this repository. There is no signed download and no Apple Developer account.

## Install it for a user

1. Check that the Mac runs macOS 14 or later: `sw_vers -productVersion`.
2. Check for the build tools: `xcode-select -p`. If that fails, ask the user to run `xcode-select --install` and to finish the installer.
3. Read `Makefile` and the files in `scripts` before you run them, and tell the user what they do.
4. Run `make test`. Stop if a test fails, and show the user the output.
5. Run `make install`. It builds the app, replaces `/Applications/subBar.app`, and opens it. Tell the user to keep this folder, because subBar pulls and builds updates in it.
6. Check that it runs: `pgrep -x Subbar`. If the user cannot see the icon, ask whether they use a menu bar manager such as Bartender, because those hide new icons.

A local build has no quarantine flag, so macOS does not block it. If macOS does block the app, the copy did not come from this build. Do not clear the flag. Build the app again from source.

## Install it for a user (Linux)

1. Run `./scripts/linux/check-tools.sh`. It checks for Swift 6, `pkg-config`, GTK 4.14+ (`libgtk-4-dev` / `gtk4-devel`), `libsecret` (`libsecret-1-dev` / `libsecret-devel`), and `make`, and prints the exact install command if anything is missing. On Fedora, the installed binary also needs `swift-lang-runtime`.
2. Read `Makefile` and the files in `scripts/linux` before you run them, and tell the user what they do.
3. Run `make test`. Stop if a test fails, and show the user the output.
4. Run `make install`. It builds release binaries, installs into `~/.local/lib/subbar`, symlinks `subbar` and `subbar-statusline` into `~/.local/bin`, writes the `.desktop` file and app icon, and starts `subbar`.
5. Check that it runs: `pgrep -x subbar`.

To remove it on Linux, run `make uninstall`. Ask before deleting `$XDG_DATA_HOME/Subbar` (`~/.local/share/Subbar`).

## Do not do these things

- Do not use `sudo`. Nothing here needs it.
- Do not run `xattr -d com.apple.quarantine`, `spctl`, or `csrutil`, and do not change Gatekeeper settings.
- Do not install a copy of subBar that somebody else built.
- Do not change files in `/Library/Developer`. `scripts/swiftpm.sh` already works around the known faults there.
- Do not print, copy, or log the contents of `auth.json` files, keychain items, or the output of `opencode auth export`.
- Do not edit the `settings.json` file of Claude Code. The **Connect** button in subBar does that, and saves a copy first.
- Do not delete `~/Library/Application Support/Subbar` unless the user asks. It holds their subscriptions.

## Fill a CSV from email

If the user asks you to find their subscriptions in their email, use the skill in `.claude/skills/import-from-email`.

## Remove it

Run `make uninstall`. If the user connected Claude Code, tell them to remove the `statusLine` entry from `~/.claude/settings.json`. Ask before you delete their data in `~/Library/Application Support/Subbar`. API keys are in the keychain under `com.subbar.app.api-keys`.

## Change the code

| Module | Content |
| --- | --- |
| `SubbarCore` | Billing dates, currencies, themes, AI limits, and storage. No UI. |
| `SubbarState` | Subscriptions, prices, usage, themes, updates, and icons. No UI. |
| `SubbarDesign` | Colors and views that the app and the widgets share |
| `SubbarUI` | The panel and its views |
| `SubbarWidgetUI`, `SubbarWidget` | The widgets, and the extension that contains them |
| `StatusLineHelper` | The command that Claude Code runs to share its limits |
| `MakeIcon` | Draws the app icon |
| `GtkKit`, `CGtk` | Swift layer over GTK 4 (Linux) |
| `SubbarTray`, `CGio` | StatusNotifierItem tray icon and D-Bus menu (Linux) |
| `SubbarLinuxStyle` | Themes as GTK CSS and icon names (Linux) |
| `SubbarLinuxServices` | Install folder, build metadata, and autostart entry (Linux) |
| `SubbarLinuxUI` | Shared components, window shell, notifications, and screens (Linux) |
| `SubbarLinux` | The `subbar` executable (Linux) |
| `LinuxPreview` | Renders individual Linux screens with sample data |

- On macOS, build with `scripts/swiftpm.sh`, not with `swift` directly.
- `SubbarCore` and `StatusLineHelper` also build on Linux. After you change them, run `scripts/test-linux.sh ubuntu:noble fedora:45`, which needs Docker.
- On Linux, do not mark `XCTestCase` classes with `@MainActor` (it aborts XCTest on Fedora); use a plain class and wrap test bodies in `MainActor.assumeIsolated`.
- Linux inherits a blocked signal mask into child processes; use `ProcessSignals` / `withDefaultSignalMask` when spawning helpers in tests.
- Run headless Linux GTK tests with `xvfb-run -a dbus-run-session env GTK_A11Y=none swift test` (use `GTK_A11Y=test` for accessibility property tests).
- Do not add code comments.
- Put logic in `SubbarCore` with a test. Keep views free of it. Tests for state in `SubbarState` go in `SubbarStateTests`.
- Widgets run in a sandbox and can only read `~/Library/Application Support/Subbar`. The app writes `widget.json` there.
- Use the skills in `.claude/skills` to add an AI provider or to work with themes.
- Commit with a one-line message and no AI attribution.
