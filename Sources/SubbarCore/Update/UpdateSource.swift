public protocol UpdateSource: Sendable {
    func status() async throws -> SourceCheckout.Status
    func install() async throws
}

extension SourceCheckout: UpdateSource {}
