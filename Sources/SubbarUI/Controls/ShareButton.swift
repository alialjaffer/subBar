import AppKit
import SwiftUI

struct ShareButton: View {
    let label: String
    let file: () -> URL?
    let onSave: () -> Void

    @State private var menu = ShareMenu()

    var body: some View {
        Button(label) {
            if let file = file() { menu.show(file, onSave: onSave) }
        }
        .background(ShareAnchor(menu: menu))
    }
}

@MainActor
private final class ShareMenu: NSObject, @preconcurrency NSSharingServicePickerDelegate {
    let anchor = NSView()

    private var picker: NSSharingServicePicker?
    private var onSave: () -> Void = {}

    func show(_ file: URL, onSave: @escaping () -> Void) {
        self.onSave = onSave
        let picker = NSSharingServicePicker(items: [file])
        picker.delegate = self
        self.picker = picker
        picker.show(relativeTo: anchor.bounds, of: anchor, preferredEdge: .maxY)
    }

    func sharingServicePicker(
        _ picker: NSSharingServicePicker, sharingServicesForItems items: [Any],
        proposedSharingServices proposed: [NSSharingService]
    ) -> [NSSharingService] {
        let image = NSImage(systemSymbolName: "square.and.arrow.down", accessibilityDescription: nil) ?? NSImage()
        let save = NSSharingService(title: "Save as File…", image: image, alternateImage: nil) { [weak self] in
            MainActor.assumeIsolated { self?.onSave() }
        }
        return proposed + [save]
    }
}

private struct ShareAnchor: NSViewRepresentable {
    let menu: ShareMenu

    func makeNSView(context: Context) -> NSView { menu.anchor }
    func updateNSView(_ view: NSView, context: Context) {}
}
