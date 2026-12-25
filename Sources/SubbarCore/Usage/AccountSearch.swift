import Foundation

public struct AccountSearch: Sendable {
    private static let concurrentChecks = 4

    private let home: URL
    private let hasTool: @Sendable (UsageAccount) -> Bool
    private let signIns: @Sendable (UsageAccount) async throws -> [SignIn]
    private let check: @Sendable (UsageAccount) async throws -> Void

    public init(secrets: any SecretStore) {
        self.init(
            home: FileManager.default.homeDirectoryForCurrentUser, hasTool: \.locationExists,
            signIns: { try await $0.signIns() },
            check: { _ = try await $0.source(secrets: secrets).report() })
    }

    init(
        home: URL, hasTool: @escaping @Sendable (UsageAccount) -> Bool,
        signIns: @escaping @Sendable (UsageAccount) async throws -> [SignIn],
        check: @escaping @Sendable (UsageAccount) async throws -> Void
    ) {
        self.home = home
        self.hasTool = hasTool
        self.signIns = signIns
        self.check = check
    }

    public func run() async -> [FoundAccount] {
        var found = folders(of: .claude) + folders(of: .codex)
        for provider in [UsageProvider.gemini, .grok, .muse] where hasTool(Self.account(provider)) {
            found.append(single(provider))
        }
        found += await openCodeAccounts()
        return await checked(found)
    }

    public func look(in folder: URL) async -> FoundAccount? {
        guard let kind = [AccountFolder.codex, .claude].first(where: { $0.isAccount(folder) }) else { return nil }
        return await checked([account(in: folder, kind: kind)]).first
    }

    private static func account(_ provider: UsageProvider, location: String? = nil, signIn: String? = nil) -> UsageAccount {
        UsageAccount(provider: provider, location: location, signIn: signIn, subscriptionID: UUID())
    }

    private func single(_ provider: UsageProvider) -> FoundAccount {
        let account = Self.account(provider)
        return FoundAccount(
            account: account, name: nil, badge: nil, status: .ready, identities: [FoundAccount.identity(of: account)])
    }

    private func folders(of kind: AccountFolder) -> [FoundAccount] {
        if kind.provider == .chatGPT, !hasTool(Self.account(.chatGPT)) { return [] }
        let folders = kind.all(in: home)
        return folders
            .filter { kind.provider == .chatGPT || kind.isAccount($0) }
            .map { account(in: $0, kind: kind) }
    }

    private func account(in folder: URL, kind: AccountFolder) -> FoundAccount {
        let isStandard = folder.standardizedFileURL.path == home.appending(path: ".\(kind.name)").standardizedFileURL.path
        let path = shortPath(folder)
        let account = kind.provider == .claude
            ? Self.account(.claude, location: isStandard ? nil : path)
            : Self.account(kind.provider, signIn: isStandard ? nil : path)
        return FoundAccount(
            account: account, name: path, badge: isStandard ? nil : FoundAccount.badge(for: kind.label(of: folder)),
            status: kind.isAccount(folder) ? .ready : Self.signedOut,
            identities: [FoundAccount.identity(of: account)])
    }

    private func shortPath(_ folder: URL) -> String {
        let path = folder.standardizedFileURL.path
        let root = home.standardizedFileURL.path + "/"
        return path.hasPrefix(root) ? "~/" + path.dropFirst(root.count) : path
    }

    private func openCodeAccounts() async -> [FoundAccount] {
        guard hasTool(Self.account(.openCodeGo)) else { return [] }
        guard let list = try? await signIns(Self.account(.openCodeGo)), !list.isEmpty else {
            var missing = single(.openCodeGo)
            missing.status = Self.signedOut
            return [missing]
        }
        let isAlone = list.count == 1
        return list.map { item in
            let account = Self.account(.openCodeGo, signIn: isAlone ? nil : item.id)
            var identities: Set = [FoundAccount.identity(of: Self.account(.openCodeGo, signIn: item.id))]
            if isAlone || item.isActive { identities.insert(FoundAccount.identity(of: Self.account(.openCodeGo))) }
            return FoundAccount(
                account: account, name: isAlone ? nil : item.label,
                badge: isAlone ? nil : FoundAccount.badge(for: item.label), status: .ready, identities: identities)
        }
    }

    private func checked(_ accounts: [FoundAccount]) async -> [FoundAccount] {
        var statuses: [String: FoundAccount.Status] = [:]
        let results = accounts.results(limit: Self.concurrentChecks) { [check] found in
            (found.id, await Self.status(of: found, check: check))
        }
        for await (id, status) in results { statuses[id] = status }
        return accounts.map { found in
            var found = found
            found.status = statuses[found.id] ?? found.status
            return found
        }
    }

    private static let signedOut = FoundAccount.Status.problem("Not signed in")

    private static func status(
        of found: FoundAccount, check: @Sendable (UsageAccount) async throws -> Void
    ) async -> FoundAccount.Status {
        guard found.status == .ready else { return found.status }
        if found.provider == .claude {
            return switch ClaudeCodeInstall(location: found.account.location).connection {
            case .connected: .ready
            case .disconnected: .needsConnection
            case .otherStatusLine: .problem("Has another status line")
            case .unreadableSettings: .problem("Settings are not valid")
            }
        }
        do {
            try await check(found.account)
            return .ready
        } catch UsageError.notSignedIn, UsageError.accountMissing {
            return signedOut
        } catch UsageError.keyRejected {
            return .problem("Sign in again")
        } catch UsageError.toolOutdated {
            return .problem("Needs an update")
        } catch UsageError.noAllowance {
            return .problem("No limits on this plan")
        } catch UsageError.toolMissing {
            return .problem("Tool not found")
        } catch {
            return .ready
        }
    }
}
