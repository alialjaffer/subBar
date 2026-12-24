import Foundation

public struct UsageAccount: Hashable, Sendable {
    public let provider: UsageProvider
    public let location: String?
    public let keyID: UUID?

    public init(provider: UsageProvider, location: String? = nil, subscriptionID: UUID) {
        self.provider = provider
        self.location = location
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
        case .folder:
            var isFolder: ObjCBool = false
            let expanded = NSString(string: path).expandingTildeInPath
            return FileManager.default.fileExists(atPath: expanded, isDirectory: &isFolder) && isFolder.boolValue
        case .apiKey: return true
        }
    }

    public func source(secrets: any SecretStore) -> any UsageSource {
        provider.profile.source(self, secrets)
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
