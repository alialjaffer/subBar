import Foundation

public struct LimitGroup: Equatable, Codable, Identifiable, Sendable {
    public static let mostShown = 2

    public let id: String
    public let name: String
    public let meters: [UsageMeter]

    public init(id: String, name: String, meters: [UsageMeter]) {
        self.id = id
        self.name = name
        self.meters = meters.sorted { $0.window.rawValue < $1.window.rawValue }
    }
}

public struct ShownLimits: Equatable, Identifiable, Sendable {
    public let id: String
    public let name: String?
    public let report: UsageReport
}

extension UsageReport {
    public func shown(_ chosen: [String]) -> [ShownLimits] {
        guard groups.count > 1 else { return [ShownLimits(id: "", name: nil, report: self)] }
        let wanted = chosen.compactMap { id in groups.first { $0.id == id } }
        return (wanted.isEmpty ? groups : wanted).prefix(LimitGroup.mostShown).map { group in
            ShownLimits(id: group.id, name: group.name, report: UsageReport(meters: group.meters, credits: credits))
        }
    }

    public func current(at date: Date) -> UsageReport? {
        let known = meters + groups.flatMap(\.meters)
        guard known.contains(where: { $0.isRunning(at: date) }) || balance != nil || credits != nil else { return nil }
        return UsageReport(
            meters: meters.map { $0.current(at: date) },
            groups: groups.map { group in
                LimitGroup(id: group.id, name: group.name, meters: group.meters.map { $0.current(at: date) })
            },
            balance: balance, credits: credits)
    }
}
