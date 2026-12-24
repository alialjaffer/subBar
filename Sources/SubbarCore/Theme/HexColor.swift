import Foundation

public struct HexColor: Hashable, Sendable {
    public let red: UInt8
    public let green: UInt8
    public let blue: UInt8

    public init?(_ text: String) {
        guard text.count == 7, text.hasPrefix("#"), let value = UInt32(text.dropFirst(), radix: 16),
              text.dropFirst().allSatisfy(\.isHexDigit)
        else { return nil }
        red = UInt8(value >> 16)
        green = UInt8(value >> 8 & 0xFF)
        blue = UInt8(value & 0xFF)
    }

    public init(hue: Double, saturation: Double, brightness: Double) {
        let sector = (hue - hue.rounded(.down)) * 6
        let chroma = brightness * saturation
        let middle = chroma * (1 - abs(sector.truncatingRemainder(dividingBy: 2) - 1))
        let low = brightness - chroma
        let (r, g, b): (Double, Double, Double) = switch Int(sector) {
        case 0: (chroma, middle, 0)
        case 1: (middle, chroma, 0)
        case 2: (0, chroma, middle)
        case 3: (0, middle, chroma)
        case 4: (middle, 0, chroma)
        default: (chroma, 0, middle)
        }
        func channel(_ value: Double) -> UInt8 { UInt8(min(max((value + low) * 255, 0), 255).rounded()) }
        red = channel(r)
        green = channel(g)
        blue = channel(b)
    }

    public var hsb: (hue: Double, saturation: Double, brightness: Double) {
        let r = Double(red) / 255, g = Double(green) / 255, b = Double(blue) / 255
        let high = max(r, g, b), range = high - min(r, g, b)
        guard range > 0 else { return (0, 0, high) }
        let sector: Double = high == r ? (g - b) / range : high == g ? (b - r) / range + 2 : (r - g) / range + 4
        return ((sector / 6 + 1).truncatingRemainder(dividingBy: 1), range / high, high)
    }

    public var text: String { String(format: "#%02X%02X%02X", red, green, blue) }

    func blended(with other: HexColor, amount: Double) -> HexColor {
        func mix(_ from: UInt8, _ to: UInt8) -> UInt8 {
            UInt8((Double(from) + (Double(to) - Double(from)) * amount).rounded())
        }
        return HexColor(red: mix(red, other.red), green: mix(green, other.green), blue: mix(blue, other.blue))
    }

    private init(red: UInt8, green: UInt8, blue: UInt8) {
        self.red = red
        self.green = green
        self.blue = blue
    }

    func contrast(with other: HexColor) -> Double {
        let levels = [luminance, other.luminance].sorted()
        return (levels[1] + 0.05) / (levels[0] + 0.05)
    }

    public var luminance: Double {
        func linear(_ channel: UInt8) -> Double {
            let value = Double(channel) / 255
            return value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue)
    }
}

extension HexColor: Codable {
    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let text = try container.decode(String.self)
        guard let color = HexColor(text) else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: text)
        }
        self = color
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(text)
    }
}
