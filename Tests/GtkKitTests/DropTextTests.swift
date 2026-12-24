import CGtk
import Foundation
import Testing
@testable import GtkKit

@Suite struct DropTextTests {
    @Test @MainActor func textDropReadsTheStringInsideTheBoxedValue() {
        gtk_init()
        var received: [String] = []
        let target = Label("drop").dropTarget(accept: { received.append($0) })
        let controllers = gtk_widget_observe_controllers(target.pointer)!
        let dropController = g_list_model_get_item(controllers, 0)!
        let signal = g_signal_lookup("drop", g_type_from_name("GtkDropTarget"))

        var text = GValue()
        g_value_init(&text, g_type_from_name("gchararray"))
        g_value_set_string(&text, "payload")
        var boxed = GValue()
        g_value_init(&boxed, g_type_from_name("GValue"))
        g_value_set_boxed(&boxed, &text)
        var instance = GValue()
        g_value_init(&instance, g_type_from_name("GtkDropTarget"))
        g_value_set_object(&instance, dropController)
        var x = GValue()
        g_value_init(&x, g_type_from_name("gdouble"))
        g_value_set_double(&x, 0)
        var y = GValue()
        g_value_init(&y, g_type_from_name("gdouble"))
        g_value_set_double(&y, 0)
        var result = GValue()
        g_value_init(&result, g_type_from_name("gboolean"))

        var params = [instance, boxed, x, y]
        params.withUnsafeMutableBufferPointer { buffer in
            g_signal_emitv(buffer.baseAddress, signal, 0, &result)
        }
        #expect(received == ["payload"])
        #expect(g_value_get_boolean(&result) != 0)
        g_value_unset(&instance)
        g_value_unset(&boxed)
        g_value_unset(&text)
        g_value_unset(&result)
    }
}
