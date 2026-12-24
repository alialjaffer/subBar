import SubbarCore
import SwiftUI

struct UsageAccountFields: View {
    let account: UsageAccount
    let isNew: Bool
    @Binding var location: String
    @Binding var apiKey: String

    var body: some View {
        switch account.provider.profile.access {
        case .apiKey:
            LabeledContent("API key") {
                SecureField("API key", text: $apiKey, prompt: Text(isNew ? "Paste your key" : "Saved. Paste to replace."))
            }
            note(account.provider.profile.explanation)
        case .tool(let name):
            locationField(label: "\(name) location")
            if account.locationExists { note(account.provider.profile.explanation) }
        case .folder:
            locationField(label: "Tool folder")
            if account.locationExists { ClaudeConnectionRow(location: account.location) }
        }
    }

    @ViewBuilder
    private func locationField(label: String) -> some View {
        let standard = account.defaultLocation ?? ""
        LabeledContent(label) {
            TextField("Location", text: $location, prompt: Text(standard))
                .help("Leave empty to use \(standard)")
        }
        if !account.locationExists {
            note("\(account.provider.profile.service) was not found at this location.", style: .red)
        }
    }

    private func note(_ text: String, style: Color = .secondary) -> some View {
        Text(text)
            .font(.system(size: 10.5))
            .foregroundStyle(style)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}
