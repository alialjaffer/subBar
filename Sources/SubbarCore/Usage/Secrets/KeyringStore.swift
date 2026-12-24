#if os(Linux)
import CLibSecret
import Foundation

public struct KeyringStore: SecretStore {
    private let service: String

    public init(service: String = "com.subbar.app.api-keys") {
        self.service = service
    }

    public func read(_ id: UUID) throws -> String? {
        try withItem(id) { schema, attributes, error in
            guard let secret = secret_password_lookupv_sync(schema, attributes, nil, &error) else { return nil }
            defer { secret_password_free(secret) }
            return String(cString: secret)
        }
    }

    public func save(_ secret: String, for id: UUID) throws {
        try withItem(id) { schema, attributes, error in
            _ = secret_password_storev_sync(
                schema, attributes, SECRET_COLLECTION_DEFAULT, "Subbar API key", secret, nil, &error)
        }
    }

    public func delete(_ id: UUID) throws {
        try withItem(id) { schema, attributes, error in
            _ = secret_password_clearv_sync(schema, attributes, nil, &error)
        }
    }

    private typealias Item<Value> = (
        UnsafePointer<SecretSchema>, OpaquePointer, inout UnsafeMutablePointer<GError>?
    ) -> Value

    private func withItem<Value>(_ id: UUID, _ body: Item<Value>) throws -> Value {
        let kinds = g_hash_table_new_full(g_str_hash, g_str_equal, g_free, nil)!
        let attributes = g_hash_table_new_full(g_str_hash, g_str_equal, g_free, g_free)!
        defer {
            g_hash_table_unref(kinds)
            g_hash_table_unref(attributes)
        }
        for (key, value) in ["service": service, "account": id.uuidString] {
            g_hash_table_insert(
                kinds, g_strdup(key), UnsafeMutableRawPointer(bitPattern: Int(SECRET_SCHEMA_ATTRIBUTE_STRING.rawValue)))
            g_hash_table_insert(attributes, g_strdup(key), g_strdup(value))
        }
        let schema = secret_schema_newv(service, SECRET_SCHEMA_NONE, kinds)!
        defer { secret_schema_unref(schema) }

        var error: UnsafeMutablePointer<GError>?
        let value = body(schema, attributes, &error)
        if let error {
            defer { g_error_free(error) }
            throw KeyringError(reason: String(cString: error.pointee.message))
        }
        return value
    }
}

struct KeyringError: LocalizedError {
    let reason: String
    var errorDescription: String? { reason }
}
#endif
