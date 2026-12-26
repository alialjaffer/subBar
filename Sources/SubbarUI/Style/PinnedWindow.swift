import AppKit
import SwiftUI

struct PinnedWindow: NSViewRepresentable {
    let restingWidth: CGFloat

    func makeNSView(context: Context) -> PinView { PinView(restingWidth: restingWidth) }

    func updateNSView(_ view: PinView, context: Context) {}

    final class PinView: NSView {
        private static let settlingTime: TimeInterval = 0.05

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

        override func setFrameSize(_ newSize: NSSize) {
            super.setFrameSize(newSize)
            fitWhenSettled()
        }

        private func fitWhenSettled() {
            NSObject.cancelPreviousPerformRequests(withTarget: self, selector: #selector(fitWindow), object: nil)
            guard window != nil else { return }
            perform(#selector(fitWindow), with: nil, afterDelay: Self.settlingTime, inModes: [.common])
        }

        @objc private func fitWindow() {
            guard let window, let content = window.contentView, bounds.width >= restingWidth, bounds.height > 0,
                  content.frame.width - bounds.width > 1 || content.frame.height - bounds.height > 1
            else { return }
            let old = window.frame
            let size = window.frameRect(forContentRect: NSRect(origin: .zero, size: bounds.size)).size
            let right = rightEdge ?? old.maxX
            window.setFrame(
                NSRect(x: right - size.width, y: old.maxY - size.height, width: size.width, height: size.height),
                display: true)
        }

        @objc private func windowChanged() {
            guard let window else { return }
            fitWhenSettled()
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
