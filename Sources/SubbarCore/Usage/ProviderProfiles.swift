extension UsageProvider {
    public var profile: ProviderProfile {
        switch self {
        case .chatGPT:
            ProviderProfile(
                label: "ChatGPT (Codex)",
                service: "Codex",
                keywords: ["chatgpt", "codex", "openai"],
                appID: 6_448_311_069,
                searchTerm: "ChatGPT",
                access: .tool("codex"),
                explanation: "Asks the Codex CLI for the limits of your ChatGPT plan.",
                source: { account, _ in CodexUsage(account: account) })
        case .claude:
            ProviderProfile(
                label: "Claude",
                service: "Claude Code",
                keywords: ["claude", "anthropic"],
                appID: 6_473_753_684,
                searchTerm: "Claude by Anthropic",
                access: .folder(ClaudeCodeInstall.defaultLocation),
                explanation: "Reads the 5-hour and weekly limits that Claude Code reports.",
                source: { account, _ in ClaudeCodeUsage(install: ClaudeCodeInstall(location: account.location)) })
        case .cursor:
            ProviderProfile(
                label: "Cursor (Grok Build)",
                service: "Grok Build",
                keywords: ["cursor"],
                appID: 6_767_085_653,
                searchTerm: "Grok Build",
                access: .tool("grok"),
                explanation: "Cursor is now Grok Build. Asks the Grok Build CLI for the limit of your plan.",
                source: { account, _ in GrokUsage(account: account) })
        case .deepSeek:
            ProviderProfile(
                label: "DeepSeek API",
                service: "DeepSeek",
                keywords: ["deepseek"],
                appID: 6_737_597_349,
                searchTerm: "DeepSeek",
                access: .apiKey,
                explanation: "Shows your balance. The key stays in your keychain and goes only to DeepSeek.",
                source: { account, secrets in DeepSeekUsage(account: account, secrets: secrets) })
        case .gemini:
            ProviderProfile(
                label: "Gemini (Antigravity)",
                service: "the Antigravity CLI",
                keywords: ["gemini", "antigravity", "google ai"],
                appID: 6_477_489_729,
                searchTerm: "Google Gemini",
                access: .tool("agy"),
                explanation: "Asks the Antigravity CLI for your 5-hour and weekly Gemini limits.",
                source: { account, _ in AntigravityUsage(account: account) })
        case .grok:
            ProviderProfile(
                label: "Grok",
                service: "Grok Build",
                keywords: ["grok", "supergrok"],
                appID: 6_670_324_846,
                searchTerm: "Grok",
                access: .tool("grok"),
                explanation: "Asks the Grok Build CLI for the limit of your plan.",
                source: { account, _ in GrokUsage(account: account) })
        case .muse:
            ProviderProfile(
                label: "Muse",
                service: "Muse Code",
                keywords: ["muse", "meta ai"],
                appID: 6_760_173_601,
                searchTerm: "Muse from Meta",
                access: .tool("muse"),
                explanation: "Asks the Muse CLI for your 5-hour and weekly limits.",
                source: { account, _ in MuseUsage(account: account) })
        case .openCodeGo:
            ProviderProfile(
                label: "OpenCode Go",
                service: "OpenCode",
                keywords: ["opencode"],
                appID: 6_788_226_734,
                searchTerm: "OpenCode",
                access: .tool("opencode"),
                explanation: "Uses your OpenCode Go key from OpenCode to ask opencode.ai for your limits.",
                source: { account, _ in OpenCodeGoUsage(account: account) })
        case .openRouter:
            ProviderProfile(
                label: "OpenRouter",
                service: "OpenRouter",
                keywords: ["openrouter"],
                appID: nil,
                searchTerm: nil,
                access: .apiKey,
                explanation: "Shows your balance and key limit. The key stays in your keychain and goes only to OpenRouter.",
                source: { account, secrets in OpenRouterUsage(account: account, secrets: secrets) })
        }
    }
}
