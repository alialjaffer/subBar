import Foundation
import SubbarCore

public struct BuildInfo: Codable, Equatable, Sendable {
    public static let fileName = "build-info.json"

    public let folder: String
    public let commit: String
    public let version: String?

    private enum CodingKeys: String, CodingKey {
        case folder = "SubbarSourceFolder"
        case commit = "SubbarSourceCommit"
        case version = "SubbarVersion"
    }

    public init(folder: String, commit: String, version: String? = nil) {
        self.folder = folder
        self.commit = commit
        self.version = version
    }

    public init?(appFolder: URL, fileManager: FileManager = .default) {
        let file = appFolder.appending(path: Self.fileName)
        guard let data = fileManager.contents(atPath: file.path),
              let value = try? JSONDecoder().decode(Self.self, from: data),
              !value.folder.isEmpty, !value.commit.isEmpty
        else { return nil }
        self = value
    }

    public init?(data: Data) {
        guard let value = try? JSONDecoder().decode(Self.self, from: data),
              !value.folder.isEmpty, !value.commit.isEmpty
        else { return nil }
        self = value
    }

    public var dictionary: [String: Any] {
        [SourceCheckout.folderKey: folder, SourceCheckout.commitKey: commit]
    }

    public var checkout: SourceCheckout? {
        SourceCheckout(info: dictionary)
    }

    public func encoded() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(self)
    }

    public func write(to appFolder: URL, fileManager: FileManager = .default) throws {
        try fileManager.createDirectory(at: appFolder, withIntermediateDirectories: true)
        let data = try encoded()
        try data.write(to: appFolder.appending(path: Self.fileName), options: .atomic)
    }
}
