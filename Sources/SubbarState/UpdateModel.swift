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
    package private(set) var problem: String?
    package private(set) var isConfirmedCurrent = false
    package private(set) var showsNews = false

    private static let checkInterval = Duration.seconds(24 * 60 * 60)

    private let source: (any UpdateSource)?

    public init(checkout: (any UpdateSource)?) {
        source = checkout
    }

    package var canUpdate: Bool { source != nil }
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
        guard let source, activity == .none else { return true }
        activity = .checking
        isConfirmedCurrent = false
        if !isQuiet { closeCard() }
        defer { activity = .none }
        do {
            let status = try await source.status()
            (version, changes) = if case .available(let version, let changes) = status { (version, changes) } else { (nil, []) }
            if !isQuiet {
                isConfirmedCurrent = status == .current
                if status == .noRemote { problem = Self.noRemote }
            }
            return true
        } catch {
            if !isQuiet { problem = error.localizedDescription }
            return false
        }
    }

    package func toggleNews() {
        problem = nil
        showsNews.toggle()
    }

    package func closeCard() {
        problem = nil
        showsNews = false
    }

    package func forgetConfirmation() {
        isConfirmedCurrent = false
    }

    package func install() async {
        guard let source, activity == .none else { return }
        activity = .installing
        closeCard()
        defer { activity = .none }
        do {
            try await source.install()
        } catch {
            problem = error.localizedDescription
        }
    }

    private static let noRemote = "This copy was built from a folder that is not linked to an online repository."
}
