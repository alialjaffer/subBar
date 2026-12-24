import GtkKit

@MainActor
func editorFieldNote(_ text: String, critical: Bool = false) -> Widget {
    Label(text)
        .css("text-10-5", critical ? "critical-text" : "secondary")
        .wrap()
        .xalign(0)
        .hexpand()
}
