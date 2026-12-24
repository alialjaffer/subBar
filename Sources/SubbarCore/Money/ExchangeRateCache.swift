import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

public protocol ExchangeRateSource: Sendable {
    func ratesPerDollar() async throws -> [String: Decimal]
}

public struct FrankfurterClient: ExchangeRateSource {
    private static let endpoint = URL(string: "https://api.frankfurter.dev/v2/rates?base=USD")!

    private let session: URLSession

    public init(session: URLSession = .shared) {
        self.session = session
    }

    public func ratesPerDollar() async throws -> [String: Decimal] {
        let (data, response) = try await session.data(from: Self.endpoint)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        return try Self.rates(from: data)
    }

    static func rates(from data: Data) throws -> [String: Decimal] {
        let quotes = try JSONDecoder().decode([Quote].self, from: data)
        return Dictionary(quotes.map { ($0.quote, $0.rate) }) { first, _ in first }
    }

    private struct Quote: Decodable {
        let quote: String
        let rate: Decimal
    }
}

public actor ExchangeRateCache {
    private static let lifetime: TimeInterval = 24 * 60 * 60

    private let file: URL
    private let source: any ExchangeRateSource
    private var loaded: ExchangeRates?

    public init(
        file: URL = .subbarSupport.appending(path: "exchange-rates.json"),
        source: any ExchangeRateSource = FrankfurterClient()
    ) {
        self.file = file
        self.source = source
    }

    public func rates(now: Date = .now) async -> ExchangeRates? {
        let saved = loaded ?? readFile()
        loaded = saved
        if let saved, now.timeIntervalSince(saved.fetchedAt) < Self.lifetime { return saved }
        guard let latest = try? await source.ratesPerDollar(), !latest.isEmpty else { return saved }
        let rates = ExchangeRates(fetchedAt: now, perDollar: latest)
        loaded = rates
        writeFile(rates)
        return rates
    }

    private func readFile() -> ExchangeRates? {
        guard let data = try? Data(contentsOf: file) else { return nil }
        return try? JSONDecoder().decode(ExchangeRates.self, from: data)
    }

    private func writeFile(_ rates: ExchangeRates) {
        try? FileManager.default.createDirectory(
            at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? JSONEncoder().encode(rates).write(to: file, options: .atomic)
    }
}
