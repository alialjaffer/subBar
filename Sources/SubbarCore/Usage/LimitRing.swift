public struct LimitRing: Equatable, Sendable {
    public static let notches = 30
    public struct Shape: Equatable, Sendable {
        public let radius: Double
        public let length: Double
        public let width: Double
        public let outwardGrowth: Double
        public let inwardGrowth: Double

        public static let single = Shape(radius: 26.5, length: 5, width: 1.8, outwardGrowth: 2.5, inwardGrowth: 1)
        public static let outer = Shape(radius: 26.5, length: 4.4, width: 1.8, outwardGrowth: 2.5, inwardGrowth: 0.4)
        public static let inner = Shape(radius: 20.4, length: 3.2, width: 1.5, outwardGrowth: 0, inwardGrowth: 1)
    }

    private static let edgeLength = 6

    public let lit: Int

    public init(timeLeft: Double) {
        lit = Int((min(max(timeLeft, 0), 1) * Double(Self.notches)).rounded(.up))
    }

    public func isLit(_ notch: Int) -> Bool {
        Self.notches - notch <= lit
    }

    public func edge(at notch: Int) -> Double {
        let distance = notch - (Self.notches - lit)
        guard isLit(notch), distance < Self.edgeLength else { return 0 }
        return 1 - Double(distance) / Double(Self.edgeLength)
    }
}
