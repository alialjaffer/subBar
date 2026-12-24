import CGtk

public struct RGBA: Equatable, Sendable {
    public var red: Double
    public var green: Double
    public var blue: Double
    public var alpha: Double

    public init(red: Double, green: Double, blue: Double, alpha: Double = 1) {
        self.red = red
        self.green = green
        self.blue = blue
        self.alpha = alpha
    }

    public init(hex: UInt32, alpha: Double = 1) {
        self.red = Double((hex >> 16) & 0xff) / 255
        self.green = Double((hex >> 8) & 0xff) / 255
        self.blue = Double(hex & 0xff) / 255
        self.alpha = alpha
    }

    public static let clear = RGBA(red: 0, green: 0, blue: 0, alpha: 0)
    public static let black = RGBA(red: 0, green: 0, blue: 0)
    public static let white = RGBA(red: 1, green: 1, blue: 1)
}

public struct GradientStop: Equatable, Sendable {
    public var position: Double
    public var color: RGBA

    public init(position: Double, color: RGBA) {
        self.position = position
        self.color = color
    }
}

@MainActor
public final class Cairo {
    public let context: OpaquePointer

    init(context: OpaquePointer) {
        self.context = context
    }

    public func save() {
        cairo_save(context)
    }

    public func restore() {
        cairo_restore(context)
    }

    public func translate(x: Double, y: Double) {
        cairo_translate(context, x, y)
    }

    public func rotate(_ radians: Double) {
        cairo_rotate(context, radians)
    }

    public func scale(x: Double, y: Double) {
        cairo_scale(context, x, y)
    }

    public func move(toX x: Double, y: Double) {
        cairo_move_to(context, x, y)
    }

    public func line(toX x: Double, y: Double) {
        cairo_line_to(context, x, y)
    }

    public func curve(toX x: Double, y: Double, controlX1: Double, controlY1: Double, controlX2: Double, controlY2: Double) {
        cairo_curve_to(context, controlX1, controlY1, controlX2, controlY2, x, y)
    }

    public func rectangle(x: Double, y: Double, width: Double, height: Double) {
        cairo_rectangle(context, x, y, width, height)
    }

    public func roundedRectangle(x: Double, y: Double, width: Double, height: Double, radius: Double) {
        let r = min(radius, min(width, height) / 2)
        cairo_new_sub_path(context)
        cairo_arc(context, x + width - r, y + r, r, -.pi / 2, 0)
        cairo_arc(context, x + width - r, y + height - r, r, 0, .pi / 2)
        cairo_arc(context, x + r, y + height - r, r, .pi / 2, .pi)
        cairo_arc(context, x + r, y + r, r, .pi, 3 * .pi / 2)
        cairo_close_path(context)
    }

    public func arc(centerX: Double, centerY: Double, radius: Double, startAngle: Double, endAngle: Double) {
        cairo_arc(context, centerX, centerY, radius, startAngle, endAngle)
    }

    public func closePath() {
        cairo_close_path(context)
    }

    public func newPath() {
        cairo_new_path(context)
    }

    public var alpha: Double {
        get {
            var value: Double = 1
            cairo_pattern_get_rgba(cairo_get_source(context), nil, nil, nil, &value)
            return value
        }
        set {
            var r: Double = 0
            var g: Double = 0
            var b: Double = 0
            cairo_pattern_get_rgba(cairo_get_source(context), &r, &g, &b, nil)
            cairo_set_source_rgba(context, r, g, b, newValue)
        }
    }

    public func setColor(_ color: RGBA) {
        cairo_set_source_rgba(context, color.red, color.green, color.blue, color.alpha)
    }

    public func fill(color: RGBA, preserve: Bool = false) {
        setColor(color)
        if preserve {
            cairo_fill_preserve(context)
        } else {
            cairo_fill(context)
        }
    }

    public func stroke(color: RGBA, width: Double = 1, cap: LineCap = .round, preserve: Bool = false) {
        setColor(color)
        cairo_set_line_width(context, width)
        cairo_set_line_cap(context, cap.cairo)
        if preserve {
            cairo_stroke_preserve(context)
        } else {
            cairo_stroke(context)
        }
    }

    public func fillLinearGradient(fromX: Double, fromY: Double, toX: Double, toY: Double, stops: [GradientStop], preserve: Bool = false) {
        guard let pattern = cairo_pattern_create_linear(fromX, fromY, toX, toY) else { return }
        apply(stops, to: pattern)
        cairo_set_source(context, pattern)
        if preserve {
            cairo_fill_preserve(context)
        } else {
            cairo_fill(context)
        }
        cairo_pattern_destroy(pattern)
    }

    public func fillRadialGradient(centerX: Double, centerY: Double, radius: Double, stops: [GradientStop], preserve: Bool = false) {
        guard let pattern = cairo_pattern_create_radial(centerX, centerY, 0, centerX, centerY, radius) else { return }
        apply(stops, to: pattern)
        cairo_set_source(context, pattern)
        if preserve {
            cairo_fill_preserve(context)
        } else {
            cairo_fill(context)
        }
        cairo_pattern_destroy(pattern)
    }

    public func strokeLinearGradient(fromX: Double, fromY: Double, toX: Double, toY: Double, width: Double, stops: [GradientStop], preserve: Bool = false) {
        guard let pattern = cairo_pattern_create_linear(fromX, fromY, toX, toY) else { return }
        apply(stops, to: pattern)
        cairo_set_source(context, pattern)
        cairo_set_line_width(context, width)
        if preserve {
            cairo_stroke_preserve(context)
        } else {
            cairo_stroke(context)
        }
        cairo_pattern_destroy(pattern)
    }

    public func clip(rectangleX x: Double, y: Double, width: Double, height: Double) {
        rectangle(x: x, y: y, width: width, height: height)
        cairo_clip(context)
    }

    public func clipPath() {
        cairo_clip(context)
    }

    public func resetClip() {
        cairo_reset_clip(context)
    }

    private func apply(_ stops: [GradientStop], to pattern: OpaquePointer) {
        for stop in stops {
            cairo_pattern_add_color_stop_rgba(
                pattern,
                stop.position,
                stop.color.red,
                stop.color.green,
                stop.color.blue,
                stop.color.alpha
            )
        }
    }
}

public enum LineCap: Sendable {
    case butt
    case round
    case square

    var cairo: cairo_line_cap_t {
        switch self {
        case .butt: return CAIRO_LINE_CAP_BUTT
        case .round: return CAIRO_LINE_CAP_ROUND
        case .square: return CAIRO_LINE_CAP_SQUARE
        }
    }
}
