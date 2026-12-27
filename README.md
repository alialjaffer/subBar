<h1 align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/logo/dark.svg">
    <img src="docs/logo/light.svg" alt="subBar" width="660">
  </picture>
</h1>

subBar is a macOS menu bar app that puts your subscriptions on a calendar and shows what is left of your AI plans. It needs macOS 14 or later.

![A December calendar with subscriptions, and the card of a day with three charges](docs/screenshots/calendar.webp)

*The pictures use made-up data. There are [more in the gallery](docs/screenshots/README.md).*

## Features

- A calendar of every charge, with what is left to pay this month
- The remaining limits of nine AI services, with a clock that shows the next reset
- Statistics, and a forecast for the next 12 months
- Eight themes and an editor to make your own
- Desktop widgets
- Import and export as CSV files
- A Linux version for the system tray, which needs GTK 4.14 or later and has no widgets

## Install

On macOS, with [Homebrew](https://brew.sh):

```sh
brew install alialjaffer/tap/subbar
ln -sfn "$(brew --prefix)/opt/subbar/subBar.app" /Applications/subBar.app
open /Applications/subBar.app
```

Homebrew builds subBar from source, so it takes a minute or two. To update, run `brew upgrade subbar`, then quit and reopen subBar.

Or use the install script, which also works on Linux:

```sh
curl -fsSL https://raw.githubusercontent.com/alialjaffer/subBar/main/install.sh | bash
```

Or ask a coding agent, which follows [AGENTS.md](AGENTS.md):

```text
Install subBar from https://github.com/alialjaffer/subBar following AGENTS.md.
```

<details>
<summary>Inspect first, manual build, updates, and uninstall</summary>

`install.sh` checks what you need, clones `~/subBar` (or `SUBBAR_DIR`), and runs `make install` (or pulls updates from a clean checkout). To read it first:

```sh
curl -fsSL https://raw.githubusercontent.com/alialjaffer/subBar/main/install.sh -o install.sh && less install.sh
bash install.sh
```

There is no signed download, so subBar builds from source.

- macOS 14+: run `xcode-select --install`, clone the repo, and run `make install` (installs to `/Applications/subBar.app`).
- Fedora: `sudo dnf install -y swift-lang pkgconf-pkg-config gtk4-devel libsecret-devel make` (runtime needs `swift-lang-runtime`).
- Ubuntu / Debian: `sudo apt install -y pkg-config libgtk-4-dev libsecret-1-dev make`, plus [Swift 6](https://www.swift.org/install/linux/).
- Linux build: `./scripts/linux/check-tools.sh && make test && make install` (installs to `~/.local/lib/subbar`, linked in `~/.local/bin`).

**Keep the cloned folder** so subBar can update itself. Once a day it checks for a new [release](https://github.com/alialjaffer/subBar/releases). Click **Update to** in **Settings** to get it and rebuild, or **What's new** to read the changes first. Local changes stay untouched, and a failed build keeps your current version.

Run `make uninstall` to remove the app.

If you used Homebrew, run `brew uninstall subbar && rm /Applications/subBar.app` instead.

</details>

### Tested on

| System | Machine | How |
| --- | --- | --- |
| macOS 27.3 | MacBook Pro, M2 Pro | Daily use |
| macOS 15.6 | The same MacBook Pro | Daily use, up to v0.4.0 |
| Fedora 45, GNOME 51 | Desktop PC, Ryzen 7 7800X3D | Daily use |
| macOS 26.2 | Mac with M4 | Build, tests, and the window |
| macOS 26 | GitHub runner, Apple silicon | Automated tests for each change |
| Ubuntu 24.04 and Fedora 45 | Containers | Automated tests for each change |

Nobody has tried subBar on an Ubuntu desktop or on KDE yet. If you do, [tell us how it went](https://github.com/alialjaffer/subBar/issues).

## Calendar and totals

Add a subscription with **+** and subBar pulls its icon from the App Store. Past charges tick themselves while the header counts down what is left this month, converted to the currency of your system time zone.

Click icons to mark them paid, right-click to edit, or drag them to move a billing date. A day with several subscriptions opens a card with each charge and the day's total.

The list view forecasts 12 months, and statistics show totals by plan and category.

*Paid totals use each plan's current price back to its start date.*

![The statistics page next to the list of all plans](docs/screenshots/statistics.webp)

## AI limits

![AI limits under the full calendar and under the minimal calendar, and the limits of one plan](docs/screenshots/ai-limits.webp)

Click **+**, choose **AI usage**, and click **Detect AI tools** to add every account you are signed in to, or pick a service. Turn on **Recurring payment** to show it on the calendar too.

| Service | What you see | What it needs |
| --- | --- | --- |
| ChatGPT | Plan limits, extra limits and credits | Codex CLI, signed in |
| Claude | 5-hour and weekly limits | Claude Code, connected from the subscription |
| Cursor | Plan limit | Grok Build CLI, signed in |
| DeepSeek API | Balance | API key |
| Gemini | 5-hour and weekly limits for Gemini, and for Claude and GPT. Credits | Antigravity CLI, signed in |
| Grok | Plan limit | Grok Build CLI, signed in |
| Muse | 5-hour and weekly limits | Muse CLI 1.4.13 or later, signed in |
| OpenCode Go | 5-hour, weekly, and monthly limits | OpenCode, signed in |
| OpenRouter | Balance and key limit | Management or admin API key |

*Claude, Gemini, and OpenCode Go were checked against real accounts. The other six follow published formats. Open an issue if any number looks wrong.*

- Each plan shows its lowest limit inside a clock that empties until the reset (the 5-hour limit by default). The tallest notch marks the time left. Hover for every limit, or switch to bars under **Customize**.
- Some services have separate limits for separate models. subBar shows two of them as two rings, and the hover card shows them side by side. Choose which two under **Limits to show**.
- Empty plans count down the wait. ChatGPT shows remaining credits instead.
- Click the bell next to an empty limit to get one notification when you can use it again. On Linux, subBar must be running at that time.
- Set a warning on a plan for a notification when it drops below that level, and set a custom CLI path if yours lives elsewhere.

<details>
<summary>Two accounts for the same service</summary>

Add one subscription per account and give each a label to tell them apart.

| Service | How to separate accounts |
| --- | --- |
| ChatGPT | `mkdir ~/.codex-work && CODEX_HOME=~/.codex-work codex login`, then set **Account folder** to `~/.codex-work`. |
| Claude | Use a second `CLAUDE_CONFIG_DIR` folder as **Tool folder**. |
| DeepSeek API, OpenRouter | Enter each account's API key. |
| OpenCode Go | Sign in to both accounts in OpenCode and pick one under **Account**. |
| Grok, Cursor | `mkdir ~/.grok-work && GROK_HOME=~/.grok-work grok login`, then set **Account folder** to `~/.grok-work`. |
| Gemini, Muse | Single signed-in account only for now. |

Connecting Claude adds `statusLine` to Claude Code's `settings.json` after saving `settings.json.before-subbar`. If you already have one, subBar leaves the file alone.

</details>

## Themes

![The calendar in six themes](docs/screenshots/themes.webp)

subBar comes with its own theme and a pastel one (both day and night), plus Paper (a notebook look). Five more are based on [Catppuccin](https://github.com/catppuccin/palette), [Dracula](https://github.com/dracula/dracula-theme), [Gruvbox](https://github.com/morhetz/gruvbox), [Nord](https://github.com/nordtheme/nord), and [Solarized](https://github.com/altercation/solarized).

Hover themes to try them live, or open **Customize** for colors, fonts, shapes, backgrounds, and icon tinting.

Themes are JSON files with their background image inside. Click **Share…** to save one, or drop a file to import it.

![The theme editor with a color picker open beside the panel](docs/screenshots/customize.webp)

## Desktop widgets

![Small, medium and large widgets for charges and AI limits](docs/screenshots/widgets.webp)

Right-click your desktop and choose **Edit Widgets** to add monthly charges or AI limits in your active theme.

## Export and import

**Settings** exports and imports subscriptions as CSV files. API keys stay out of the file.

<details>
<summary>CSV format and email import with an AI agent</summary>

```csv
name,price,first payment
Netflix,15.49,2022-05-03
```

Dates use `YYYY-MM-DD`, prices use a period for decimals, and `app id` fixes missing icons. Export once to see all columns. Imports add new rows, update matching `id`s, and delete nothing.

An AI agent can build this CSV with the [import-from-email](.claude/skills/import-from-email/SKILL.md) skill ([connecting](.claude/skills/import-from-email/references/connect.md) Gmail, Outlook, iCloud, and Proton without your password, or Mail on macOS). Check where your agent sends data and review the file before importing.

</details>

## Privacy

subBar has no account and no analytics.

- Data: `~/Library/Application Support/Subbar` on macOS, or `$XDG_DATA_HOME/Subbar` (`~/.local/share/Subbar`) on Linux.
- API keys: `com.subbar.app.api-keys` in macOS Keychain or Linux Secret Service.
- Network: App Store icon/genre lookup, [Frankfurter](https://frankfurter.dev) daily for multiple currencies, your cloned repo for updates, and DeepSeek/OpenRouter/OpenCode Go (keys go only to that service).

## Contributing & License

The calendar design is inspired by a video by [@marten_maxxx](https://x.com/marten_maxxx).

See [CONTRIBUTING.md](CONTRIBUTING.md) for builds, tests, and module layout. Code is [MIT No Attribution](LICENSE). App icons belong to their owners, and Fraunces, Karla, and Spline Sans Mono use the SIL Open Font License in `Resources/Fonts`.
