import CGtk

@MainActor
enum LinkOpener {
    static func open(_ address: String) {
        let launcher = gtk_uri_launcher_new(address)
        gtk_uri_launcher_launch(launcher, nil, nil, nil, nil)
        g_object_unref(UnsafeMutableRawPointer(launcher))
    }
}
