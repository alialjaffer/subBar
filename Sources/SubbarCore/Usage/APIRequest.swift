import Foundation

struct APIRequest: Sendable {
    let provider: UsageProvider
    let key: String
    var http = HTTPClient.secret

    func get(_ url: URL) async throws -> Data {
        let response = try await http.get(
            url, headers: ["Authorization": "Bearer \(key)", "Accept": "application/json"])
        switch response.status {
        case 200: return response.data
        case 401: throw UsageError.keyRejected(provider)
        case 403: throw UsageError.noAllowance(provider)
        default: throw UsageError.unavailable
        }
    }
}
