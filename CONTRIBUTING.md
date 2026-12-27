# Contributing

subBar builds from source in Swift 6 for macOS 26+ and Linux (GTK 4.14+ and libsecret). See [AGENTS.md](AGENTS.md) if you are automating setup or editing with a coding agent.

## Build and test

### macOS

Install Xcode Command Line Tools (`xcode-select --install`), then use `make` or `./scripts/swiftpm.sh`:

```sh
make test
make app
make run
make install
```

Use `./scripts/swiftpm.sh` instead of calling `swift` directly. Command Line Tools updates can leave behind a duplicate `SwiftBridging` modulemap and mismatched `.private.swiftinterface` files under `ManifestAPI`.

The wrapper hides both inside `.build/toolchain-fix` using a VFS overlay and `SWIFTPM_CUSTOM_LIBS_DIR`. It does not touch `/Library/Developer`.

Other macOS targets:

- `make icon` regenerates the app icon.
- `make uninstall` stops and removes `/Applications/subBar.app`.

Shared targets (macOS and Linux):

- `make check-csv FILE=path/to/file.csv` validates an import sheet with `CheckSheet`.
- `make clean` removes `.build` and `build`.

### Linux

Check dependencies first:

```sh
./scripts/linux/check-tools.sh
```

Required packages:

- Fedora: `sudo dnf install -y swift-lang pkgconf-pkg-config gtk4-devel libsecret-devel make` (plus `swift-lang-runtime` when running the installed binary).
- Ubuntu / Debian: `sudo apt install -y pkg-config libgtk-4-dev libsecret-1-dev make`, plus [Swift 6](https://www.swift.org/install/linux/).

Build and install with `make test`, `make app`, `make run`, `make install`, and `make uninstall`. Run headless GTK tests with Xvfb and a D-Bus session:

```sh
xvfb-run -a dbus-run-session env GTK_A11Y=none GDK_BACKEND=x11 swift test
```

Use `GTK_A11Y=test` instead when checking accessibility properties.

To run the Linux test suite across distros in Docker or Podman:

```sh
./scripts/test-linux.sh ubuntu:noble fedora:45
```

Without arguments, `scripts/test-linux.sh` runs `ubuntu:noble`.

## Module layout

| Module | Platform | Role |
| --- | --- | --- |
| `SubbarCore` | Shared | Billing dates, currencies, themes, AI limits, and storage. No UI. |
| `SubbarState` | Shared | Subscriptions, prices, usage, themes, updates, and icons. No UI. |
| `StatusLineHelper` | Shared | Command run by Claude Code to share its usage limits |
| `CheckSheet` | Shared | CLI tool that checks CSV import files |
| `SubbarDesign` | macOS | Colors and views shared by the app and widgets |
| `SubbarUI` | macOS | Menu bar panel and its views |
| `SubbarWidgetUI`, `SubbarWidget` | macOS | Desktop widgets and widget extension |
| `Subbar` | macOS | App executable |
| `MakeIcon` | macOS | Generates the app icon |
| `GtkKit`, `CGtk` | Linux | Swift wrapper and C module over GTK 4 |
| `SubbarTray`, `CGio` | Linux | StatusNotifierItem tray icon and D-Bus menu |
| `SubbarLinuxStyle` | Linux | Theme-to-GTK CSS conversion and icon names |
| `SubbarLinuxServices` | Linux | Install paths, build metadata, and autostart entry |
| `SubbarLinuxUI` | Linux | Shared widgets, window shell, notifications, and screens |
| `SubbarLinux` | Linux | `subbar` executable |
| `LinuxPreview` | Linux | Renders individual Linux screens with sample data |
| `CLibSecret`, `CFontconfig` | Linux | System library bindings for libsecret and fontconfig |
| `GtkGallery` | Linux | Standalone gallery executable for `GtkKit` |

## Code and pull requests

- Put logic in `SubbarCore` with tests in `SubbarCoreTests`, and state tests in `SubbarStateTests`. Keep views thin.
- Write **no code comments**.
- Keep macOS widgets sandbox-safe: they only read `~/Library/Application Support/Subbar`, where the app writes `widget.json`.
- Use one-line commit messages with no AI attribution.
- Never use `sudo` in build or install scripts, and do not edit `/Library/Developer`.
- Never log `auth.json` or keychain contents, and do not edit Claude Code's `settings.json` directly.

### Linux test gotchas

- Leave `@MainActor` off `XCTestCase` subclasses because it aborts XCTest on Fedora. Use a plain class and wrap test bodies in `MainActor.assumeIsolated`.
- Child processes on Linux inherit a blocked signal mask. Use `ProcessSignals` / `withDefaultSignalMask` when spawning helpers in tests.

## Changelog and releases

When users can notice a change, add a line to `CHANGELOG.md` under `## Unreleased`. Write what they can do now, not what the code does.

To release a version:

1. Rename `## Unreleased` in `CHANGELOG.md` to the new version, such as `## v0.3.0`.
2. Set `CFBundleShortVersionString` in `Resources/Info.plist` and `Resources/Widget-Info.plist` to the same number, and add 1 to `CFBundleVersion`.
3. Run `./scripts/release-notes.sh v0.3.0` to read the notes.
4. Commit, and run `make test` and `make app` on a Mac. Stop if one fails.
5. Run `git push origin main`. Wait until both Linux jobs of the `Test` workflow pass, because subBar offers a version as soon as its tag exists. You do not need to wait for the macOS job, because GitHub can take long to supply a Mac.
6. Push the tag: `git tag -a v0.3.0 -m "subBar v0.3.0" && git push origin v0.3.0`.
7. Set the new `url` and `sha256` in `Formula/subbar.rb` of [homebrew-tap](https://github.com/alialjaffer/homebrew-tap).

The `Release` workflow checks that the Linux jobs passed and that the macOS job did not fail, and then publishes the release. If the changelog has no text for the tag, the notes list the commit titles.

## Repo skills

- [add-ai-provider](.claude/skills/add-ai-provider/SKILL.md) walks through adding a new AI usage provider.
- [work-with-themes](.claude/skills/work-with-themes/SKILL.md) covers theme definitions and styling.
