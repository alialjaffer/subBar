import GtkKit
import SubbarState

@MainActor
final class SettingsUpdateSection: Box {
    init(updates: UpdateModel, version: String, showsWhenAvailable: Bool) {
        let body = Live { updateBody(updates) }
        super.init(.vertical, spacing: 10, children: [
            body,
            Label("Version \(version)").css("text-11", "secondary").xalign(0.5),
        ])
        bind { [weak self] _ in
            self?.visible(updates.isAvailable == showsWhenAvailable)
        }
    }
}
