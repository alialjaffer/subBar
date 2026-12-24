import Foundation
import Observation
import SubbarCore

@MainActor
@Observable
public final class UpdateModel {
    enum Activity { case none, checking, installing }

    private(set) var activity = Activity.none
    private(set) var changes: [String] = []
    private(set) var message: String?

    private static let checkInterval = Duration.seconds(24 * 60 * 60)

    private let checkout: SourceCheckout?

    public init(checkout: SourceCheckout? = SourceCheckout(info: Bundle.main.infoDictionary ?? [:])) {
        self.checkout = checkout
    }

    var canUpdate: Bool { checkout != nil }
    var isAvailable: Bool { !changes.isEmpty }

    public func start() {
        guard canUpdate else { return }
        Task { [weak self] in
            while self != nil {
                await self?.check(isQuiet: true)
                try? await Task.sleep(for: Self.checkInterval)
            }
        }
    }

    func check(isQuiet: Bool = false) async {
        guard let checkout, activity == .none else { return }
        activity = .checking
        message = nil
        defer { activity = .none }
        do {
            let status = try await checkout.status()
            changes = if case .available(let changes) = status { changes } else { [] }
            message = isQuiet ? nil : Self.message(for: status)
        } catch {
            if !isQuiet { message = error.localizedDescription }
        }
    }

    func dismissMessage() {
        message = nil
    }

    func install() async {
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
