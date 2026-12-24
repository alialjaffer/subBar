import CGtk
import Foundation
import Testing
@testable import GtkKit

@MainActor private func pumpScrollTests(seconds: Double) {
    let deadline = Date().addingTimeInterval(seconds)
    while Date() < deadline {
        while g_main_context_pending(nil) != 0 {
            _ = g_main_context_iteration(nil, 0)
        }
        Thread.sleep(forTimeInterval: 0.005)
    }
}

@Suite struct ScrollToTests {
    @Test @MainActor func scrollToCentersTheTargetInTheViewport() {
        gtk_init()
        let labels = (0..<40).map { Label("Item \($0)").sizeRequest(width: 60, height: 20) }
        let row = Box(.horizontal, spacing: 0, children: labels)
        let area = ScrollArea(row, horizontal: true).sizeRequest(width: 200, height: 60)
        let window = Window(title: "scroll").defaultSize(width: 200, height: 60).content(area)
        window.present()
        pumpScrollTests(seconds: 0.5)
        area.scrollTo(labels[30])
        pumpScrollTests(seconds: 0.3)
        let scrolled = OpaquePointer(area.pointer)
        let value = gtk_adjustment_get_value(gtk_scrolled_window_get_hadjustment(scrolled))
        #expect(abs(value - 1730) < 2)
    }
}
