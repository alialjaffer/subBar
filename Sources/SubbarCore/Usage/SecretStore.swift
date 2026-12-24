import Foundation
import Security

public protocol SecretStore: Sendable {
    func read(_ id: UUID) throws -> String?
    func save(_ secret: String, for id: UUID) throws
    func delete(_ id: UUID) throws
}

public struct KeychainStore: SecretStore {
    private let service: String

    public init(service: String = "com.subbar.app.api-keys") {
        self.service = service
    }

    public func read(_ id: UUID) throws -> String? {
        var query = item(id)
        query[kSecReturnData] = true
        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecItemNotFound { return nil }
        try check(status)
        return (result as? Data).map { String(decoding: $0, as: UTF8.self) }
    }

    public func save(_ secret: String, for id: UUID) throws {
        let value = [kSecValueData: Data(secret.utf8)] as [CFString: Any]
        let status = SecItemUpdate(item(id) as CFDictionary, value as CFDictionary)
        guard status == errSecItemNotFound else { return try check(status) }
        try check(SecItemAdd(item(id).merging(value) { $1 } as CFDictionary, nil))
    }

    public func delete(_ id: UUID) throws {
        let status = SecItemDelete(item(id) as CFDictionary)
        if status != errSecItemNotFound { try check(status) }
    }

    private func item(_ id: UUID) -> [CFString: Any] {
        [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: service,
            kSecAttrAccount: id.uuidString,
        ]
    }

    private func check(_ status: OSStatus) throws {
        guard status == errSecSuccess else {
            throw NSError(domain: NSOSStatusErrorDomain, code: Int(status))
        }
    }
}
