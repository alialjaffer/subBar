public struct SignIn: Identifiable, Hashable, Sendable {
    public let id: String
    public let label: String
    public var isActive = false

    static func numbered(_ signIns: [SignIn]) -> [SignIn] {
        var seen: [String: Int] = [:]
        return signIns.map { signIn in
            let count = seen[signIn.label, default: 0] + 1
            seen[signIn.label] = count
            return count == 1 ? signIn : SignIn(id: signIn.id, label: "\(signIn.label) (\(count))", isActive: signIn.isActive)
        }
    }
}
