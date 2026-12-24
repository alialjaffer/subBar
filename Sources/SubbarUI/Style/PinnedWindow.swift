import AppKit
import SwiftUI

struct PinnedWindow: NSViewRepresentable {
    let restingWidth: CGFloat

    func makeNSView(context: Context) -> PinView { PinView(restingWidth: restingWidth) }

    func updateNSView(_ view: PinView, context: Context) {}

    final class PinView: NSView {
        private let restingWidth: CGFloat
        private var rightEdge: CGFloat?

        init(restingWidth: CGFloat) {
            self.restingWidth = restingWidth
            super.init(frame: .zero)
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) { nil }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            NotificationCenter.default.removeObserver(self)
            guard let window else { return }
            for name in [NSWindow.didResizeNotification, NSWindow.didMoveNotification, NSWindow.didBecomeKeyNotification] {
                NotificationCenter.default.addObserver(self, selector: #selector(windowChanged), name: name, object: window)
            }
            windowChanged()
        }

        @objc private func windowChanged() {
            guard let window else { return }
            if window.frame.width <= restingWidth + 1 {
                rightEdge = window.frame.maxX
                return
            }
            guard let rightEdge, abs(window.frame.maxX - rightEdge) > 0.5 else { return }
            let left = max(rightEdge - window.frame.width, window.screen?.visibleFrame.minX ?? 0)
            guard abs(window.frame.minX - left) > 0.5 else { return }
            window.setFrameOrigin(NSPoint(x: left, y: window.frame.minY))
        }
    }
}
