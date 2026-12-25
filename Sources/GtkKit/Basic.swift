import CGtk

public enum Orientation {
    case vertical
    case horizontal
}

public enum EllipsizeMode {
    case none
    case start
    case middle
    case end
}

@MainActor
open class Box: Widget {
    public init(_ orientation: Orientation = .vertical, spacing: Int = 0, children: [Widget] = []) {
        let gtkOrientation = orientation == .vertical ? GTK_ORIENTATION_VERTICAL : GTK_ORIENTATION_HORIZONTAL
        super.init(gtk_box_new(gtkOrientation, Int32(spacing))!)
        for child in children {
            append(child)
        }
    }

    private var boxPointer: UnsafeMutablePointer<GtkBox> {
        UnsafeMutableRawPointer(pointer).assumingMemoryBound(to: GtkBox.self)
    }

    @discardableResult
    public func append(_ child: Widget) -> Self {
        adopt(child)
        gtk_box_append(boxPointer, child.pointer)
        return self
    }

    @discardableResult
    public func prepend(_ child: Widget) -> Self {
        adopt(child)
        gtk_box_prepend(boxPointer, child.pointer)
        return self
    }

    @discardableResult
    public func spacing(_ value: Int) -> Self {
        gtk_box_set_spacing(boxPointer, Int32(value))
        return self
    }

    @discardableResult
    public func homogeneous(_ value: Bool = true) -> Self {
        gtk_box_set_homogeneous(boxPointer, value ? 1 : 0)
        return self
    }

    public func removeAll() {
        while let child = gtk_widget_get_first_child(pointer) {
            disownChild(child, from: pointer)
            gtk_box_remove(boxPointer, child)
        }
    }
}

@MainActor
public final class Label: Widget {
    public init(_ text: String = "") {
        super.init(gtk_label_new(nil)!)
        setText(text)
    }

    private var labelPointer: OpaquePointer {
        OpaquePointer(pointer)
    }

    public var text: String {
        get {
            guard let value = gtk_label_get_text(labelPointer) else { return "" }
            return String(cString: value)
        }
        set {
            setText(newValue)
        }
    }

    public func setText(_ value: String) {
        value.withCString { gtk_label_set_text(labelPointer, $0) }
    }

    @discardableResult
    public func text(_ value: String) -> Self {
        setText(value)
        return self
    }

    @discardableResult
    public func markup(_ value: String) -> Self {
        value.withCString { gtk_label_set_markup(labelPointer, $0) }
        return self
    }

    @discardableResult
    public func wrap(_ value: Bool = true) -> Self {
        gtk_label_set_wrap(labelPointer, value ? 1 : 0)
        return self
    }

    @discardableResult
    public func maxCharacters(_ count: Int) -> Self {
        gtk_label_set_max_width_chars(labelPointer, Int32(count))
        return self
    }

    @discardableResult
    public func ellipsize(_ mode: EllipsizeMode) -> Self {
        let value: PangoEllipsizeMode
        switch mode {
        case .none: value = PANGO_ELLIPSIZE_NONE
        case .start: value = PANGO_ELLIPSIZE_START
        case .middle: value = PANGO_ELLIPSIZE_MIDDLE
        case .end: value = PANGO_ELLIPSIZE_END
        }
        gtk_label_set_ellipsize(labelPointer, value)
        return self
    }

    @discardableResult
    public func xalign(_ value: Float) -> Self {
        gtk_label_set_xalign(labelPointer, value)
        return self
    }

    @discardableResult
    public func lines(_ value: Int) -> Self {
        gtk_label_set_lines(labelPointer, Int32(value))
        return self
    }

    @discardableResult
    public func selectable(_ value: Bool = true) -> Self {
        gtk_label_set_selectable(labelPointer, value ? 1 : 0)
        return self
    }
}

@MainActor
public final class Button: Widget {
    public init(_ label: String = "", onClick: (@MainActor () -> Void)? = nil) {
        super.init(gtk_button_new()!)
        if !label.isEmpty {
            label.withCString { gtk_button_set_label(buttonPointer, $0) }
        }
        if let onClick {
            self.onClick(onClick)
        }
    }

    public init(child: Widget, onClick: (@MainActor () -> Void)? = nil) {
        super.init(gtk_button_new()!)
        adopt(child)
        gtk_button_set_child(buttonPointer, child.pointer)
        if let onClick {
            self.onClick(onClick)
        }
    }

    private var buttonPointer: UnsafeMutablePointer<GtkButton> {
        UnsafeMutableRawPointer(pointer).assumingMemoryBound(to: GtkButton.self)
    }

    @discardableResult
    public override func onClick(_ action: @escaping @MainActor () -> Void) -> Self {
        onSignal("clicked", action)
        return self
    }

