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
        func live(_ meters: [UsageMeter]) -> [UsageMeter] {
            meters.filter { ($0.resetsAt ?? .distantFuture) > date }
        }
        let left = live(meters)
        let leftGroups = groups.map { LimitGroup(id: $0.id, name: $0.name, meters: live($0.meters)) }
        guard !left.isEmpty || leftGroups.contains(where: { !$0.meters.isEmpty }) || balance != nil || credits != nil
        else { return nil }
        return UsageReport(meters: left, groups: leftGroups, balance: balance, credits: credits)
    }
}
