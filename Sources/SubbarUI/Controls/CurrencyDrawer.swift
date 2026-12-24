import SubbarCore
import SubbarDesign
import SubbarState
import SwiftUI

struct CurrencyDrawer: View {
    let selection: String?
    var automatic: String?
    let onPick: (String?) -> Void

    @State private var query = ""
    @Environment(CurrencyModel.self) private var currency
    @Environment(\.palette) private var palette

    var body: some View {
        VStack(spacing: 6) {
            TextField("Search currencies", text: $query, prompt: Text("Riyal, euro, USD…")).themedField()
            ScrollView {
                LazyVStack(spacing: 0) {
                    if let automatic, query.isEmpty {
                        row(name: "Automatic", code: automatic, isSelected: selection == nil) { onPick(nil) }
                    }
                    ForEach(codes, id: \.self) { code in
                        row(name: name(of: code), code: code, isSelected: selection == code) { onPick(code) }
                    }
                }
            }
            .frame(height: 158)
        }
        .padding(10)
        .background(palette.card, in: palette.shape(11))
        .overlay(palette.shape(11).strokeBorder(palette.border, lineWidth: 1))
    }

    private func row(name: String, code: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Text(currency.format.symbol(for: code))
                    .themedText(size: 13, weight: .semibold)
                    .frame(width: 38, alignment: .leading)
                Text(name).themedText(size: 12.5).lineLimit(1)
                Spacer()
                Text(code).themedText(size: 11).foregroundStyle(palette.secondaryText)
            }
            .foregroundStyle(isSelected ? palette.accent : palette.text)
            .padding(.horizontal, 6)
            .frame(height: 28)
        }
        .buttonStyle(PressableStyle(scale: 0.98))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var codes: [String] {
        guard query.isEmpty else {
            return Locale.commonISOCurrencyCodes.filter {
                $0.localizedCaseInsensitiveContains(query) || name(of: $0).localizedCaseInsensitiveContains(query)
            }
        }
        let first = [currency.main, "USD", "EUR", "GBP"].reduce(into: [String]()) { codes, code in
            if !codes.contains(code) { codes.append(code) }
        }
        return first + Locale.commonISOCurrencyCodes.filter { !first.contains($0) }
    }

    private func name(of code: String) -> String {
        Locale.current.localizedString(forCurrencyCode: code) ?? code
    }
}

extension MoneyFormat {
    func menuLabel(for code: String) -> String {
        let symbol = symbol(for: code)
        return symbol == code || symbol.isEmpty ? code : "\(symbol) \(code)"
    }
}
