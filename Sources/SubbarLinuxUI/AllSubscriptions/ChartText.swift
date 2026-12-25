import CGtk
import GtkKit

@MainActor
enum ChartText {
    static func draw(
        _ text: String, in cr: Cairo, family: String, points: Double, semibold: Bool,
        centerX: Double, top: Double, color: RGBA
    ) {
        guard !text.isEmpty, let layout = pango_cairo_create_layout(cr.context) else { return }
        if let options = cairo_font_options_create() {
            cairo_font_options_set_antialias(options, CAIRO_ANTIALIAS_GRAY)
            pango_cairo_context_set_font_options(pango_layout_get_context(layout), options)
            cairo_font_options_destroy(options)
        }
        let description = pango_font_description_new()
        family.withCString { pango_font_description_set_family(description, $0) }
        pango_font_description_set_absolute_size(description, points * Double(PANGO_SCALE))
        pango_font_description_set_weight(description, semibold ? PANGO_WEIGHT_SEMIBOLD : PANGO_WEIGHT_NORMAL)
        pango_layout_set_font_description(layout, description)
        text.withCString { pango_layout_set_text(layout, $0, -1) }
        var width: Int32 = 0
        var height: Int32 = 0
        pango_layout_get_pixel_size(layout, &width, &height)
        cr.setColor(color)
        cr.move(toX: centerX - Double(width) / 2, y: top)
        pango_cairo_show_layout(cr.context, layout)
        pango_font_description_free(description)
        g_object_unref(UnsafeMutableRawPointer(layout))
    }

    static func family(_ name: String) -> String {
        name == "System" ? "Sans" : name
    }
}
