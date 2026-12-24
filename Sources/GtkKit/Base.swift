import CGtk

public enum Alignment {
    case fill
    case start
    case end
    case center
    case baseline
}

public enum SwipePhase {
    case began
    case changed
    case ended
}

public struct KeyModifiers: OptionSet, Sendable {
    public let rawValue: UInt32

    public init(rawValue: UInt32) {
        self.rawValue = rawValue
    }

    public static let shift = KeyModifiers(rawValue: 1 << 0)
    public static let control = KeyModifiers(rawValue: 1 << 2)
    public static let alt = KeyModifiers(rawValue: 1 << 3)
    public static let command = KeyModifiers(rawValue: 1 << 26)
}

@MainActor final class ClosureBox {
    let invoke: @MainActor (UnsafeMutableRawPointer?, UnsafeMutableRawPointer?) -> Void

    init(_ invoke: @escaping @MainActor (UnsafeMutableRawPointer?, UnsafeMutableRawPointer?) -> Void) {
        self.invoke = invoke
    }
}

private func closureMarshal(
    _ closure: UnsafeMutablePointer<GClosure>?,
    _ returnValue: UnsafeMutablePointer<GValue>?,
    _ count: UInt32,
    _ params: UnsafePointer<GValue>?,
    _ hint: UnsafeMutableRawPointer?,
    _ data: UnsafeMutableRawPointer?
) {
    guard let closure, let payload = gtkkit_closure_payload(UnsafeMutableRawPointer(closure)) else { return }
    let box = Unmanaged<ClosureBox>.fromOpaque(payload).takeUnretainedValue()
    let returnAddress = returnValue.map { UInt(bitPattern: $0) }
    let paramsAddress = params.map { UInt(bitPattern: $0) }
    MainActor.assumeIsolated {
        box.invoke(
            returnAddress.flatMap { UnsafeMutableRawPointer(bitPattern: $0) },
            paramsAddress.flatMap { UnsafeMutableRawPointer(bitPattern: $0) }
        )
    }
}

private func closureFinalize(_ data: UnsafeMutableRawPointer?, _ closure: UnsafeMutablePointer<GClosure>?) {
    guard let data else { return }
    Unmanaged<ClosureBox>.fromOpaque(data).release()
}

@MainActor
@discardableResult
func connectClosure(
    _ instance: UnsafeMutableRawPointer,
    _ signal: String,
    _ invoke: @escaping @MainActor (UnsafeMutableRawPointer?, UnsafeMutableRawPointer?) -> Void
) -> UInt {
    let box = ClosureBox(invoke)
    let boxPointer = Unmanaged.passRetained(box).toOpaque()
    let closure = gtkkit_closure_new(boxPointer, closureMarshal)
    gtkkit_closure_on_finalize(closure, boxPointer, closureFinalize)
    return signal.withCString { gtkkit_connect_closure(instance, $0, closure) }
}

private final class KeepBox {
    let object: AnyObject

    init(_ object: AnyObject) {
        self.object = object
    }
}

private func keepFinalize(_ data: UnsafeMutableRawPointer?) {
    guard let data else { return }
    Unmanaged<KeepBox>.fromOpaque(data).release()
}

@MainActor private var keepCounter = 0

@MainActor open class Widget {
    nonisolated(unsafe) public let pointer: UnsafeMutablePointer<GtkWidget>

    public init(_ pointer: UnsafeMutablePointer<GtkWidget>) {
        self.pointer = g_object_ref_sink(pointer)!.assumingMemoryBound(to: GtkWidget.self)
    }

    deinit {
        gtkkit_unref_widget(pointer)
    }

    public final func onSignal(
        _ name: String,
        on object: UnsafeMutableRawPointer? = nil,
        _ handler: @escaping @MainActor () -> Void
    ) {
        connectClosure(object ?? UnsafeMutableRawPointer(pointer), name) { _, _ in
            handler()
        }
    }

    public final func keep(_ object: AnyObject) {
        keepCounter += 1
        let key = "gtkkit.keep.\(keepCounter)"
        let box = KeepBox(object)
        key.withCString { name in
            gtkkit_set_data_full(
                UnsafeMutableRawPointer(pointer),
                name,
                Unmanaged.passRetained(box).toOpaque(),
                keepFinalize
            )
        }
    }

    @discardableResult
    public func css(_ classes: String...) -> Self {
        for className in classes {
            className.withCString { gtk_widget_add_css_class(pointer, $0) }
        }
        return self
    }

