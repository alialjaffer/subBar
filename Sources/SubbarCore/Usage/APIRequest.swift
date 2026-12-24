import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

struct APIRequest: Sendable {
    let provider: UsageProvider
    let key: String
    var session = URLSession(configuration: .ephemeral)

    func get(_ url: URL) async throws -> Data {
        var request = URLRequest(url: url, timeoutInterval: 20)
        request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        let (data, response) = try await session.data(for: request)
        switch (response as? HTTPURLResponse)?.statusCode {
        case 200: return data
        case 401: throw UsageError.keyRejected(provider)
        case 403: throw UsageError.noAllowance(provider)
        default: throw UsageError.unavailable
        }
    }
}
