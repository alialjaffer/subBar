<h1 align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/logo/dark.svg">
    <img src="docs/logo/light.svg" alt="subBar" width="660">
  </picture>
</h1>

subBar is a macOS and Linux menu bar / system tray app that puts your subscriptions on a calendar and shows what is left of your AI plans. It needs macOS 14 or later, or Linux with GTK 4.14 or later.

![The subBar panel in its light and dark themes, with subscriptions on a December calendar](docs/screenshots/calendar.webp)

The screenshots use made-up data.

## Use subBar

Click the periscope in the menu bar, and click **+** to add a subscription. subBar finds the icon in the App Store when you type a name. If you want the icon of a different app, open **More details** and search for it there.

Click an icon on the calendar to mark it as paid, and click it again to undo that. Right-click it to edit the subscription, or click an empty day to add one there. You can drag an icon to another day to change its billing date, and subBar asks you to confirm before it moves anything. Charges get a tick by themselves once their day has passed, and the total at the top counts down to what is still to pay. When a month is fully paid, it says so. Swipe left or right with two fingers to change the month, and swipe right to go back from any other screen. The list button at the top shows every plan you have and what the next 12 months will cost. The chart button shows what you have paid so far, and which plans and categories cost the most.

subBar picks a category for each subscription from its name, its AI service or its App Store genre. You can choose another one under **More details**. What you have paid so far is worked out from the start date and the current price, so earlier price changes are not included.

Two subscriptions to the same app can look identical on the calendar. Give each one a label of up to three characters under **More details**, and the label appears on its icon. If a plan stops on a known date, as instalments do, turn on **End date?** and pick the last day.

Prices can be in any currency. subBar converts them and shows totals in your main currency, which it picks from the time zone of your Mac until you choose another one in **Settings**.

![The statistics page next to the list of all plans](docs/screenshots/statistics.webp)

## Export and import

**Settings** can export your subscriptions to a CSV file and import them again, on this Mac or another one. API keys are never in the file.

You can also write a file yourself in Numbers or Excel to add many subscriptions at once. Only three columns are required:

```csv
name,price,first payment
Netflix,15.49,2022-05-03
```

subBar looks up the icons by name. If an icon is missing or wrong, add an `app id` column with the number at the end of the App Store link. Export once to see the other columns. Dates look like `2026-12-31`, and prices use a point for decimals. Importing adds new rows, changes the subscriptions whose `id` is in the file, and deletes nothing. subBar shows you the counts first.

If you use an AI agent, it can find your subscriptions in your email and write the file for you. Give it the [import-from-email](.claude/skills/import-from-email/SKILL.md) skill and ask it to find your subscriptions. The skill also explains [how to connect](.claude/skills/import-from-email/references/connect.md) Gmail, Outlook, iCloud and Proton, and it never needs your password. On a Mac it reads the accounts in your Mail app, and you do not have to install anything. The agent reads your email, not subBar, so check that you are happy with where your agent sends it. Look through the list before you import it.

## AI limits

![AI limits under the full calendar and under the minimal calendar, and the limits of one plan](docs/screenshots/ai-limits.webp)

Click **+**, choose **AI usage**, and pick a service. The panel then shows how much of each limit remains. Turn on **Recurring payment** to show the plan in the calendar too, or leave it off for top-up credits and free plans.

| Service | What you see | What it needs |
| --- | --- | --- |
| ChatGPT | The limits of your plan | Codex CLI, signed in |
| Claude | 5-hour and weekly limits | Claude Code, connected from the subscription |
| Cursor | The limit of your plan | Grok Build CLI, signed in |
| DeepSeek API | Balance | API key |
| Gemini | 5-hour and weekly limits | Antigravity CLI, signed in |
| Grok | The limit of your plan | Grok Build CLI, signed in |
| Muse | 5-hour and weekly limits | Muse CLI 1.4.13 or later, signed in |
| OpenCode Go | 5-hour, weekly and monthly limits | OpenCode, signed in |
| OpenRouter | Balance and key limit | API key. Only a management or admin key can read the balance. |

