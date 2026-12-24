import AppKit
import UniformTypeIdentifiers

@MainActor
enum FilePanels {
    static func open(_ type: UTType, message: String, then use: @escaping (URL) -> Void) {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [type]
        panel.message = message
        show(panel, then: use)
    }

    static func save(_ type: UTType, name: String, then use: @escaping (URL) -> Void) {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [type]
        panel.nameFieldStringValue = name
        show(panel, then: use)
    }

    private static func show(_ panel: NSSavePanel, then use: @escaping (URL) -> Void) {
        NSApplication.shared.activate()
        panel.begin { response in
            if response == .OK, let file = panel.url { use(file) }
        }
    }
}
