import GtkKit

@MainActor
public final class ToggleRow: Box {
    private let toggle: Toggle

    public init(label: String, isOn: Bool, onChange: @escaping @MainActor (Bool) -> Void) {
        let toggle = Toggle(isOn: isOn, onChange: onChange).css("switch").accessibleLabel(label)
        self.toggle = toggle
        super.init(.horizontal, spacing: 8, children: [
            Label(label).css("text-12-5").wrap().maxCharacters(12).xalign(0).hexpand(), toggle.align(vertical: .center),
        ])
    }

    public var isOn: Bool {
        get { toggle.isOn }
        set { toggle.isOn = newValue }
    }
}
