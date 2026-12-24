import SubbarCore
import SubbarDesign
import SwiftUI

struct SignInFields: View {
    let account: UsageAccount
    @Binding var signIn: String

    @State private var signIns: [SignIn]?
    @Environment(\.palette) private var palette

    var body: some View {
        switch account.provider.profile.signIns {
        case .one: EmptyView()
        case .listed: list.task(id: account.location) { signIns = try? await account.signIns() }
        case .folders(let variable, let standard): folder(variable, standard)
        }
    }

    @ViewBuilder
    private var list: some View {
        VStack(alignment: .leading, spacing: 14) {
            if let signIns, signIns.count > 1 || !signIn.isEmpty {
                LabeledContent("Account") {
                    ChipFlow {
                        Chip(label: "Active account", isSelected: signIn.isEmpty) { signIn = "" }
                        ForEach(signIns) { item in
                            Chip(label: item.label, isSelected: signIn == item.id) { signIn = item.id }
                        }
                    }
                }
                if !signIn.isEmpty, !signIns.contains(where: { $0.id == signIn }) {
                    FieldNote(
                        "This account is no longer in \(account.provider.profile.service). Choose another one.",
                        color: palette.critical)
                }
            }
        }
    }

    @ViewBuilder
    private func folder(_ variable: String, _ standard: String) -> some View {
        LabeledContent("Account folder") {
            TextField("Account folder", text: $signIn, prompt: Text(standard))
                .themedField()
                .help("For a second account, enter the folder that you use as \(variable)")
        }
        if !account.signInFolderExists {
            FieldNote("This folder does not exist.", color: palette.critical)
        }
    }
}
