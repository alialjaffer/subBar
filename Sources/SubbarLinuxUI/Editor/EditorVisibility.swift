import GtkKit

@MainActor
func editorVisibility(_ widget: Widget, when isVisible: @escaping @MainActor () -> Bool) -> Widget {
    widget.bind { w in
        _ = w.visible(isVisible())
    }
}
