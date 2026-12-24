import Foundation

struct DeepSeekUsage: UsageSource {
    private static let endpoint = URL(string: "https://api.deepseek.com/user/balance")!

    let account: UsageAccount
    let secrets: any SecretStore

    func report() async throws -> UsageReport {
        let request = APIRequest(provider: .deepSeek, key: try account.apiKey(in: secrets))
        return try Self.report(from: await request.get(Self.endpoint))
    }

    static func report(from data: Data) throws -> UsageReport {
        let balances = try JSONDecoder().decode(Response.self, from: data).balance_infos.compactMap { info in
            Decimal(string: info.total_balance, locale: Locale(identifier: "en_US_POSIX")).map {
                UsageReport.Balance(amount: $0, currency: info.currency)
            }
        }
        guard let balance = balances.first(where: { $0.amount != 0 }) ?? balances.first else {
            throw UsageError.unavailable
        }
        return UsageReport(meters: [], balance: balance)
    }

    private struct Response: Decodable {
        struct Info: Decodable {
            let currency: String
            let total_balance: String
        }
        let balance_infos: [Info]
    }
}
