import CGtk
import GtkKit
import SubbarCore

@MainActor
public final class ThemeColorPicker: Box {
    private var hue: Double
    private var saturation: Double
    private var brightness: Double
    private var color: HexColor
    private let onChange: @MainActor (HexColor) -> Void
    private var shadeCanvas: Canvas?
    private var hueCanvas: Canvas?
    private var codeField: Entry?

    public init(color: HexColor, onChange: @escaping @MainActor (HexColor) -> Void) {
        let hsb = color.hsb
        hue = hsb.hue
        saturation = hsb.saturation
        brightness = hsb.brightness
        self.color = color
        self.onChange = onChange
        super.init(.vertical, spacing: 8)
        let shade = Canvas { [weak self] cr, width, height in
            guard let self else { return }
            ThemePickerDrawing.shade(
                cr, width: width, height: height, hue: self.hue, saturation: self.saturation,
                brightness: self.brightness)
        }
        .sizeRequest(height: ThemePickerDrawing.shadeHeight)
        .hexpand()
        .onPointerDrag { [weak self] x, y in self?.shadeDragged(x, y) }
        .accessibleLabel("Shade and saturation")
        let hueBar = Canvas { [weak self] cr, width, height in
            guard let self else { return }
            ThemePickerDrawing.hue(cr, width: width, height: height, hue: self.hue)
        }
        .sizeRequest(height: ThemePickerDrawing.hueHeight)
        .hexpand()
        .onPointerDrag { [weak self] x, _ in self?.hueDragged(x) }
        .accessibleLabel("Hue")
        let code = Entry(color.text, placeholder: "Hex code")
            .onSubmit { [weak self] text in self?.submit(text) }
            .accessibleLabel("Hex code")
        shadeCanvas = shade
        hueCanvas = hueBar
        codeField = code
        _ = append(shade)
        _ = append(hueBar)
        _ = append(code)
    }

    private func shadeDragged(_ x: Double, _ y: Double) {
        guard let area = size(of: shadeCanvas), area.width > 0, area.height > 0 else { return }
        saturation = min(max(x / area.width, 0), 1)
        brightness = 1 - min(max(y / area.height, 0), 1)
        applyShade()
    }

    private func hueDragged(_ x: Double) {
        guard let area = size(of: hueCanvas), area.width > 0 else { return }
        hue = min(max(x / area.width, 0), 0.999)
        applyShade()
    }

    private func applyShade() {
        color = HexColor(hue: hue, saturation: saturation, brightness: brightness)
        onChange(color)
        _ = codeField?.text(color.text)
        redraw()
    }

    private func submit(_ text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespaces)
        guard let typed = HexColor(trimmed.hasPrefix("#") ? trimmed : "#" + trimmed) else {
            _ = codeField?.text(color.text)
            return
        }
        (hue, saturation, brightness) = typed.hsb
        color = typed
        onChange(typed)
        _ = codeField?.text(typed.text)
        redraw()
    }

    private func redraw() {
        shadeCanvas?.redraw()
        hueCanvas?.redraw()
    }

    private func size(of canvas: Canvas?) -> (width: Double, height: Double)? {
        guard let canvas else { return nil }
        return (Double(gtk_widget_get_width(canvas.pointer)), Double(gtk_widget_get_height(canvas.pointer)))
    }
}
