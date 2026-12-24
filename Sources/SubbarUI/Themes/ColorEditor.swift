import SubbarCore
import SubbarDesign
import SwiftUI

struct ColorEditor: View {
    @Binding var color: HexColor

    @State private var hue: Double
    @State private var saturation: Double
    @State private var brightness: Double
    @State private var code: String
    @Environment(\.palette) private var palette

    init(color: Binding<HexColor>) {
        _color = color
        let hsb = color.wrappedValue.hsb
        _hue = State(initialValue: hsb.hue)
        _saturation = State(initialValue: hsb.saturation)
        _brightness = State(initialValue: hsb.brightness)
        _code = State(initialValue: color.wrappedValue.text)
    }

    var body: some View {
        VStack(spacing: 8) {
            shadeField.frame(height: 96)
            hueBar.frame(height: 14)
            TextField("Hex code", text: $code)
                .themedField()
                .onSubmit(applyCode)
        }
    }

    private var shadeField: some View {
        GeometryReader { proxy in
            ZStack {
                Color(hue: hue, saturation: 1, brightness: 1)
                LinearGradient(colors: [.white, .white.opacity(0)], startPoint: .leading, endPoint: .trailing)
                LinearGradient(colors: [.black.opacity(0), .black], startPoint: .top, endPoint: .bottom)
                marker.position(x: saturation * proxy.size.width, y: (1 - brightness) * proxy.size.height)
            }
            .clipShape(.rect(cornerRadius: 6))
            .contentShape(.rect)
            .gesture(DragGesture(minimumDistance: 0).onChanged { drag in
                saturation = min(max(drag.location.x / proxy.size.width, 0), 1)
                brightness = 1 - min(max(drag.location.y / proxy.size.height, 0), 1)
                applyShade()
            })
        }
    }

    private var hueBar: some View {
        GeometryReader { proxy in
            ZStack {
                LinearGradient(
                    colors: (0...6).map { Color(hue: Double($0) / 6, saturation: 0.85, brightness: 1) },
                    startPoint: .leading, endPoint: .trailing)
                    .clipShape(.capsule)
                marker.position(x: hue * proxy.size.width, y: proxy.size.height / 2)
            }
            .contentShape(.rect)
            .gesture(DragGesture(minimumDistance: 0).onChanged { drag in
                hue = min(max(drag.location.x / proxy.size.width, 0), 0.999)
                applyShade()
            })
        }
    }

    private var marker: some View {
        Circle().strokeBorder(.white, lineWidth: 2).frame(width: 14, height: 14)
            .shadow(color: .black.opacity(0.5), radius: 1.5)
    }

    private func applyShade() {
        color = HexColor(hue: hue, saturation: saturation, brightness: brightness)
        code = color.text
    }

    private func applyCode() {
        let text = code.trimmingCharacters(in: .whitespaces)
        guard let typed = HexColor(text.hasPrefix("#") ? text : "#" + text) else {
            code = color.text
            return
        }
        (hue, saturation, brightness) = typed.hsb
        color = typed
        code = typed.text
    }
}
