import CGtk
import Foundation

@MainActor public enum Styles {
    private static var provider: UnsafeMutablePointer<GtkCssProvider>?
    private static var darkHandler: ((Bool) -> Void)?
    private static var observed = false
    private static var darkBox: InputBox<@MainActor () -> Void>?

    @MainActor
    public static func load(css: String) {
        guard let display = gdk_display_get_default() else { return }
        if let provider {
            gtk_style_context_remove_provider_for_display(display, OpaquePointer(provider))
            g_object_unref(provider)
        }
        let next = gtk_css_provider_new()!
        gtk_css_provider_load_from_string(next, css)
        gtk_style_context_add_provider_for_display(display, OpaquePointer(next), 600)
        provider = next
    }

    @MainActor
    public static var prefersDark: Bool {
        guard let settings = gtk_settings_get_default() else { return false }
        let object = unsafeBitCast(settings, to: UnsafeMutablePointer<GObject>.self)
        var prefer = GValue()
        g_value_init(&prefer, g_type_from_name("gboolean"))
        g_object_get_property(object, "gtk-application-prefer-dark-theme", &prefer)
        let preferred = g_value_get_boolean(&prefer) != 0
        g_value_unset(&prefer)
        if preferred { return true }
        var theme = GValue()
        g_value_init(&theme, g_type_from_name("gchararray"))
        g_object_get_property(object, "gtk-theme-name", &theme)
        let name = g_value_get_string(&theme).map { String(cString: $0) } ?? ""
        g_value_unset(&theme)
        return name.lowercased().contains("dark")
    }

    @MainActor
    public static func onDarkChange(_ handler: @escaping @MainActor (Bool) -> Void) {
        darkHandler = handler
        guard !observed, let settings = gtk_settings_get_default() else { return }
        observed = true
        let box = InputBox<@MainActor () -> Void> {
            darkHandler?(prefersDark)
        }
        darkBox = box
        let callback: @convention(c) (UnsafeMutableRawPointer?, UnsafeMutableRawPointer?, UnsafeMutableRawPointer?) -> Void = { _, _, data in
            MainActor.assumeIsolated {
                guard let data else { return }
                Unmanaged<InputBox<@MainActor () -> Void>>.fromOpaque(data).takeUnretainedValue().value()
            }
        }
        let data = Unmanaged.passUnretained(box).toOpaque()
        let function = unsafeBitCast(callback, to: GCallback.self)
        let object = UnsafeMutableRawPointer(settings)
        g_signal_connect_data(object, "notify::gtk-application-prefer-dark-theme", function, data, nil, GConnectFlags(0))
        g_signal_connect_data(object, "notify::gtk-theme-name", function, data, nil, GConnectFlags(0))
    }
}
