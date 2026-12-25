import CGtk
import Foundation
import GtkKit
import SubbarLinuxStyle

@MainActor
public enum ActivatableRowStyle {
    private static var provider: UnsafeMutablePointer<GtkCssProvider>?

    public static func install(_ palette: LinuxPalette) {
        guard let display = gdk_display_get_default() else { return }
        if let provider {
            gtk_style_context_remove_provider_for_display(display, styleProvider(provider))
            g_object_unref(UnsafeMutableRawPointer(provider))
        }
        guard let fresh = gtk_css_provider_new() else { return }
        let radius = String(format: "%.2fpx", palette.corner(10))
        let css = """
        button.activatable-row {
            padding: 0;
            min-height: 0;
            min-width: 0;
            border: none;
            border-radius: \(radius);
            background-color: transparent;
            background-image: none;
            box-shadow: none;
        }
        """
        css.withCString { gtk_css_provider_load_from_string(fresh, $0) }
        gtk_style_context_add_provider_for_display(display, styleProvider(fresh), 800)
        provider = fresh
    }

    private static func styleProvider(_ provider: UnsafeMutablePointer<GtkCssProvider>) -> OpaquePointer {
        OpaquePointer(provider)
    }
}
