# Subbar

A macOS menu bar app that shows your subscriptions on a calendar. It needs macOS 14 or later.

## Use

1. Click the calendar icon in the menu bar.
2. Click **+** to add a subscription.
3. Click an icon in the calendar, or a row in any list, to edit a subscription.
4. Drag an icon or a row to another day to change its billing date. Subbar asks you to confirm.

The list button shows every subscription, including those with no charge this month. To see the next charges under the calendar, turn on **Show upcoming** in **Settings**.

- **Label:** add up to 3 characters to tell apart two subscriptions to the same app.
- **Icon:** search for another app if you want to use its icon.
- **End date:** set one for a plan that stops, such as instalments.
- **Currency:** each subscription has its own currency. Totals use your main currency.

Subbar picks your main currency from the time zone of your Mac. You can change it in **Settings**.

## Themes

Choose a theme in **Settings**. Subbar comes with its own theme and five others: Catppuccin, Dracula, Gruvbox, Nord, and Solarized. Their colors come from those projects, which use the MIT license.

A theme is a JSON file. To make one, copy a file from `Resources/Themes`, change the name and the hex codes, and click **Add theme…** in **Settings**. A theme can have a `light` section, a `dark` section, or both. Right-click a theme that you added to remove it.

## AI limits

Set **AI limits** on a subscription to show how much of each limit remains.

| Service | Limits | What Subbar needs |
| --- | --- | --- |
| ChatGPT | 5-hour, weekly, monthly, as your plan allows | The Codex CLI (`codex`), signed in |
| Claude | 5-hour, weekly | Claude Code. Click **Connect** in the subscription. |
| Cursor | The limit of your plan | The Grok Build CLI (`grok`), signed in. Cursor is now Grok Build. |
| DeepSeek API | Balance | An API key |
| Gemini | 5-hour, weekly | The Antigravity CLI (`agy`), signed in |
| Grok | The limit of your plan | The Grok Build CLI (`grok`), signed in |
| Muse | 5-hour, weekly | The Muse CLI (`muse`) 1.4.13 or later, signed in |
| OpenCode Go | 5-hour, weekly, monthly | OpenCode, signed in |
| OpenRouter | Balance, key limit | An API key. The balance needs a management key or an admin key. |

ChatGPT, Cursor, DeepSeek, Grok, Muse, and OpenRouter follow the published formats, but nobody has tested them with a real account yet. Please report what you see.

Each service has a default location, such as `~/.claude`. Change it in the subscription if your tool is somewhere else.

**Connect** adds a `statusLine` entry to the `settings.json` file of Claude Code. It saves a copy of the file first, as `settings.json.before-subbar`. It does not replace a status line that you already have. Claude limits update only while you use Claude Code.

## Privacy

Subbar has no account and no analytics. Your data stays in `~/Library/Application Support/Subbar`. API keys stay in your keychain. Subbar contacts these services:

| Service | Sent | When |
| --- | --- | --- |
| Apple App Store search | The name that you type | When you add or edit a subscription |
| Frankfurter | Nothing about you | Once a day, if you use more than one currency |
| OpenCode, DeepSeek, OpenRouter | Your key for that service | When you track its limits |

## Develop

| Command | Result |
| --- | --- |
| `make test` | Runs the tests |
| `make install` | Builds the app and installs it in `/Applications` |
| `make icon` | Draws the app icon again |
| `make release` | Builds, signs, and notarizes the disk image |

`scripts/swiftpm.sh` runs SwiftPM. It works around two faults that a Command Line Tools update can leave behind, without changing system files:

- A stale `module.modulemap` that defines `SwiftBridging` twice.
- Stale private interfaces that do not match the SwiftPM manifest library.

## Release

You need an Apple Developer Program membership.

1. Install a **Developer ID Application** certificate in your keychain.
2. Save your notarization login: `xcrun notarytool store-credentials subbar`.
3. Set the version in `Resources/Info.plist`.
4. Run `SIGN_IDENTITY="Developer ID Application: NAME (TEAM)" NOTARY_PROFILE=subbar make release`.
5. Publish the disk image from the `build` folder.

App icons in the app belong to their owners.
