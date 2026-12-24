import CGtk

@MainActor
final class FlagBox {
    var value = false
}

@MainActor
private func editableRead(_ editable: OpaquePointer) -> String {
    guard let text = gtk_editable_get_text(editable) else { return "" }
    return String(cString: text)
}

@MainActor
private func editableWrite(_ editable: OpaquePointer, _ value: String, preserveCursor: Bool) {
    if editableRead(editable) == value { return }
    var position = Int(gtk_editable_get_position(editable))
    value.withCString { gtk_editable_set_text(editable, $0) }
    if preserveCursor && position >= 0 {
        if position > value.count {
            position = value.count
        }
        gtk_editable_set_position(editable, Int32(position))
    }
}

@MainActor
private func configureEntry(
    _ pointer: UnsafeMutablePointer<GtkWidget>,
    placeholder: String,
    secure: Bool
) -> OpaquePointer {
    let entry = UnsafeMutableRawPointer(pointer).assumingMemoryBound(to: GtkEntry.self)
    if !placeholder.isEmpty {
        placeholder.withCString { gtk_entry_set_placeholder_text(entry, $0) }
    }
    if secure {
        gtk_entry_set_visibility(entry, 0)
    }
    return OpaquePointer(pointer)
}

@MainActor
private func attachEntryBinding(
    _ owner: Widget,
    pointer: UnsafeMutablePointer<GtkWidget>,
    editable: OpaquePointer,
    get: (@MainActor () -> String)?,
    set: (@MainActor (String) -> Void)?
) {
    guard let get, let set else { return }
    let sync = FlagBox()
    connectClosure(UnsafeMutableRawPointer(pointer), "changed") { _, _ in
        guard !sync.value else { return }
        set(editableRead(editable))
    }
    owner.bind { _ in
        let value = get()
        sync.value = true
        editableWrite(editable, value, preserveCursor: true)
        sync.value = false
    }
}

@MainActor
public final class Entry: Widget {
    public init(_ text: String = "", placeholder: String = "") {
        let raw = gtk_entry_new()!
        let editable = configureEntry(raw, placeholder: placeholder, secure: false)
        super.init(raw)
        editableWrite(editable, text, preserveCursor: false)
    }

    public init(
        placeholder: String = "",
        get: @escaping @MainActor () -> String,
        set: @escaping @MainActor (String) -> Void
    ) {
        let raw = gtk_entry_new()!
        let editable = configureEntry(raw, placeholder: placeholder, secure: false)
        super.init(raw)
        attachEntryBinding(self, pointer: raw, editable: editable, get: get, set: set)
    }

    public convenience init(
        get: @escaping @MainActor () -> String,
        set: @escaping @MainActor (String) -> Void,
        placeholder: String = ""
    ) {
        self.init(placeholder: placeholder, get: get, set: set)
    }

    private var editable: OpaquePointer {
        OpaquePointer(pointer)
    }

    public var text: String {
        get { editableRead(editable) }
        set { editableWrite(editable, newValue, preserveCursor: true) }
    }

    @discardableResult
    public func placeholder(_ text: String) -> Self {
        let entry = UnsafeMutableRawPointer(pointer).assumingMemoryBound(to: GtkEntry.self)
        text.withCString { gtk_entry_set_placeholder_text(entry, $0) }
        return self
    }

    @discardableResult
    public func onChange(_ action: @escaping @MainActor (String) -> Void) -> Self {
        let editable = editable
        connectClosure(UnsafeMutableRawPointer(pointer), "changed") { _, _ in
            action(editableRead(editable))
        }
        return self
    }

    @discardableResult
    public func onSubmit(_ action: @escaping @MainActor (String) -> Void) -> Self {
        let editable = editable
        connectClosure(UnsafeMutableRawPointer(pointer), "activate") { _, _ in
            action(editableRead(editable))
        }
        return self
    }

    @discardableResult
    public func text(_ value: String) -> Self {
        editableWrite(editable, value, preserveCursor: true)
        return self
    }

    public func focus() {
        gtk_widget_grab_focus(pointer)
    }
}

@MainActor
public final class SecureEntry: Widget {
    public init(_ text: String = "", placeholder: String = "") {
        let raw = gtk_entry_new()!
        let editable = configureEntry(raw, placeholder: placeholder, secure: true)
        super.init(raw)
        editableWrite(editable, text, preserveCursor: false)
    }

    public init(
        placeholder: String = "",
        get: @escaping @MainActor () -> String,
        set: @escaping @MainActor (String) -> Void
    ) {
        let raw = gtk_entry_new()!
        let editable = configureEntry(raw, placeholder: placeholder, secure: true)
        super.init(raw)
        attachEntryBinding(self, pointer: raw, editable: editable, get: get, set: set)
    }

    public convenience init(
        get: @escaping @MainActor () -> String,
        set: @escaping @MainActor (String) -> Void,
        placeholder: String = ""
    ) {
        self.init(placeholder: placeholder, get: get, set: set)
    }

    private var editable: OpaquePointer {
        OpaquePointer(pointer)
    }

    public var text: String {
        get { editableRead(editable) }
        set { editableWrite(editable, newValue, preserveCursor: true) }
    }

    @discardableResult
    public func placeholder(_ text: String) -> Self {
        let entry = UnsafeMutableRawPointer(pointer).assumingMemoryBound(to: GtkEntry.self)
        text.withCString { gtk_entry_set_placeholder_text(entry, $0) }
        return self
    }