Claude, Gemini and OpenCode Go have been checked against real accounts. The other six follow the published formats but have not been tried with a real account yet, so please open an issue if the numbers look wrong.

subBar looks for each tool in the usual place. If yours is somewhere else, enter its location in the subscription.

Each plan is a round icon with its lowest limit. The clock around the icon shows the time until the 5-hour limit resets, and you can choose another limit in the plan. If a limit is used up, the icon shows the time until you can use the plan again. Point at an icon to see every limit. If you prefer a list with bars, open **Customize** in the themes and set **AI limits** to **List**.

DeepSeek and OpenRouter show a balance. ChatGPT and Gemini also show your credits when you have any. ChatGPT continues on credits when a limit is used up, so subBar then shows the credits instead of the wait. The other services do not offer a way to read credits.

Set a warning in a plan, and subBar sends one notification each time a limit or a balance drops below it.

### Two accounts for the same service

Add one subscription for each account, and give each one a label.

| Service | How to separate the accounts |
| --- | --- |
| ChatGPT | Make a folder for the second account and sign in with it: `mkdir ~/.codex-work && CODEX_HOME=~/.codex-work codex login`. Then enter `~/.codex-work` as the **Account folder**. |
| Claude | Use a second folder through `CLAUDE_CONFIG_DIR`, and enter it as the **Tool folder**. |
| DeepSeek API, OpenRouter | Enter the API key of each account. |
| OpenCode Go | Sign in to both accounts in OpenCode, and choose one under **Account**. |
| Cursor, Gemini, Grok, Muse | Not possible yet. subBar shows the account that is signed in. |

To connect Claude, subBar adds a `statusLine` entry to the `settings.json` file of Claude Code. It first saves a copy as `settings.json.before-subbar`, and it leaves the file alone if you already have a status line. The numbers change only while you use Claude Code.

## Widgets

![Small, medium and large widgets for charges and AI limits](docs/screenshots/widgets.webp)

Right-click the desktop, choose **Edit Widgets**, and search for subBar. One widget shows what is due this month, and at the large size it shows the calendar. The other shows the clocks of your AI plans, or the bars if your theme uses the list. Both follow your theme. Desktop widgets are macOS-only.

## Themes

![Six themes: Nord, Gruvbox, Dracula, Solarized, Catppuccin and Paper](docs/screenshots/themes.webp)

