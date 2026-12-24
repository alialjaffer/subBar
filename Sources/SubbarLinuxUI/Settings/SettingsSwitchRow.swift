import GtkKit

@MainActor
final class SettingsSwitchRow: Box {
    private let toggle: Toggle

    init(label: String, isOn: Bool, onChange: @escaping @MainActor (Bool) -> Void) {
        let title = Label(label).css("text-12-5").xalign(0).wrap().hexpand()
        toggle = Toggle(isOn: isOn, onChange: onChange).css("switch").accessibleLabel(label)
        super.init(.horizontal, spacing: 8, children: [title, toggle])
    }

    var isOn: Bool {
        get { toggle.isOn }
        set { toggle.isOn = newValue }
    }
}
