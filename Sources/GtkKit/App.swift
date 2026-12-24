import CGtk

@MainActor
public final class Application {
    private let pointer: UnsafeMutablePointer<GtkApplication>
    private var activateHandler: (@MainActor () -> Void)?

    public init(id: String) {
        pointer = id.withCString { gtk_application_new($0, G_APPLICATION_DEFAULT_FLAGS) }!
        connectClosure(UnsafeMutableRawPointer(pointer), "activate") { [weak self] _, _ in
            self?.activateHandler?()
        }
    }

    deinit {
        g_object_unref(pointer)
    }

    public func onActivate(_ handler: @escaping @MainActor () -> Void) {
        activateHandler = handler
    }

    @discardableResult
    public func run() -> Int32 {
        Loop.install()
        return g_application_run(UnsafeMutablePointer<GApplication>(pointer), 0, nil)
    }

    public func hold() {
        g_application_hold(UnsafeMutablePointer<GApplication>(pointer))
    }

    public func release() {
        g_application_release(UnsafeMutablePointer<GApplication>(pointer))
    }

    public func quit() {
        g_application_quit(UnsafeMutablePointer<GApplication>(pointer))
    }
}

@MainActor
public final class Window: Widget {
    public init(title: String = "") {
        super.init(gtk_window_new()!)
        title.withCString { gtk_window_set_title(unsafePointer, $0) }
        gtk_window_set_hide_on_close(unsafePointer, 1)
        onSignal("notify::is-active") { [weak self] in
            guard let self else { return }
            self.focusHandler?(gtk_window_is_active(self.unsafePointer) != 0)
        }
        onSignal("map") { [weak self] in
            self?.visibilityHandler?(true)
        }
        onSignal("unmap") { [weak self] in
            self?.visibilityHandler?(false)
        }
    }

    private var unsafePointer: UnsafeMutablePointer<GtkWindow> {
        unsafeBitCast(pointer, to: UnsafeMutablePointer<GtkWindow>.self)
    }

    private var focusHandler: (@MainActor (Bool) -> Void)?
    private var visibilityHandler: (@MainActor (Bool) -> Void)?

    @discardableResult
    public func content(_ child: Widget) -> Self {
        gtk_window_set_child(unsafePointer, child.pointer)
        return self
    }

    @discardableResult
    public func title(_ title: String) -> Self {
        title.withCString { gtk_window_set_title(unsafePointer, $0) }
        return self
    }

    @discardableResult
    public func defaultSize(width: Int, height: Int) -> Self {
        gtk_window_set_default_size(unsafePointer, Int32(width), Int32(height))
        return self
    }

    @discardableResult
    public func resizable(_ value: Bool = true) -> Self {
        gtk_window_set_resizable(unsafePointer, value ? 1 : 0)
        return self
    }

    @discardableResult
    public func decorated(_ value: Bool = true) -> Self {
        gtk_window_set_decorated(unsafePointer, value ? 1 : 0)
        return self
    }

    @discardableResult
    public func hideOnClose(_ value: Bool = true) -> Self {
        gtk_window_set_hide_on_close(unsafePointer, value ? 1 : 0)
        return self
    }

    @discardableResult
    public func onFocusChange(_ handler: @escaping @MainActor (Bool) -> Void) -> Self {
        focusHandler = handler
        return self
    }

    @discardableResult
    public func onEscape(_ handler: @escaping @MainActor () -> Bool) -> Self {
        onKey("Escape", handler)
    }

    @discardableResult
    public func onVisibility(_ handler: @escaping @MainActor (Bool) -> Void) -> Self {
        visibilityHandler = handler
        return self
    }

    public func present() {
        gtk_window_present(unsafePointer)
    }

    public func hide() {
        gtk_widget_set_visible(pointer, 0)
    }

    public func close() {
        gtk_window_close(unsafePointer)
    }
}