    @discardableResult
    public func css(classes: [String]) -> Self {
        for className in classes {
            className.withCString { gtk_widget_add_css_class(pointer, $0) }
        }
        return self
    }

    @discardableResult
    public func margin(_ value: Int) -> Self {
        gtk_widget_set_margin_top(pointer, Int32(value))
        gtk_widget_set_margin_bottom(pointer, Int32(value))
        gtk_widget_set_margin_start(pointer, Int32(value))
        gtk_widget_set_margin_end(pointer, Int32(value))
        return self
    }

    @discardableResult
    public func margin(top: Int = 0, leading: Int = 0, bottom: Int = 0, trailing: Int = 0) -> Self {
        gtk_widget_set_margin_top(pointer, Int32(top))
        gtk_widget_set_margin_start(pointer, Int32(leading))
        gtk_widget_set_margin_bottom(pointer, Int32(bottom))
        gtk_widget_set_margin_end(pointer, Int32(trailing))
        return self
    }

    @discardableResult
    public func expand(horizontal: Bool = true, vertical: Bool = true) -> Self {
        gtk_widget_set_hexpand(pointer, horizontal ? 1 : 0)
        gtk_widget_set_vexpand(pointer, vertical ? 1 : 0)
        return self
    }

    @discardableResult
    public func hexpand(_ enabled: Bool = true) -> Self {
        gtk_widget_set_hexpand(pointer, enabled ? 1 : 0)
        return self
    }

    @discardableResult
    public func vexpand(_ enabled: Bool = true) -> Self {
        gtk_widget_set_vexpand(pointer, enabled ? 1 : 0)
        return self
    }

    @discardableResult
    public func align(horizontal: Alignment? = nil, vertical: Alignment? = nil) -> Self {
        if let horizontal {
            gtk_widget_set_halign(pointer, gtkAlign(horizontal))
        }
        if let vertical {
            gtk_widget_set_valign(pointer, gtkAlign(vertical))
        }
        return self
    }

    @discardableResult
    public func sizeRequest(width: Int = -1, height: Int = -1) -> Self {
        gtk_widget_set_size_request(pointer, Int32(width), Int32(height))
        return self
    }

    @discardableResult
    public func tooltip(_ text: String?) -> Self {
        if let text {
            text.withCString { gtk_widget_set_tooltip_text(pointer, $0) }
        } else {
            gtk_widget_set_tooltip_text(pointer, nil)
        }
        return self
    }

    @discardableResult
    public func visible(_ value: Bool = true) -> Self {
        gtk_widget_set_visible(pointer, value ? 1 : 0)
        return self
    }

    @discardableResult
    public func sensitive(_ enabled: Bool = true) -> Self {
        gtk_widget_set_sensitive(pointer, enabled ? 1 : 0)
        return self
    }

    @discardableResult
    public func opacity(_ value: Double) -> Self {
        gtk_widget_set_opacity(pointer, value)
        return self
    }

    @discardableResult
    public func accessibleLabel(_ label: String) -> Self {
        label.withCString { gtkkit_set_accessible_label(pointer, $0) }
        return self
    }

    @discardableResult
    public func onClick(_ action: @escaping @MainActor () -> Void) -> Self {
        addClick(button: 1, action)
        return self
    }

    @discardableResult
    public func onRightClick(_ action: @escaping @MainActor () -> Void) -> Self {
        addClick(button: 3, action)
        return self
    }

    private func addClick(button: UInt32, _ action: @escaping @MainActor () -> Void) {
        guard let gesture = gtk_gesture_click_new() else { return }
        gtkkit_gesture_set_button(UnsafeMutableRawPointer(gesture), button)
        connectClosure(UnsafeMutableRawPointer(gesture), "pressed") { _, _ in action() }
        gtkkit_add_controller(pointer, UnsafeMutableRawPointer(gesture))
    }

    @discardableResult
    public func onHover(_ action: @escaping @MainActor (Bool) -> Void) -> Self {
        guard let motion = gtk_event_controller_motion_new() else { return self }
        connectClosure(UnsafeMutableRawPointer(motion), "enter") { _, _ in action(true) }
        connectClosure(UnsafeMutableRawPointer(motion), "leave") { _, _ in action(false) }
        gtk_widget_add_controller(pointer, motion)
        return self
    }

