import Foundation

public protocol SecretStore: Sendable {
    func read(_ id: UUID) throws -> String?
    func save(_ secret: String, for id: UUID) throws
    func delete(_ id: UUID) throws
}

public enum SecretStorage {
    #if os(Linux)
    public static let name = "keyring"
    #else
    public static let name = "keychain"
    #endif
}
