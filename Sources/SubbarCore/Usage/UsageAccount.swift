import Foundation

public struct UsageAccount: Hashable, Sendable {
    public let provider: UsageProvider
    public let location: String?
    public let signIn: String?
    public let keyID: UUID?

    public init(provider: UsageProvider, location: String? = nil, signIn: String? = nil, subscriptionID: UUID) {
        self.provider = provider
        self.location = location
        self.signIn = provider.profile.signIns == .one ? nil : signIn
        keyID = provider.profile.access == .apiKey ? subscriptionID : nil
    }

    public var defaultLocation: String? {
        switch provider.profile.access {
        case .tool(let name): CommandLineTool.defaultPath(of: name)
        case .folder(let path): path
        case .apiKey: nil
        }
    }

    public var locationExists: Bool {
        guard let path = location ?? defaultLocation else { return true }
        switch provider.profile.access {
        case .tool: return CommandLineTool(at: path) != nil
        case .folder: return Self.isFolder(path)
        case .apiKey: return true
        }
    }

    public var signInFolderExists: Bool {
        guard case .folders = provider.profile.signIns, let signIn else { return true }
        return Self.isFolder(signIn)
    }

    public func signIns() async throws -> [SignIn] {
        guard provider.profile.signIns == .listed else { return [] }
        return try await OpenCodeGoUsage(account: self).signIns()
    }

    public func source(secrets: any SecretStore) -> any UsageSource {
        provider.profile.source(self, secrets)
    }

    func signInEnvironment() throws -> [String: String] {
        guard case .folders(let variable, _) = provider.profile.signIns, let signIn else { return [:] }
        guard signInFolderExists else { throw UsageError.accountMissing(provider) }
        return [variable: NSString(string: signIn).expandingTildeInPath]
    }

    private static func isFolder(_ path: String) -> Bool {
        var isFolder: ObjCBool = false
        let expanded = NSString(string: path).expandingTildeInPath
        return FileManager.default.fileExists(atPath: expanded, isDirectory: &isFolder) && isFolder.boolValue
    }

    func tool() throws -> CommandLineTool {
        guard let path = location ?? defaultLocation, let tool = CommandLineTool(at: path) else {
            throw UsageError.toolMissing(provider)
        }
        return tool
    }

    func apiKey(in secrets: any SecretStore) throws -> String {
        guard let keyID, let key = try secrets.read(keyID) else { throw UsageError.keyMissing(provider) }
        return key
    }
}
