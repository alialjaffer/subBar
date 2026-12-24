import SubbarCore
import SubbarDesign
import SwiftUI

struct UsageAccountFields: View {
    let account: UsageAccount
    let isNew: Bool
    @Binding var location: String
    @Binding var apiKey: String

    @Environment(\.palette) private var palette

    var body: some View {
        switch account.provider.profile.access {
        case .apiKey:
            LabeledContent("API key") {
                SecureField("API key", text: $apiKey, prompt: Text(isNew ? "Paste your key" : "Saved. Paste to replace."))
                    .themedField()
            }
            profileNote
        case .tool(let name):
            locationField(label: "\(name) location")
            if account.locationExists { profileNote }
        case .folder:
            locationField(label: "Tool folder")
            if account.locationExists { ClaudeConnectionRow(location: account.location) }
        }
    }

    @ViewBuilder
    private var profileNote: some View {
        if let text = account.provider.profile.note { note(text) }
    }

    @ViewBuilder
    private func locationField(label: String) -> some View {
        let standard = account.defaultLocation ?? ""
        LabeledContent(label) {
            TextField("Location", text: $location, prompt: Text(standard))
                .themedField()
                .help("Leave empty to use \(standard)")
        }
        if !account.locationExists {
            note("\(account.provider.profile.service) was not found at this location.", color: palette.critical)
        }
    }

    private func note(_ text: String, color: Color? = nil) -> some View {
        Text(text)
            .font(.system(size: 10.5))
            .foregroundStyle(color ?? palette.secondaryText)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}
