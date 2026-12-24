import Foundation
import SubbarCore

enum CSSValue {
    static func hex(_ color: HexColor) -> String {
        color.text
    }

    static func rgba(_ color: HexColor, _ alpha: Double) -> String {
        let value = min(max(alpha, 0), 1)
        return "rgba(\(color.red), \(color.green), \(color.blue), \(number(value)))"
    }

    static func number(_ value: Double) -> String {
        var text = String(format: "%.3f", value)
        while text.hasSuffix("0") { text.removeLast() }
        if text.hasSuffix(".") { text.removeLast() }
        return text.isEmpty ? "0" : text
    }

    static func pixels(_ value: Double) -> String {
        "\(number(value))px"
    }

    static func blend(_ first: HexColor, _ second: HexColor, _ amount: Double) -> HexColor {
        let share = min(max(amount, 0), 1)
        func channel(_ a: UInt8, _ b: UInt8) -> UInt8 {
            UInt8((Double(a) + (Double(b) - Double(a)) * share).rounded())
        }
        let value = [
            channel(first.red, second.red), channel(first.green, second.green),
            channel(first.blue, second.blue),
        ]
        return HexColor(
            String(format: "#%02X%02X%02X", value[0], value[1], value[2]))!
    }

    static func quote(_ text: String) -> String {
        let escaped = text
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
        return "\"\(escaped)\""
    }

    static func fontFamily(_ family: String) -> String {
        switch family {
        case "System": "sans-serif"
        case "Serif": "serif"
        case "Rounded": "sans-serif"
        case "Monospaced": "monospace"
        case "Fraunces": "\"Fraunces\", serif"
        case "Karla": "\"Karla\", sans-serif"
        case "Spline Sans Mono": "\"Spline Sans Mono\", monospace"
        default: "\(quote(family)), sans-serif"
        }
    }

    static func opticalScale(_ family: String) -> Double {
        switch family {
        case "Fraunces": 1.12
        case "Karla": 1.05
        case "Spline Sans Mono", "Monospaced": 0.93
        default: 1
        }
    }

    static func variationSettings(_ family: String, weight: Int, size: Double, isTitle: Bool) -> String? {
        switch family {
        case "Fraunces":
            let opsz = min(max(size, 9), 144)
            return "\"wght\" \(weight), \"SOFT\" 90, \"WONK\" \(isTitle ? 1 : 0), \"opsz\" \(number(opsz))"
        case "Karla", "Spline Sans Mono":
            return "\"wght\" \(min(weight, 700))"
        default:
            return nil
        }
    }
}
