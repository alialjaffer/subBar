import CGtk
import Foundation

private func popoverPointer(_ widget: UnsafeMutablePointer<GtkWidget>) -> UnsafeMutablePointer<GtkPopover> {
    UnsafeMutableRawPointer(widget).assumingMemoryBound(to: GtkPopover.self)
}

private func menuButtonPointer(_ widget: UnsafeMutablePointer<GtkWidget>) -> OpaquePointer {
    OpaquePointer(widget)
}

private func calendarPointer(_ widget: UnsafeMutablePointer<GtkWidget>) -> OpaquePointer {
    OpaquePointer(widget)
}

private func labelPointer(_ widget: UnsafeMutablePointer<GtkWidget>) -> OpaquePointer {
    OpaquePointer(widget)
}

final class InputBox<Value> {
    let value: Value

    init(_ value: Value) {
        self.value = value
    }
}

func inputCStrings<T>(_ strings: [String], _ body: (UnsafePointer<UnsafePointer<CChar>?>) -> T) -> T {
    let pointers = strings.map { strdup($0) } + [nil]
    defer { pointers.forEach { pointer in if let pointer { free(pointer) } } }
    return pointers.withUnsafeBufferPointer { buffer in
        let raw = UnsafeRawPointer(buffer.baseAddress!).assumingMemoryBound(to: UnsafePointer<CChar>?.self)
        return body(raw)
    }
}

@MainActor
open class Dropdown: Widget {
    private var handler: ((Int) -> Void)?

    public init(_ options: [String], selected: Int = 0, onChange: ((Int) -> Void)? = nil) {
        let pointer: UnsafeMutablePointer<GtkWidget> = inputCStrings(options) { strings in
            gtk_drop_down_new_from_strings(strings)!
        }
        self.handler = onChange
        super.init(pointer)
        if selected >= 0 && selected < options.count {
            gtk_drop_down_set_selected(OpaquePointer(pointer), UInt32(selected))
        }
        let box = InputBox<@MainActor (Int) -> Void> { [weak self] value in
            self?.handler?(value)
        }
        keep(box)
        let callback: @convention(c) (UnsafeMutableRawPointer?, UnsafeMutableRawPointer?, UnsafeMutableRawPointer?) -> Void = { object, _, data in
            MainActor.assumeIsolated {
                guard let object, let data else { return }
                let value = gtk_drop_down_get_selected(OpaquePointer(object))
                let selected = value == UInt32.max ? -1 : Int(value)
                Unmanaged<InputBox<@MainActor (Int) -> Void>>.fromOpaque(data).takeUnretainedValue().value(selected)
            }
        }
        g_signal_connect_data(UnsafeMutableRawPointer(pointer), "notify::selected", unsafeBitCast(callback, to: GCallback.self), Unmanaged.passUnretained(box).toOpaque(), nil, GConnectFlags(0))
    }

    public var selected: Int {
        get {
            let value = gtk_drop_down_get_selected(OpaquePointer(pointer))
            return value == UInt32.max ? -1 : Int(value)
        }
        set {
            let dropDown = pointer
            if newValue < 0 {
                gtk_drop_down_set_selected(OpaquePointer(dropDown), UInt32.max)
            } else {
                gtk_drop_down_set_selected(OpaquePointer(dropDown), UInt32(newValue))
            }
        }
    }

    @discardableResult
    public func onChange(_ handler: @escaping @MainActor (Int) -> Void) -> Self {
        self.handler = handler
        return self
    }
}

@MainActor
open class Popover: Widget {
    private var childWidget: Widget?

    public init(content: Widget) {
        let pointer = gtk_popover_new()!
        childWidget = content
        super.init(pointer)
        keep(content)
        gtk_popover_set_child(popoverPointer(pointer), content.pointer)
    }

    @discardableResult
    public func show() -> Self {
        gtk_popover_popup(popoverPointer(pointer))
        return self
    }

    @discardableResult
    public func hide() -> Self {
        gtk_popover_popdown(popoverPointer(pointer))
        return self
    }

    @discardableResult
    public func onClosed(_ handler: @escaping @MainActor () -> Void) -> Self {
        let box = InputBox<@MainActor () -> Void>(handler)
        keep(box)
        let callback: @convention(c) (UnsafeMutableRawPointer?, UnsafeMutableRawPointer?) -> Void = { _, data in
            MainActor.assumeIsolated {
                guard let data else { return }
                Unmanaged<InputBox<@MainActor () -> Void>>.fromOpaque(data).takeUnretainedValue().value()
            }
        }
        g_signal_connect_data(UnsafeMutableRawPointer(pointer), "closed", unsafeBitCast(callback, to: GCallback.self), Unmanaged.passUnretained(box).toOpaque(), nil, GConnectFlags(0))
        return self
    }
}

