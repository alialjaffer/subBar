import AppKit
import SubbarCore
import SwiftUI

extension View {
    func onSwipe(perform action: @escaping (SwipeTracker.Direction) -> Void) -> some View {
        background(SwipeCatcher(action: action))
    }
}

private struct SwipeCatcher: NSViewRepresentable {
    let action: (SwipeTracker.Direction) -> Void

    func makeNSView(context: Context) -> CatcherView { CatcherView() }

    func updateNSView(_ view: CatcherView, context: Context) {
        view.action = action
    }

    static func dismantleNSView(_ view: CatcherView, coordinator: ()) {
        view.stop()
    }

    final class CatcherView: NSView {
        var action: ((SwipeTracker.Direction) -> Void)?
        private var tracker = SwipeTracker()
        private var ignoresGesture = false
        private var monitor: Any?

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            stop()
            guard window != nil else { return }
            monitor = NSEvent.addLocalMonitorForEvents(matching: .scrollWheel) { [weak self] event in
                MainActor.assumeIsolated { self?.handle(event) ?? false } ? nil : event
            }
        }

        func stop() {
            if let monitor { NSEvent.removeMonitor(monitor) }
            monitor = nil
        }

        private func handle(_ event: NSEvent) -> Bool {
            guard event.window === window else { return false }
            if event.phase == .began {
                tracker.begin()
                ignoresGesture = isOverSidewaysScroller(event)
            }
            guard !ignoresGesture, event.phase == .began || event.phase == .changed else {
                return !ignoresGesture && !event.momentumPhase.isEmpty && tracker.isHorizontal
            }
            let natural = event.isDirectionInvertedFromDevice ? 1.0 : -1.0
            if let direction = tracker.move(x: event.scrollingDeltaX * natural, y: event.scrollingDeltaY * natural) {
                action?(direction)
            }
            return tracker.isHorizontal
        }

        private func isOverSidewaysScroller(_ event: NSEvent) -> Bool {
            var view = window?.contentView?.hitTest(event.locationInWindow)
            while let current = view {
                if let scroller = current as? NSScrollView, let document = scroller.documentView,
                   document.frame.width > scroller.contentSize.width + 1 {
                    return true
                }
                view = current.superview
            }
            return false
        }
    }
}
