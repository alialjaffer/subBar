import Foundation

public protocol SubscriptionRepository: Sendable {
    func load() throws -> [Subscription]
    func save(_ subscriptions: [Subscription]) throws
}

public struct UnreadableFileError: LocalizedError {
    public let backup: URL

    public var errorDescription: String? {
        "Your saved subscriptions could not be read. The file was kept as \(backup.lastPathComponent)."
    }
}

public struct JSONFileRepository: SubscriptionRepository {
    private let file: URL
    private let fallbackCurrency: String

    public init(file: URL, fallbackCurrency: String) {
        self.file = file
        self.fallbackCurrency = fallbackCurrency
    }

    public static func standard(fallbackCurrency: String) -> JSONFileRepository {
        JSONFileRepository(
            file: .subbarSupport.appending(path: "subscriptions.json"), fallbackCurrency: fallbackCurrency)
    }

    public func load() throws -> [Subscription] {
        guard FileManager.default.fileExists(atPath: file.path) else { return [] }
        let data = try Data(contentsOf: file)
        let decoder = JSONDecoder()
        decoder.userInfo[.fallbackCurrency] = fallbackCurrency
        do {
            let subscriptions = try decoder.decode([Subscription].self, from: data)
            if try encoded(subscriptions) != data { try? save(subscriptions) }
            return subscriptions
        } catch is DecodingError {
            let backup = file.deletingLastPathComponent()
                .appending(path: "subscriptions-unreadable-\(UUID().uuidString.prefix(8)).json")
            try FileManager.default.moveItem(at: file, to: backup)
            throw UnreadableFileError(backup: backup)
        }
    }

    public func save(_ subscriptions: [Subscription]) throws {
        try FileManager.default.createDirectory(
            at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try encoded(subscriptions).write(to: file, options: .atomic)
    }

    private func encoded(_ subscriptions: [Subscription]) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(subscriptions)
    }
}
