# Subbar

A macOS menu bar app that shows your subscriptions on a calendar.

1. Run `make install` to build the app and open it from `/Applications`.
2. Click the calendar icon in the menu bar.
3. Click **+** to add a subscription.

Run `make test` for the tests.

The app keeps your subscriptions on this Mac in `~/Library/Application Support/Subbar`.

The app sends the name you type to the Apple App Store search to find an icon. It saves an icon only when a subscription uses it.

## AI limits

Set **AI limits** on a subscription to show how much of each limit remains.

- **OpenCode Go** shows the 5-hour, weekly, and monthly limits. The app runs `opencode auth export opencode-go` to get your Go keys and sends them only to `opencode.ai`. It tries the active key first, then the others.
- **Gemini** shows the 5-hour and weekly limits for Gemini models in Antigravity. The app runs `agy usage --json`, so it needs the Antigravity CLI, signed in. The Gemini website counts its own usage separately.
- **Claude** shows the 5-hour and weekly limits. Claude Code reports no monthly limit. The numbers update only while you use Claude Code.

Claude needs `jq` and one setting. Add this to `~/.claude/settings.json`. You can also use the full path to `Resources/claude-statusline.sh` in this folder:

```json
"statusLine": {
  "type": "command",
  "command": "/Applications/Subbar.app/Contents/Resources/claude-statusline.sh"
}
```

The icons belong to their owners.

## Build scripts

`scripts/swiftpm.sh` runs SwiftPM. It works around two faults that a Command Line Tools update can leave behind, without changing system files:

- A stale `module.modulemap` that defines `SwiftBridging` twice.
- Stale private interfaces that do not match the SwiftPM manifest library.
