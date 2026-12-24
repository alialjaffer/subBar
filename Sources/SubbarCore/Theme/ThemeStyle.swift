import Foundation

public struct ThemeStyle: Codable, Hashable, Sendable {
    public enum Calendar: String, Codable, CaseIterable, Sendable { case notebook, panel, strip }
    public enum Limits: String, Codable, CaseIterable, Sendable { case strip, list }
    public enum Rings: String, Codable, CaseIterable, Sendable { case metal, none }
    public enum Buttons: String, Codable, CaseIterable, Sendable { case rounded, pill }
    public enum Backdrop: String, Codable, CaseIterable, Sendable { case none, gradient, wash, picture }

    public struct Fonts: Codable, Hashable, Sendable {
        public static let system = "System"
        public static let builtIn = [system, "Serif", "Rounded", "Monospaced", "Fraunces", "Karla", "Spline Sans Mono"]

        public var titles = system
        public var text = system
        public var numbers = system

        public init() {}

        public init(from decoder: Decoder) throws {
            let values = try decoder.container(keyedBy: CodingKeys.self)
            titles = try values.decodeIfPresent(String.self, forKey: .titles) ?? Self.system
            text = try values.decodeIfPresent(String.self, forKey: .text) ?? Self.system
            numbers = try values.decodeIfPresent(String.self, forKey: .numbers) ?? Self.system
        }
    }

    public static let radiusRange = 0.0...28.0
    public static let textScaleRange = 0.85...1.15
    public static let iconTiltRange = 0.0...15.0
    public static let iconRoundnessRange = 0.0...0.5
    public static let pictureFadeRange = 0.0...0.95

    public var fonts = Fonts()
    public var textScale = 1.0
    public var radius = 18.0
    public var buttons = Buttons.rounded
    public var iconTilt = 6.0
    public var iconRoundness = 0.23
    public var calendar = Calendar.notebook
    public var limits = Limits.strip
    public var rings = Rings.metal
    public var backdrop = Backdrop.none
    public var pictureFade = 0.65

    public init() {}

    public init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        func number(_ key: CodingKeys, _ range: ClosedRange<Double>, _ standard: Double) throws -> Double {
            let value = try values.decodeIfPresent(Double.self, forKey: key) ?? standard
            return min(max(value, range.lowerBound), range.upperBound)
        }
        fonts = try values.decodeIfPresent(Fonts.self, forKey: .fonts) ?? Fonts()
        textScale = try number(.textScale, Self.textScaleRange, 1)
        radius = try number(.radius, Self.radiusRange, 18)
        buttons = try values.decodeIfPresent(Buttons.self, forKey: .buttons) ?? .rounded
        iconTilt = try number(.iconTilt, Self.iconTiltRange, 6)
        iconRoundness = try number(.iconRoundness, Self.iconRoundnessRange, 0.23)
        calendar = try values.decodeIfPresent(Calendar.self, forKey: .calendar) ?? .notebook
        limits = try values.decodeIfPresent(Limits.self, forKey: .limits) ?? .strip
        rings = try values.decodeIfPresent(Rings.self, forKey: .rings) ?? .metal
        backdrop = try values.decodeIfPresent(Backdrop.self, forKey: .backdrop) ?? .none
        pictureFade = try number(.pictureFade, Self.pictureFadeRange, 0.65)
    }
}