    @discardableResult
    public func title(_ text: String) -> Self {
        text.withCString { gtk_button_set_label(buttonPointer, $0) }
        return self
    }

    @discardableResult
    public func child(_ child: Widget) -> Self {
        if let old = gtk_button_get_child(buttonPointer) {
            disownChild(old, from: pointer)
        }
        adopt(child)
        gtk_button_set_child(buttonPointer, child.pointer)
        return self
    }
}

@MainActor
public final class Icon: Widget {
    public init(_ name: String, pixelSize: Int = 16) {
        super.init(gtk_image_new_from_icon_name(nil)!)
        setName(name)
        setPixelSize(pixelSize)
    }

    private var imagePointer: OpaquePointer {
        OpaquePointer(pointer)
    }

    public func setName(_ name: String) {
        name.withCString { gtk_image_set_from_icon_name(imagePointer, $0) }
    }

    public func setPixelSize(_ size: Int) {
        gtk_image_set_pixel_size(imagePointer, Int32(size))
    }

    @discardableResult
    public func icon(_ name: String, pixelSize: Int? = nil) -> Self {
        setName(name)
        if let pixelSize {
            setPixelSize(pixelSize)
        }
        return self
    }
}

@MainActor
public final class ScrollArea: Widget {
    public init(_ child: Widget, horizontal: Bool = false, maxHeight: Int? = nil) {
        super.init(gtk_scrolled_window_new()!)
        if horizontal {
            gtk_scrolled_window_set_policy(scrolledPointer, GTK_POLICY_AUTOMATIC, GTK_POLICY_NEVER)
        } else {
            gtk_scrolled_window_set_policy(scrolledPointer, GTK_POLICY_NEVER, GTK_POLICY_AUTOMATIC)
        }
        adopt(child)
        gtk_scrolled_window_set_child(scrolledPointer, child.pointer)
        if let maxHeight {
            self.maxHeight(maxHeight)
        }
    }

    private var scrolledPointer: OpaquePointer {
        OpaquePointer(pointer)
    }

    @discardableResult
    public func maxHeight(_ height: Int) -> Self {
        gtk_scrolled_window_set_max_content_height(scrolledPointer, Int32(height))
        gtk_scrolled_window_set_propagate_natural_height(scrolledPointer, 1)
        return self
    }

    @discardableResult
    public func child(_ child: Widget) -> Self {
        if let old = gtk_scrolled_window_get_child(scrolledPointer) {
            disownChild(old, from: pointer)
        }
        adopt(child)
        gtk_scrolled_window_set_child(scrolledPointer, child.pointer)
        return self
    }

    @discardableResult
    public func ignoresContentWidth() -> Self {
        gtk_scrolled_window_set_policy(scrolledPointer, GTK_POLICY_EXTERNAL, GTK_POLICY_AUTOMATIC)
        return self
    }

    public func scrollTo(_ target: Widget) {
        guard let content = gtk_scrolled_window_get_child(scrolledPointer) else { return }
        var origin = graphene_point_t(x: 0, y: 0)
        var mapped = graphene_point_t(x: 0, y: 0)
        guard gtk_widget_compute_point(target.pointer, content, &origin, &mapped) != 0 else { return }
        let width = Double(gtk_widget_get_width(target.pointer))
        let height = Double(gtk_widget_get_height(target.pointer))
        Self.center(gtk_scrolled_window_get_hadjustment(scrolledPointer), at: Double(mapped.x) + width / 2)
        Self.center(gtk_scrolled_window_get_vadjustment(scrolledPointer), at: Double(mapped.y) + height / 2)
    }

    private static func center(_ adjustment: UnsafeMutablePointer<GtkAdjustment>?, at point: Double) {
        guard let adjustment else { return }
        let page = gtk_adjustment_get_page_size(adjustment)
        let lower = gtk_adjustment_get_lower(adjustment)
        let upper = gtk_adjustment_get_upper(adjustment)
        let value = min(max(point - page / 2, lower), max(lower, upper - page))
        gtk_adjustment_set_value(adjustment, value)
    }
}

@MainActor
public final class Spinner: Widget {
    public init() {
        super.init(gtk_spinner_new()!)
    }

    private var spinnerPointer: OpaquePointer {
        OpaquePointer(pointer)
    }

    @discardableResult
    public func spinning(_ value: Bool = true) -> Self {
        gtk_spinner_set_spinning(spinnerPointer, value ? 1 : 0)
        return self
    }

    public func start() {
        gtk_spinner_start(spinnerPointer)
    }

    public func stop() {
        gtk_spinner_stop(spinnerPointer)
    }
}