subBar has a soft pastel theme of its own, with a day and a night version. It also has a paper notebook, and five more that use the colors of [Catppuccin](https://github.com/catppuccin/palette), [Dracula](https://github.com/dracula/dracula-theme), [Gruvbox](https://github.com/morhetz/gruvbox), [Nord](https://github.com/nordtheme/nord) and [Solarized](https://github.com/altercation/solarized).

Click the palette at the top of the panel to open the list, and point at a theme to try it on. Click **Customize** to change it. You can set every color, use any font on your Mac, change the shapes and the binding rings, swap the calendar for a single row of the days that have charges, and put a gradient, soft washes of color or your own picture behind the panel. The panel shows each change while you work, and tells you if text becomes hard to read.

![The theme editor with a color picker open beside the panel](docs/screenshots/customize.webp)

To share a theme, select it and click **Share…**, which opens the Share menu of your Mac. **Save as File…** is in there too. To use a theme from somebody else, click **Add…** and choose the file, or drop it on the list. Themes are JSON files, and a picture in the background travels with them. If a theme uses a font that you do not have, subBar uses the system font instead.

Turn on **Subscription icons follow theme** to redraw the app icons in the colors of the theme.

## Privacy

subBar has no account and no analytics. Subscriptions are stored in `~/Library/Application Support/Subbar`, and API keys are stored in your keychain.

When you add a subscription, the name you type goes to the App Store search, and so do names from an imported file that have no `app id`. subBar also asks the App Store for the genre of apps that have no category yet. If you use more than one currency, subBar downloads exchange rates from [Frankfurter](https://frankfurter.dev) once a day. The daily check for updates contacts the repository you cloned from. When you track OpenCode Go, DeepSeek or OpenRouter, your key goes to that service and nowhere else.

## Install it

subBar has no signed download. You build it on your own Mac, which takes about a minute and avoids the warnings that macOS shows for apps from unknown developers.

If you use a coding agent, give it this prompt:

```text
Install subBar from https://github.com/alialjaffer/subBar following AGENTS.md.
```

[AGENTS.md](AGENTS.md) tells it what to run and what to leave alone.

Or run the install script, which checks for macOS 14 or later and the Xcode Command Line Tools, clones the repository into `~/subBar` (or `SUBBAR_DIR`), and runs `make install`. If that folder already has a clean checkout of subBar, it pulls the latest commits instead of overwriting your changes.

```sh
curl -fsSL https://raw.githubusercontent.com/alialjaffer/subBar/main/install.sh | bash
```

To read the script first:

```sh
curl -fsSL https://raw.githubusercontent.com/alialjaffer/subBar/main/install.sh -o install.sh
less install.sh
bash install.sh
```

To do it yourself (macOS 14 or later only):

1. Install the Xcode Command Line Tools with `xcode-select --install`.
2. Clone `https://github.com/alialjaffer/subBar`.
3. Run `make install` in the folder you cloned.

The app goes to `/Applications` and opens. Keep the folder you cloned, because subBar uses it to update itself.

subBar looks for new commits once a day and shows a dot on the settings button when it finds some. Click **Update and restart** in **Settings** to pull them, build them and replace the app. It never overwrites changes you made to the code, and if the build fails you keep the version you have. You can also pull and run `make install` yourself.

To remove the app, run `make uninstall`.

### Linux

subBar runs on Linux using GTK 4 and libsecret (desktop widgets are macOS-only).

Prerequisites:

- **Fedora:** `sudo dnf install -y swift-lang pkgconf-pkg-config gtk4-devel libsecret-devel make` (the installed binary links against `swift-lang-runtime`).
- **Ubuntu / Debian:** `sudo apt install -y pkg-config libgtk-4-dev libsecret-1-dev make`, plus [Swift 6](https://www.swift.org/install/linux/).

Run `./scripts/linux/check-tools.sh` to check what is missing. To build and install from a clone:

1. Clone `https://github.com/alialjaffer/subBar`.
2. Run `make test` to run the test suite.
3. Run `make install` to install into `~/.local/lib/subbar`, link `subbar` and `subbar-statusline` in `~/.local/bin`, add the desktop entry and icon, and start the app.

The install script (`install.sh`) also supports Linux: it clones or updates `~/subBar` (or `SUBBAR_DIR`), runs `./scripts/linux/check-tools.sh`, and runs `make install`.

To remove it on Linux, run `make uninstall`. Subscriptions are kept in `$XDG_DATA_HOME/Subbar` (`~/.local/share/Subbar` by default), and API keys are stored in your Secret Service keyring.

## Work on it

Run `make test` for the tests. The repository has skills for [adding an AI provider](.claude/skills/add-ai-provider/SKILL.md) and for [working with themes](.claude/skills/work-with-themes/SKILL.md).

`scripts/swiftpm.sh` wraps SwiftPM because updates to the Command Line Tools can leave two faults behind. One is an old `module.modulemap` that defines `SwiftBridging` twice. The other is a set of old private interfaces that do not match the SwiftPM library. The script hides both from the compiler and does not change system files.

## License

The code uses the [MIT No Attribution](LICENSE) license. You can use, change and sell it, and you do not have to credit anyone.

Some parts are not covered by it. App icons belong to their owners. Fraunces, Karla and Spline Sans Mono are included under the SIL Open Font License, which is next to them in `Resources/Fonts`.
