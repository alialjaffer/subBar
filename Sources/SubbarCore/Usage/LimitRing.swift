public struct LimitRing: Equatable, Sendable {
    public static let notches = 30
    public static let growth = 3.5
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
