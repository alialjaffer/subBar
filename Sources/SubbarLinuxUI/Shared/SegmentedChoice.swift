import CGtk
import GtkKit

@MainActor
public final class SegmentedChoice<Value: Hashable>: Box {
    private let onChange: @MainActor (Value) -> Void
    private var segments: [(value: Value, button: Button)] = []

    public init(options: [(value: Value, label: String)], selection: Value, onChange: @escaping @MainActor (Value) -> Void) {
        self.onChange = onChange
        super.init(.horizontal, spacing: 0)
        css("segmented")
        for option in options {
            let button = Button(option.label) { [weak self] in
                self?.select(option.value)
                self?.onChange(option.value)
            }
            .css("text-12-medium")
            .hexpand()
            .sizeRequest(height: 28)
            segments.append((option.value, button))
            append(button)
        }
        select(selection)
    }

    public func select(_ value: Value) {
        for segment in segments {
            if segment.value == value {
                "selected".withCString { gtk_widget_add_css_class(segment.button.pointer, $0) }
            } else {
                "selected".withCString { gtk_widget_remove_css_class(segment.button.pointer, $0) }
            }
        }
    }
}
