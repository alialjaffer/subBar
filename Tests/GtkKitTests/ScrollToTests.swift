import CGtk
import Foundation
import Testing
@testable import GtkKit

@Suite struct ScrollToTests {
    @Test @MainActor func scrollToCentersTheTargetInTheViewport() {
        gtk_init()
        let labels = (0..<40).map { Label("Item \($0)").sizeRequest(width: 60, height: 20) }
        let row = Box(.horizontal, spacing: 0, children: labels)
        let area = ScrollArea(row, horizontal: true).sizeRequest(width: 200, height: 60)
        gtk_widget_allocate(area.pointer, 200, 60, -1, nil)
        area.scrollTo(labels[30])
        let scrolled = OpaquePointer(area.pointer)
        let value = gtk_adjustment_get_value(gtk_scrolled_window_get_hadjustment(scrolled))
        #expect(abs(value - 1730) < 2)
    }
}