    @discardableResult
    public func onScroll(_ action: @escaping @MainActor (Double, Double) -> Void) -> Self {
        guard let scroll = gtk_event_controller_scroll_new(GTK_EVENT_CONTROLLER_SCROLL_BOTH_AXES) else { return self }
        connectClosure(UnsafeMutableRawPointer(scroll), "scroll") { returnValue, params in
            guard let params else { return }
            let dx = gtkkit_param_double(params, 1)
            let dy = gtkkit_param_double(params, 2)
            action(dx, dy)
            if let returnValue {
                gtkkit_return_boolean(returnValue, 1)
            }
        }
        gtk_widget_add_controller(pointer, scroll)
        return self
    }

    @discardableResult
    public func onSwipe(_ action: @escaping @MainActor (Double, Double, SwipePhase) -> Void) -> Self {
        guard let scroll = gtk_event_controller_scroll_new(GTK_EVENT_CONTROLLER_SCROLL_BOTH_AXES) else { return self }
        let session = TwoFingerSession()
        connectClosure(UnsafeMutableRawPointer(scroll), "scroll-begin") { _, _ in
            session.isActive = true
            action(0, 0, .began)
        }
        connectClosure(UnsafeMutableRawPointer(scroll), "scroll") { _, params in
            guard session.isActive, let params else { return }
            action(gtkkit_param_double(params, 1), gtkkit_param_double(params, 2), .changed)
        }
        connectClosure(UnsafeMutableRawPointer(scroll), "scroll-end") { _, _ in
            guard session.isActive else { return }
            session.isActive = false
            action(0, 0, .ended)
        }
        gtkkit_add_controller(pointer, UnsafeMutableRawPointer(scroll))
        return self
    }

    @discardableResult
    public func onAppear(_ action: @escaping @MainActor () -> Void) -> Self {
        onSignal("map", action)
        return self
    }

    @discardableResult
    public func onDisappear(_ action: @escaping @MainActor () -> Void) -> Self {
        onSignal("unmap", action)
        return self
    }

    @discardableResult
    public func onKey(
        _ key: String,
        modifiers: KeyModifiers = [],
        _ action: @escaping @MainActor () -> Bool
    ) -> Self {
        var bindings: KeyBindings
        if let existing = "gtkkit.keys".withCString({ gtkkit_get_data(UnsafeMutableRawPointer(pointer), $0) }) {
            bindings = Unmanaged<KeyBindings>.fromOpaque(existing).takeUnretainedValue()
        } else {
            bindings = KeyBindings()
            let boxPointer = Unmanaged.passRetained(bindings).toOpaque()
            "gtkkit.keys".withCString {
                gtkkit_set_data_full(UnsafeMutableRawPointer(pointer), $0, boxPointer, keyFinalize)
            }
            guard let controller = gtk_event_controller_key_new() else { return self }
            connectClosure(UnsafeMutableRawPointer(controller), "key-pressed") { returnValue, params in
                guard let params else { return }
                let keyval = gtkkit_param_uint(params, 1)
                let state = gtkkit_param_flags(params, 3)
                if bindings.handle(keyval: keyval, state: state) {
                    if let returnValue {
                        gtkkit_return_boolean(returnValue, 1)
                    }
                }
            }
            gtk_widget_add_controller(pointer, controller)
        }
        let keyval = key.withCString { gdk_keyval_from_name($0) }
        bindings.add(keyval: keyval, modifiers: modifiers, action: action)
        return self
    }

    @discardableResult
    public func onEscape(_ action: @escaping @MainActor () -> Bool) -> Self {
        onKey("Escape", action)
    }
}

final class KeyBindings {
    struct Binding {
        let keyval: UInt32
        let modifiers: KeyModifiers
        let action: @MainActor () -> Bool
    }

    var bindings: [Binding] = []

    @MainActor func add(keyval: UInt32, modifiers: KeyModifiers, action: @escaping @MainActor () -> Bool) {
        bindings.append(Binding(keyval: keyval, modifiers: modifiers, action: action))
    }

    @MainActor func handle(keyval: UInt32, state: UInt32) -> Bool {
        let relevant = state & (0x0F | (1 << 26))
        for binding in bindings where binding.keyval == keyval {
            if relevant == binding.modifiers.rawValue {
                return binding.action()
            }
        }
        return false
    }
}

private func keyFinalize(_ data: UnsafeMutableRawPointer?) {
    guard let data else { return }
    Unmanaged<KeyBindings>.fromOpaque(data).release()
}

func gtkAlign(_ alignment: Alignment) -> GtkAlign {
    switch alignment {
    case .fill: return GTK_ALIGN_FILL
    case .start: return GTK_ALIGN_START
    case .end: return GTK_ALIGN_END
    case .center: return GTK_ALIGN_CENTER
    case .baseline: return GTK_ALIGN_BASELINE_FILL
    }
}
