import CGtk

@MainActor
public final class Application {
    nonisolated(unsafe) let pointer: UnsafeMutablePointer<GtkApplication>
    private var activateHandler: (@MainActor () -> Void)?
    private var windows: [Window] = []

    public init(id: String) {
        pointer = id.withCString { gtk_application_new($0, GApplicationFlags(rawValue: 0)) }!
        connectClosure(UnsafeMutableRawPointer(pointer), "activate") { [weak self] _, _ in
            self?.activateHandler?()
        }
        installOpenPanelAction()
    }

    deinit {
        gtkkit_unref_widget(pointer)
    }

    var appPointer: UnsafeMutablePointer<GApplication> {
        UnsafeMutableRawPointer(pointer).assumingMemoryBound(to: GApplication.self)
    }

    public func onActivate(_ handler: @escaping @MainActor () -> Void) {
        activateHandler = handler
    }

    public func add(_ window: Window) {
        windows.append(window)
        gtk_application_add_window(pointer, window.gtkWindow)
        window.onDestroy = { [weak self, weak window] in
            self?.windows.removeAll { $0 === window }
        }
    }

    @discardableResult
    public func run() -> Int32 {
        Loop.install()
        return g_application_run(appPointer, 0, nil)
    }

    public func hold() {
        g_application_hold(appPointer)
    }

    public func release() {
        g_application_release(appPointer)
    }

    public func quit() {
        g_application_quit(appPointer)
    }

    public func isRunningElsewhere() -> Bool {
        g_application_register(appPointer, nil, nil) != 0 && g_application_get_is_remote(appPointer) != 0
    }
}

@MainActor
public final class Window: Widget {
    public init(title: String = "") {
        super.init(gtk_window_new()!)
        title.withCString { gtk_window_set_title(gtkWindow, $0) }
        gtk_window_set_hide_on_close(gtkWindow, 1)
        onSignal("notify::is-active") { [weak self] in
            guard let self else { return }
            self.focusHandler?(gtk_window_is_active(self.gtkWindow) != 0)
        }
        onSignal("map") { [weak self] in
            self?.visibilityHandler?(true)
        }
        onSignal("unmap") { [weak self] in
            self?.visibilityHandler?(false)
        }
    }

    var gtkWindow: UnsafeMutablePointer<GtkWindow> {
        UnsafeMutableRawPointer(pointer).assumingMemoryBound(to: GtkWindow.self)
    }

    private var focusHandler: (@MainActor (Bool) -> Void)?
    private var visibilityHandler: (@MainActor (Bool) -> Void)?
    var onDestroy: (@MainActor () -> Void)?

    @discardableResult
    public func content(_ child: Widget) -> Self {
        if let old = gtk_window_get_child(gtkWindow) {
            disownChild(old, from: pointer)
        }
        adopt(child)
        gtk_window_set_child(gtkWindow, child.pointer)
        return self
    }

    @discardableResult
    public func title(_ title: String) -> Self {
        title.withCString { gtk_window_set_title(gtkWindow, $0) }
        return self
    }

    @discardableResult
    public func defaultSize(width: Int, height: Int) -> Self {
        gtk_window_set_default_size(gtkWindow, Int32(width), Int32(height))
        return self
    }

    @discardableResult
    public func resizable(_ value: Bool = true) -> Self {
        gtk_window_set_resizable(gtkWindow, value ? 1 : 0)
        return self
    }

    @discardableResult
    public func decorated(_ value: Bool = true) -> Self {
        gtk_window_set_decorated(gtkWindow, value ? 1 : 0)
        return self
    }

    @discardableResult
    public func hideOnClose(_ value: Bool = true) -> Self {
        gtk_window_set_hide_on_close(gtkWindow, value ? 1 : 0)
        return self
    }

    @discardableResult
    public func onFocusChange(_ handler: @escaping @MainActor (Bool) -> Void) -> Self {
        focusHandler = handler
        return self
    }

    @discardableResult
    public func onVisibility(_ handler: @escaping @MainActor (Bool) -> Void) -> Self {
        visibilityHandler = handler
        return self
    }

    public func present() {
        gtk_window_present(gtkWindow)
    }

    public func hide() {
        gtk_widget_set_visible(pointer, 0)
    }

    public func close() {
        gtk_window_close(gtkWindow)
    }

    public func destroy() {
        let callback = onDestroy
        onDestroy = nil
        gtk_window_destroy(gtkWindow)
        callback?()
    }
}
