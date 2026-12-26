import Foundation
import SubbarCore
import Testing

@testable import SubbarState

@Test func currencyCodesStartWithMainAndFeaturedCurrencies() {
    let codes = CurrencyOptions.codes(main: "SAR", query: "")
    #expect(Array(codes.prefix(4)) == ["SAR", "USD", "EUR", "GBP"])
    #expect(Set(codes).count == codes.count)
    #expect(codes.count == Locale.commonISOCurrencyCodes.count)
}

@Test func currencyCodesRepeatFeaturedOnceWhenMainIsFeatured() {
    let codes = CurrencyOptions.codes(main: "USD", query: "")
    #expect(Array(codes.prefix(3)) == ["USD", "EUR", "GBP"])
}

@Test func currencyCodesFilterByCodeOrName() {
    let byCode = CurrencyOptions.codes(main: "USD", query: "jpy")
    #expect(byCode == ["JPY"])
    let byName = CurrencyOptions.codes(main: "USD", query: "euro")
    #expect(byName.contains("EUR"))
    #expect(byName.allSatisfy { $0.localizedCaseInsensitiveContains("euro") || CurrencyOptions.name(of: $0).localizedCaseInsensitiveContains("euro") })
}

@Test func currencyNameFallsBackToCode() {
    #expect(CurrencyOptions.name(of: "USD", locale: Locale(identifier: "en_US")) == "US Dollar")
    #expect(CurrencyOptions.name(of: "XXXNOPE") == "XXXNOPE")
}

@Test func menuLabelShowsSymbolAndCode() {
    let format = MoneyFormat(main: "USD", locale: Locale(identifier: "en_US"))
    #expect(format.menuLabel(for: "USD") == "$ USD")
    #expect(["SR SAR", "\u{20C1} SAR"].contains(format.menuLabel(for: "SAR")))
}
