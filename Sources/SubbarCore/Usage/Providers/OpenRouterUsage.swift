import Foundation

struct OpenRouterUsage: UsageSource {
    private static let base = URL(string: "https://openrouter.ai/api/v1")!

    let account: UsageAccount
    let secrets: any SecretStore

    func report() async throws -> UsageReport {
        let request = APIRequest(provider: .openRouter, key: try account.apiKey(in: secrets))
        async let credits = try? request.get(Self.base.appending(path: "credits"))
        let key = try await request.get(Self.base.appending(path: "key"))
        return try Self.report(key: key, credits: await credits)
    }

    static func report(key: Data, credits: Data?) throws -> UsageReport {
        let limits = try JSONDecoder().decode(Response<Key>.self, from: key).data
        let account = try credits.map { try JSONDecoder().decode(Response<Credits>.self, from: $0).data }
        let balance = account.map {
            UsageReport.Balance(amount: $0.total_credits - $0.total_usage, currency: "USD")
        }
        let meters = [meter(for: limits)].compactMap { $0 }
        guard balance != nil || !meters.isEmpty else { throw UsageError.noAllowance(.openRouter) }
        return UsageReport(meters: meters, balance: balance)
    }

    private static func meter(for key: Key) -> UsageMeter? {
        guard let limit = key.limit, let remaining = key.limit_remaining, limit > 0 else { return nil }
        return UsageMeter(
            window: key.limit_reset.flatMap(UsageMeter.Window.init(period:)) ?? .total,
            percent: (1 - remaining / limit) * 100,
            resetsAt: nil)
    }

    private struct Response<Value: Decodable>: Decodable {
        let data: Value
    }

    private struct Key: Decodable {
        let limit: Double?
        let limit_remaining: Double?
        let limit_reset: String?
    }

    private struct Credits: Decodable {
        let total_credits: Decimal
        let total_usage: Decimal
    }
}
