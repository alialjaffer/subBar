import SubbarCore
import SwiftUI

struct UsageAccountFields: View {
    let account: UsageAccount
    @Binding var location: String

    var body: some View {
        LabeledContent(account.provider.locationLabel) {
            TextField("Location", text: $location, prompt: Text(account.defaultLocation))
                .help("Leave empty to use \(account.defaultLocation)")
        }
        if !account.locationExists {
            note("Nothing was found at this location.", style: .red)
        } else if account.provider == .claude {
            ClaudeConnectionRow(location: account.location)
        } else {
            note(account.provider.explanation, style: .secondary)
        }
    }

    private func note(_ text: String, style: Color) -> some View {
        Text(text)
            .font(.system(size: 10.5))
            .foregroundStyle(style)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}
