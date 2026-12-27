# Changelog

What changed for people who use subBar. The newest version is first.

## Unreleased

### Added

- You can install subBar on a Mac with Homebrew: `brew install alialjaffer/tap/subbar`.

### Changed

- On a Mac, subBar needs macOS 26 or later. v0.4.3 is the last version for macOS 14 and 15.

## v0.4.3

### Fixed

- Linux: the update button and the AI limits keep their size when Settings is open.
- OpenCode Go shows its limits also with OpenCode 1. Before, subBar asked you to check your sign-in.
- Linux: Gemini shows its limits also when subBar was installed or started over SSH.

## v0.4.2

### Changed

- The update check is faster in a folder that you cloned over SSH.

## v0.4.1

### Fixed

- macOS 27: subBar builds and updates again with the Command Line Tools for macOS 27.
- `make test` works with the Command Line Tools 26.3, which miss a part of the test library.
- macOS 27: no empty frame stays around the panel after you close Settings or Themes.
- The 5-hour limit of Claude stays visible after it resets, as 100% left. Before, only the weekly limit was shown.
- Gemini shows the limits for Claude and GPT also when you have not used them.

## v0.4.0

### Changed

- The update button stays in one place in Settings, and nothing moves when there is a new version. Click **What's new** to read what changed.
- A link under the version number opens the changelog.
- When an update fails, the reason stays on the screen until you close it.

## v0.3.0

### Added

- Two Grok or Cursor accounts work side by side. Give each one its own **Account folder**.

### Changed

- subBar updates only to released versions. Settings shows what is new in plain words.
- Linux: Settings shows the version number.

### Fixed

- Linux: the theme, the currency, the first day of the week, and reminders are kept when subBar closes. Before, every restart lost them.
- Linux: moving the pointer onto an AI limit no longer fills the log with GTK warnings.

## v0.2.0

### Added

- A plan with separate limits for separate models shows two of them, as two rings around its icon and side by side in the hover card. Gemini shows its own limits next to those for Claude and GPT, and ChatGPT shows its extra limits. Choose which two under **Limits to show**.
- Click the bell next to an empty limit to get one notification when you can use it again.

### Fixed

- Linux: large app icons no longer cover the ring around them.

## v0.1.0

The first public version, for macOS and Linux.

- A calendar of every charge, what is left to pay this month, statistics, and a forecast for 12 months.
- The remaining limits of nine AI services, with low limit warnings and account detection.
- Eight themes, a theme editor, and desktop widgets on macOS.
- Import and export as CSV files.
