import AppKit
import SwiftUI

extension View {
    func onRightClick(perform action: @escaping () -> Void) -> some View {
        background(RightClickCatcher(action: action))
    }
}

private struct RightClickCatcher: NSViewRepresentable {
    let action: () -> Void

    func makeNSView(context: Context) -> CatcherView { CatcherView() }

    func updateNSView(_ view: CatcherView, context: Context) {
        view.action = action
    }

    static func dismantleNSView(_ view: CatcherView, coordinator: ()) {
        view.stop()
    }

    final class CatcherView: NSView {
        var action: (() -> Void)?
        private var monitor: Any?

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            stop()
            guard window != nil else { return }
            monitor = NSEvent.addLocalMonitorForEvents(matching: [.rightMouseDown, .leftMouseDown]) { [weak self] event in
                MainActor.assumeIsolated { self?.handle(event) ?? false } ? nil : event
            }
        }

        func stop() {
            if let monitor { NSEvent.removeMonitor(monitor) }
            monitor = nil
        }

        private func handle(_ event: NSEvent) -> Bool {
            let isRightClick = event.type == .rightMouseDown || event.modifierFlags.contains(.control)
            guard isRightClick, event.window === window,
                  bounds.contains(convert(event.locationInWindow, from: nil))
            else { return false }
            action?()
            return true
        }
    }
}
