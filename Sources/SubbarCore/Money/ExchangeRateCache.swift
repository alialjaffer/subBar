import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

public protocol ExchangeRateSource: Sendable {
    func ratesPerDollar() async throws -> [String: Decimal]
}

public struct FrankfurterClient: ExchangeRateSource {
    private static let endpoint = URL(string: "https://api.frankfurter.dev/v2/rates?base=USD")!

    private let http: HTTPClient

    public init() {
        self.init(http: .shared)
    }

    init(http: HTTPClient) {
        self.http = http
    }

    public func ratesPerDollar() async throws -> [String: Decimal] {
        let response = try await http.get(Self.endpoint)
        guard response.status == 200 else { throw URLError(.badServerResponse) }
        return try Self.rates(from: response.data)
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
    private let file: URL
    private let source: any ExchangeRateSource
    private var loaded: ExchangeRates?
    private var fetching: Task<[String: Decimal], Never>?

    public init(
        file: URL = .subbarSupport.appending(path: "exchange-rates.json"),
        source: any ExchangeRateSource = FrankfurterClient()
    ) {
        self.file = file
        self.source = source
    }

    public func saved() -> ExchangeRates? {
        loaded = loaded ?? readFile()
        return loaded
    }

    public func rates(now: Date = .now) async -> ExchangeRates? {
        let saved = saved()
        if let saved, saved.isFresh(at: now) { return saved }
        let latest = await latestRates()
        guard !latest.isEmpty else { return saved }
        let rates = ExchangeRates(fetchedAt: now, perDollar: latest)
        loaded = rates
        writeFile(rates)
        return rates
    }

    private func latestRates() async -> [String: Decimal] {
        if let fetching { return await fetching.value }
        let task = Task { [source] in (try? await source.ratesPerDollar()) ?? [:] }
        fetching = task
        defer { fetching = nil }
        return await task.value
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
