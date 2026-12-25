import Foundation
import Observation
import SubbarCore

@MainActor
@Observable
public final class UpdateModel {
    package enum Activity { case none, checking, installing }

    package private(set) var activity = Activity.none
    package private(set) var version: String?
    package private(set) var changes: [String] = []
    package private(set) var message: String?

    private static let checkInterval = Duration.seconds(24 * 60 * 60)

    private let checkout: SourceCheckout?

    public init(checkout: SourceCheckout?) {
        self.checkout = checkout
    }

    package var canUpdate: Bool { checkout != nil }
    package var isAvailable: Bool { version != nil }

    public func start() {
        guard canUpdate else { return }
        Task { [weak self] in
            var failures = 0
            while let succeeded = await self?.check(isQuiet: true) {
                failures = succeeded ? 0 : failures + 1
                let pause = succeeded ? Self.checkInterval : RetryPolicy.background.delay(after: failures)
                try? await Task.sleep(for: pause)
            }
        }
    }

    @discardableResult
    package func check(isQuiet: Bool = false) async -> Bool {
        guard let checkout, activity == .none else { return true }
        activity = .checking
        message = nil
        defer { activity = .none }
        do {
            let status = try await checkout.status()
            (version, changes) = if case .available(let version, let changes) = status { (version, changes) } else { (nil, []) }
            message = isQuiet ? nil : Self.message(for: status)
            return true
        } catch {
            if !isQuiet { message = error.localizedDescription }
            return false
        }
    }

    package func dismissMessage() {
        message = nil
    }

    package func install() async {
        guard let checkout, activity == .none else { return }
        activity = .installing
        message = nil
        defer { activity = .none }
        do {
            try await checkout.install()
        } catch {
            message = error.localizedDescription
        }
    }

    private static func message(for status: SourceCheckout.Status) -> String? {
        switch status {
        case .available: nil
        case .current: "You have the latest version."
        case .noRemote: "This copy was built from a folder that is not linked to an online repository."
        }
    }
}