@MainActor
public final class Overlay: Widget {
    public init(child: Widget? = nil, overlays: [Widget] = []) {
        super.init(gtk_overlay_new()!)
        if let child {
            adopt(child)
            gtk_overlay_set_child(overlayPointer, child.pointer)
        }
        for overlay in overlays {
            adopt(overlay)
            gtk_overlay_add_overlay(overlayPointer, overlay.pointer)
        }
    }

    private var overlayPointer: OpaquePointer {
        OpaquePointer(pointer)
    }

    @discardableResult
    public func child(_ child: Widget) -> Self {
        if let old = gtk_overlay_get_child(overlayPointer) {
            disownChild(old, from: pointer)
        }
        adopt(child)
        gtk_overlay_set_child(overlayPointer, child.pointer)
        return self
    }

    @discardableResult
    public func addOverlay(_ child: Widget) -> Self {
        adopt(child)
        gtk_overlay_add_overlay(overlayPointer, child.pointer)
        return self
    }
}

@MainActor
public final class Grid: Widget {
    public init(columnSpacing: Int = 0, rowSpacing: Int = 0) {
        super.init(gtk_grid_new()!)
        gtk_grid_set_column_spacing(gridPointer, UInt32(columnSpacing))
        gtk_grid_set_row_spacing(gridPointer, UInt32(rowSpacing))
    }

    private var gridPointer: UnsafeMutablePointer<GtkGrid> {
        UnsafeMutableRawPointer(pointer).assumingMemoryBound(to: GtkGrid.self)
    }

    @discardableResult
    public func attach(_ child: Widget, column: Int, row: Int, width: Int = 1, height: Int = 1) -> Self {
        adopt(child)
        gtk_grid_attach(gridPointer, child.pointer, Int32(column), Int32(row), Int32(width), Int32(height))
        return self
    }

    @discardableResult
    public func columnSpacing(_ value: Int) -> Self {
        gtk_grid_set_column_spacing(gridPointer, UInt32(value))
        return self
    }

    @discardableResult
    public func rowSpacing(_ value: Int) -> Self {
        gtk_grid_set_row_spacing(gridPointer, UInt32(value))
        return self
    }

    @discardableResult
    public func columnHomogeneous(_ value: Bool = true) -> Self {
        gtk_grid_set_column_homogeneous(gridPointer, value ? 1 : 0)
        return self
    }

    @discardableResult
    public func rowHomogeneous(_ value: Bool = true) -> Self {
        gtk_grid_set_row_homogeneous(gridPointer, value ? 1 : 0)
        return self
    }
}

@MainActor
public final class FlowBox: Widget {
    public init(
        children: [Widget] = [],
        maxChildrenPerLine: Int = 0,
        homogeneous: Bool = true,
        rowSpacing: Int = 0,
        columnSpacing: Int = 0
    ) {
        super.init(gtk_flow_box_new()!)
        if maxChildrenPerLine > 0 {
            gtk_flow_box_set_max_children_per_line(flowPointer, UInt32(maxChildrenPerLine))
        }
        gtk_flow_box_set_homogeneous(flowPointer, homogeneous ? 1 : 0)
        gtk_flow_box_set_row_spacing(flowPointer, UInt32(rowSpacing))
        gtk_flow_box_set_column_spacing(flowPointer, UInt32(columnSpacing))
        for child in children {
            append(child)
        }
    }

    private var flowPointer: OpaquePointer {
        OpaquePointer(pointer)
    }

    @discardableResult
    public func append(_ child: Widget) -> Self {
        adopt(child)
        gtk_flow_box_append(flowPointer, child.pointer)
        return self
    }

    @discardableResult
    public func removeAll() -> Self {
        while let wrapper = gtk_widget_get_first_child(pointer) {
            let flowChild = UnsafeMutableRawPointer(wrapper).assumingMemoryBound(to: GtkFlowBoxChild.self)
            if let content = gtk_flow_box_child_get_child(flowChild) {
                disownChild(content, from: pointer)
            }
            gtk_flow_box_remove(flowPointer, wrapper)
        }
        return self
    }

    @discardableResult
    public func onSelect(_ action: @escaping @MainActor (Int) -> Void) -> Self {
        gtk_flow_box_set_selection_mode(flowPointer, GTK_SELECTION_SINGLE)
        connectClosure(UnsafeMutableRawPointer(flowPointer), "child-activated") { _, params in
            guard let params, let child = gtkkit_param_object(params, 1) else { return }
            let index = gtk_flow_box_child_get_index(child.assumingMemoryBound(to: GtkFlowBoxChild.self))
            action(Int(index))
        }
        return self
    }

    @discardableResult
    public func maxChildrenPerLine(_ value: Int) -> Self {
        gtk_flow_box_set_max_children_per_line(flowPointer, UInt32(value))
        return self
    }
}
