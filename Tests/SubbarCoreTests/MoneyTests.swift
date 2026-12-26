import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
import Testing
@testable import SubbarCore

private actor RateLog {
    private(set) var calls = 0
    func record() { calls += 1 }
}

private struct FakeRates: ExchangeRateSource {
    let log = RateLog()
    let fails: Bool

    func ratesPerDollar() async throws -> [String: Decimal] {
        await log.record()
        if fails { throw URLError(.notConnectedToInternet) }
        return ["SAR": Decimal(string: "3.75")!, "EUR": Decimal(string: "0.5")!]
    }
}

@Suite struct MoneyTests {
    private let english = Locale(identifier: "en_US")

    private func item(_ price: Decimal, _ currency: String) -> Subscription {
        Subscription(
            name: "A", price: price, currency: currency, cycle: .monthly,
            firstCharge: CalendarDay(year: 2027, month: 1, day: 1))
    }

    @Test func longAmountsHaveAShortForm() {
        let format = MoneyFormat(main: "USD", locale: english)
        #expect(format.short(Decimal(string: "1234567.89")!, in: "USD") == "$1.2M")
        #expect(format.short(Decimal(string: "99999.5")!, in: "USD") == format.string(Decimal(string: "99999.5")!, in: "USD"))
        #expect(format.short(-250_000, in: "USD") == "$-250K")
        #expect(format.short(3_000_000_000, in: "USD") == "$3B")
    }

    @Test func totalsUseTheMainCurrencyAndCountMissingRates() {
        let rates = ExchangeRates(fetchedAt: .now, perDollar: ["SAR": Decimal(string: "3.75")!, "EUR": Decimal(string: "0.5")!])
        let charges = [item(10, "USD"), item(2, "EUR"), item(5, "SAR"), item(1, "XYZ")]
            .charges(in: CalendarMonth(year: 2027, month: 1))
        let total = charges.total(using: CurrencyConverter(main: "SAR", rates: rates))
        #expect(total == ChargeTotal(amount: Decimal(string: "57.5")!, unconvertedCount: 1))
        let offline = charges.total(using: CurrencyConverter(main: "SAR", rates: nil))
        #expect(offline == ChargeTotal(amount: 5, unconvertedCount: 3))
    }

    @Test func ratesAreFetchedOnceADayAndKeptWhenOffline() async throws {
        let file = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString + "/rates.json")
        defer { try? FileManager.default.removeItem(at: file.deletingLastPathComponent()) }
        let source = FakeRates(fails: false)
        let start = Date(timeIntervalSince1970: 1_000_000)
        let first = await ExchangeRateCache(file: file, source: source).rates(now: start)
        #expect(first != nil)
        let reopened = ExchangeRateCache(file: file, source: source)
        #expect(await reopened.rates(now: start + 3600) == first)
        #expect(await source.log.calls == 1)
        _ = await reopened.rates(now: start + 90_000)
        #expect(await source.log.calls == 2)
        let offline = ExchangeRateCache(file: file, source: FakeRates(fails: true))
        #expect(await offline.rates(now: start + 900_000)?.fetchedAt == start + 90_000)
    }

    @Test func decodesFrankfurterQuotes() throws {
        let json = #"[{"date":"2026-12-24","base":"USD","quote":"SAR","rate":3.75}]"#
        #expect(try FrankfurterClient.rates(from: Data(json.utf8)) == ["SAR": Decimal(string: "3.75")!])
    }

    @Test func staleLabelAppearsOnlyWhenRatesAreNotFresh() {
        let fetchedAt = CalendarDay(year: 2026, month: 12, day: 20).date(timeZone: .gmt)
        let rates = ExchangeRates(fetchedAt: fetchedAt, perDollar: ["SAR": Decimal(string: "3.75")!])
        let expected = CalendarDay(year: 2026, month: 12, day: 20).mediumLabel
        #expect(rates.staleLabel(at: fetchedAt, timeZone: .gmt) == nil)
        #expect(rates.staleLabel(at: fetchedAt + 86_399, timeZone: .gmt) == nil)
        #expect(rates.staleLabel(at: fetchedAt + 86_400, timeZone: .gmt) == expected)
        #expect(rates.staleLabel(at: fetchedAt - 1, timeZone: .gmt) == expected)
    }

    @Test func timeZoneDecidesTheCurrencyBeforeTheLocale() {
        let table = "#code\tcoordinates\tTZ\nSA\t+2438+04643\tAsia/Riyadh\nGB\t+513030-0000731\tEurope/London\tnote\n"
        func detect(_ zone: String) -> String {
            HomeCurrency.detect(timeZone: TimeZone(identifier: zone)!, locale: english, zoneTable: table)
        }
        #expect(detect("Asia/Riyadh") == "SAR")
        #expect(detect("Europe/London") == "GBP")
        #expect(detect("GMT") == "USD")
    }

    @Test func symbolsReplaceCodesAndStayDistinct() {
        let riyal = MoneyFormat(main: "SAR", locale: english)
        #expect(["SR\u{A0}12.00", "\u{200E}\u{20C1}\u{A0}12.00"].contains(riyal.string(12, in: "SAR")))
        #expect(riyal.string(12, in: "USD") == "$12.00")
        #expect(riyal.symbol(for: "EUR") == "€")
        let canadian = MoneyFormat(main: "CAD", locale: english)
        #expect(canadian.string(12, in: "CAD") == "$12.00")
        #expect(canadian.string(12, in: "USD") == "USD\u{A0}12.00")
    }
}