    @discardableResult
    public func onChange(_ action: @escaping @MainActor (String) -> Void) -> Self {
        let editable = editable
        connectClosure(UnsafeMutableRawPointer(pointer), "changed") { _, _ in
            action(editableRead(editable))
        }
        return self
    }

    @discardableResult
    public func onSubmit(_ action: @escaping @MainActor (String) -> Void) -> Self {
        let editable = editable
        connectClosure(UnsafeMutableRawPointer(pointer), "activate") { _, _ in
            action(editableRead(editable))
        }
        return self
    }

    @discardableResult
    public func text(_ value: String) -> Self {
        editableWrite(editable, value, preserveCursor: true)
        return self
    }

    public func focus() {
        gtk_widget_grab_focus(pointer)
    }
}

@MainActor
public final class TextArea: Widget {
    public init(_ text: String = "", editable: Bool = true) {
        super.init(gtk_text_view_new()!)
        gtk_text_view_set_wrap_mode(textView, GTK_WRAP_WORD_CHAR)
        gtk_text_view_set_editable(textView, editable ? 1 : 0)
        setText(text)
    }

    private var textView: UnsafeMutablePointer<GtkTextView> {
        UnsafeMutableRawPointer(pointer).assumingMemoryBound(to: GtkTextView.self)
    }

    private var buffer: UnsafeMutablePointer<GtkTextBuffer> {
        gtk_text_view_get_buffer(textView)!
    }

    public var text: String {
        get {
            guard let raw = gtkkit_text_view_get_text(textView) else { return "" }
            let value = String(cString: raw)
            g_free(raw)
            return value
        }
        set {
            setText(newValue)
        }
    }

    public func setText(_ value: String) {
        value.withCString { gtkkit_text_view_set_text(textView, $0) }
    }

    @discardableResult
    public func text(_ value: String) -> Self {
        setText(value)
        return self
    }

    @discardableResult
    public func onChange(_ action: @escaping @MainActor (String) -> Void) -> Self {
        let textView = textView
        connectClosure(UnsafeMutableRawPointer(buffer), "changed") { _, _ in
            guard let raw = gtkkit_text_view_get_text(textView) else {
                action("")
                return
            }
            let value = String(cString: raw)
            g_free(raw)
            action(value)
        }
        return self
    }

    @discardableResult
    public func editable(_ value: Bool = true) -> Self {
        gtk_text_view_set_editable(textView, value ? 1 : 0)
        return self
    }
}

@MainActor
public final class Toggle: Widget {
    private let sync = FlagBox()

    public init(isOn: Bool = false, onChange: (@MainActor (Bool) -> Void)? = nil) {
        super.init(gtk_switch_new()!)
        gtk_switch_set_active(switcher, isOn ? 1 : 0)
        if let onChange {
            self.onChange(onChange)
        }
    }

    private var switcher: OpaquePointer {
        OpaquePointer(pointer)
    }

    public var isOn: Bool {
        get { gtk_switch_get_active(switcher) != 0 }
        set {
            sync.value = true
            gtk_switch_set_active(switcher, newValue ? 1 : 0)
            sync.value = false
        }
    }

    @discardableResult
    public func onChange(_ action: @escaping @MainActor (Bool) -> Void) -> Self {
        let sync = sync
        let switcher = switcher
        connectClosure(UnsafeMutableRawPointer(pointer), "notify::active") { _, _ in
            guard !sync.value else { return }
            action(gtk_switch_get_active(switcher) != 0)
        }
        return self
    }

    @discardableResult
    public func isOn(_ value: Bool) -> Self {
        isOn = value
        return self
    }
}

@MainActor
public final class Slider: Widget {
    private let sync = FlagBox()

    public init(
        value: Double = 0,
        min: Double = 0,
        max: Double = 1,
        step: Double = 0.1,
        onChange: (@MainActor (Double) -> Void)? = nil
    ) {
        let adjustment = gtk_adjustment_new(value, min, max, step, step * 10, 0)!
        super.init(gtk_scale_new(GTK_ORIENTATION_HORIZONTAL, adjustment)!)
        if let onChange {
            self.onChange(onChange)
        }
    }

    private var range: UnsafeMutablePointer<GtkRange> {
        UnsafeMutableRawPointer(pointer).assumingMemoryBound(to: GtkRange.self)
    }

    public var value: Double {
        get { gtk_range_get_value(range) }
        set {
            sync.value = true
            if let adjustment = gtk_range_get_adjustment(range) {
                gtk_adjustment_set_value(adjustment, newValue)
            }
            sync.value = false
        }
    }

    @discardableResult
    public func value(_ newValue: Double) -> Self {
        value = newValue
        return self
    }

    @discardableResult
    public func onChange(_ action: @escaping @MainActor (Double) -> Void) -> Self {
        let sync = sync
        let range = range
        connectClosure(UnsafeMutableRawPointer(pointer), "value-changed") { _, _ in
            guard !sync.value else { return }
            action(gtk_range_get_value(range))
        }
        return self
    }

    @discardableResult
    public func range(min: Double, max: Double) -> Self {
        if let adjustment = gtk_range_get_adjustment(range) {
            gtk_adjustment_set_lower(adjustment, min)
            gtk_adjustment_set_upper(adjustment, max)
        }
        return self
    }
}
