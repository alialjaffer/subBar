import Foundation

public struct UsageAccount: Hashable, Sendable {
    public let provider: UsageProvider
    public let location: String?

    public init(provider: UsageProvider, location: String?) {
        self.provider = provider
        self.location = location
    }

    public var defaultLocation: String {
        switch provider {
        case .claude: ClaudeCodeInstall.defaultLocation
        case .gemini: CommandLineTool.defaultPath(of: AntigravityUsage.toolName)
        case .openCodeGo: CommandLineTool.defaultPath(of: OpenCodeGoUsage.toolName)
        }
    }

    public var locationExists: Bool {
        let path = NSString(string: location ?? defaultLocation).expandingTildeInPath
        switch provider {
        case .claude:
            var isFolder: ObjCBool = false
            return FileManager.default.fileExists(atPath: path, isDirectory: &isFolder) && isFolder.boolValue
        case .gemini, .openCodeGo:
            return CommandLineTool(at: path) != nil
        }
    }

    public var source: any UsageSource {
        switch provider {
        case .claude: ClaudeCodeUsage(install: ClaudeCodeInstall(location: location))
        case .gemini: AntigravityUsage(location: location)
        case .openCodeGo: OpenCodeGoUsage(location: location)
        }
    }
}
