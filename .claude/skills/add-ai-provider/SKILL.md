---
name: add-ai-provider
description: Add a new AI service to the AI limits feature of subBar, so that a subscription can show its remaining usage or balance. Use when asked to support, track, or add limits, quota, usage, credits, or balance for another AI provider, plan, or CLI.
---

# Add an AI provider

A provider is one enum case, one profile, one source file, and its tests. The UI, refresh, keychain, tool lookup, and error text need no change.

## 1. Find a supported interface

Search the web and read the primary documentation before you write code. Never guess a URL, a field name, or a unit.

Choose the first of these that exists:

1. A documented CLI command that prints JSON, such as `agy usage --json`.
2. A documented HTTP endpoint that accepts the API key of the user.
3. Data that the tool already hands to other programs, such as the Claude Code status line.

Stop and tell the user if the only route is a browser cookie, a token copied from another app, or a private endpoint. Do not build on those.

Write down for each limit: the window, the unit (percent used, percent left, or fraction), the reset time format, and which fields can be null or absent.

## 2. Add the case and the profile

- Add the case to `UsageProvider` in `Sources/SubbarCore/Usage/UsageProvider.swift`, in alphabetical order. Subscriptions store the raw value, so never rename an existing case.
- Add its profile to `Sources/SubbarCore/Usage/ProviderProfiles.swift`.

| Field | Content |
| --- | --- |
| `label` | The name in the **AI limits** menu |
| `service` | The tool or service name. Error text uses it: "X was not found". |
| `keywords` | Lowercase whole words that select this provider from a subscription name |
| `appID`, `searchTerm` | The official App Store app. Check the seller at `https://itunes.apple.com/search?entity=software&term=NAME`. Use `nil` if there is no official app. |
| `access` | `.tool("name")`, `.folder("path")`, or `.apiKey` |
| `signIns` | Leave it out if the tool holds one account. Use `.folders(variable:standard:)` if an environment variable of the tool selects a folder for each account, and pass `account.signInEnvironment()` to the tool. Use `.listed` if the tool lists its accounts, and add the provider to `UsageAccount.signIns()`. |
| `note` | `nil`, unless the user needs a fact to decide, such as where their API key goes. Do not describe how subBar works. |
| `source` | Creates the source |

## 3. Write the source

Create `Sources/SubbarCore/Usage/Providers/NAMEUsage.swift`. Copy the closest example:

| Kind | Example |
| --- | --- |
| CLI that prints JSON | `GrokUsage.swift` |
| CLI that speaks JSON-RPC on stdin and stdout | `CodexUsage.swift` |
| API key | `DeepSeekUsage.swift` |
| Several requests | `OpenRouterUsage.swift` |

Rules:

- Keep `report()` for input and output. Put parsing in a static `report(from:)` function so that tests need no network.
- `UsageMeter.percent` is the percent **used**, from 0 to 100. The UI shows what remains.
- If the service has separate limits for separate models, return `UsageReport(groups:)` with the main group first. Never put two groups in one `meters` list, because an empty group would then block the whole plan.
- Map window lengths with `UsageMeter.Window(minutes:)` or `Window(period:)`. Drop a window that you cannot name. Never invent a limit or a reset time.
- Return `UsageReport.Balance` for prepaid credit, in its own currency.
- Return `UsageReport.Credits` for top-up credits next to a plan, and only when there are any. Set `coversLimits` only if the documentation says that the service continues on credits without a setting.
- Throw a `UsageError`. Do not show raw output from a tool, because it can contain account details.
- Call `hasCommand` first if an older version of the CLI could read the subcommand as a prompt. That would spend the tokens of the user.
- Turn off automatic updates and sign-in windows with the environment variables of the CLI.
- Get API keys from `account.apiKey(in:)` only. Send a key only to its own service.
- Make independent requests at the same time. Each refresh runs every 5 minutes, and when the panel opens.

If the CLI installs outside the usual folders, add its folder to `CommandLineTool.standardFolders`.

## 4. Test

Add to `Tests/SubbarCoreTests/ProviderTests.swift`:

- A name in `namesSuggestAProvider`.
- A successful report that uses the documented sample response.
- Each case where the service gives no limit, a null field, or a signed-out answer.
- For a CLI, a fake tool through `report(_:script:)`.

`everyProviderExplainsWhatIsMissing` covers the new case without a change.

Run `make test`. If the user has an account, run `make install` and compare the numbers with the service. If nobody has, say so in the README and in your reply.

## 5. Finish

- Add a row to the **AI limits** table in `README.md`. Update the **Privacy** table if subBar contacts a new service.
- Commit with a one-line message and no AI attribution.