@MainActor
open class MenuButton: Widget {
    public let popover: Popover

    public init(label: String? = nil, icon: String? = nil, content: Widget) {
        let pointer = gtk_menu_button_new()!
        popover = Popover(content: content)
        super.init(pointer)
        keep(popover)
        if let label, !label.isEmpty {
            gtk_menu_button_set_label(menuButtonPointer(pointer), label)
        } else if let icon, !icon.isEmpty {
            gtk_menu_button_set_icon_name(menuButtonPointer(pointer), icon)
        }
        gtk_menu_button_set_popover(menuButtonPointer(pointer), popover.pointer)
    }
}

@MainActor
open class DateField: Widget {
    private let calendar: UnsafeMutablePointer<GtkWidget>
    private let label: UnsafeMutablePointer<GtkWidget>
    private var handler: ((Date) -> Void)?
    private var components: DateComponents
    private var syncing = false

    public init(_ date: Date = Date(), onChange: ((Date) -> Void)? = nil) {
        let calendarPointer = gtk_calendar_new()!
        let labelPointer = gtk_label_new("")!
        let popover = gtk_popover_new()!
        let button = gtk_menu_button_new()!
        calendar = calendarPointer
        label = labelPointer
        handler = onChange
        components = Calendar.current.dateComponents([.year, .month, .day], from: date)
        super.init(button)
        gtk_popover_set_child(popoverPointer(popover), calendarPointer)
        gtk_menu_button_set_child(menuButtonPointer(button), labelPointer)
        gtk_menu_button_set_popover(menuButtonPointer(button), popover)
        gtk_calendar_set_day(OpaquePointer(calendarPointer), Int32(components.day ?? 1))
        gtk_calendar_set_month(OpaquePointer(calendarPointer), Int32((components.month ?? 1) - 1))
        gtk_calendar_set_year(OpaquePointer(calendarPointer), Int32(components.year ?? 2000))
        updateLabel()
        let box = InputBox<@MainActor () -> Void> { [weak self] in self?.dayChanged() }
        keep(box)
        let callback: @convention(c) (UnsafeMutableRawPointer?, UnsafeMutableRawPointer?) -> Void = { _, data in
            MainActor.assumeIsolated {
                guard let data else { return }
                Unmanaged<InputBox<@MainActor () -> Void>>.fromOpaque(data).takeUnretainedValue().value()
            }
        }
        g_signal_connect_data(UnsafeMutableRawPointer(calendarPointer), "day-selected", unsafeBitCast(callback, to: GCallback.self), Unmanaged.passUnretained(box).toOpaque(), nil, GConnectFlags(0))
    }

    public var date: Date {
        get {
            var calendarComponents = DateComponents()
            calendarComponents.year = components.year
            calendarComponents.month = components.month
            calendarComponents.day = components.day
            return Calendar.current.date(from: calendarComponents) ?? Date()
        }
        set {
            let next = Calendar.current.dateComponents([.year, .month, .day], from: newValue)
            components = next
            syncing = true
            let cal = calendar
            gtk_calendar_set_year(calendarPointer(cal), Int32(next.year ?? 2000))
            gtk_calendar_set_month(calendarPointer(cal), Int32((next.month ?? 1) - 1))
            gtk_calendar_set_day(calendarPointer(cal), Int32(next.day ?? 1))
            syncing = false
            updateLabel()
        }
    }

    @discardableResult
    public func onChange(_ handler: @escaping @MainActor (Date) -> Void) -> Self {
        self.handler = handler
        return self
    }

    private func dayChanged() {
        guard !syncing else { return }
        let cal = calendar
        let year = gtk_calendar_get_year(calendarPointer(cal))
        let month = gtk_calendar_get_month(calendarPointer(cal)) + 1
        let day = gtk_calendar_get_day(calendarPointer(cal))
        components = DateComponents(year: Int(year), month: Int(month), day: Int(day))
        updateLabel()
        handler?(date)
    }

    private func updateLabel() {
        let year = components.year ?? 2000
        let month = components.month ?? 1
        let day = components.day ?? 1
        let text = String(format: "%04d-%02d-%02d", year, month, day)
        gtk_label_set_text(labelPointer(label), text)
    }
}
