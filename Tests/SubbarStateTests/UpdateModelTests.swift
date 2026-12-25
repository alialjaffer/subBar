import Foundation
import SubbarCore
@testable import SubbarState
import Testing

private struct FakeSource: UpdateSource {
    let found: Result<SourceCheckout.Status, UpdateError>
    var installs: Result<Void, UpdateError> = .success(())

    func status() async throws -> SourceCheckout.Status { try found.get() }
    func install() async throws { try installs.get() }
}

@MainActor @Suite struct UpdateModelTests {
    private func model(
        _ found: Result<SourceCheckout.Status, UpdateError>, installs: Result<Void, UpdateError> = .success(())
    ) -> UpdateModel {
        UpdateModel(checkout: FakeSource(found: found, installs: installs))
    }

    @Test func theSameButtonOffersTheUpdate() async {
        let model = model(.success(.available(version: "v2", changes: ["A.", "B.", "C.", "D.", "E."])))
        #expect(model.control == .check)
        #expect(!model.offersNews)
        await model.check(isQuiet: true)
        #expect(model.control == .install("v2"))
        #expect(model.control?.title == "Update to v2")
        #expect(model.offersNews)
        #expect(model.card == nil)
        model.toggleNews()
        #expect(model.card == .news(title: "New in v2", changes: ["A.", "B.", "C.", "D."], hidden: 1))
        model.toggleNews()
        #expect(model.card == nil)
    }

    @Test func onlyACheckByThePersonConfirmsTheVersion() async {
        let model = model(.success(.current))
        await model.check(isQuiet: true)
        #expect(model.caption == .version)
        await model.check()
        #expect(model.caption == .current)
        model.forgetConfirmation()
        #expect(model.caption == .version)
    }

    @Test func problemsStayUntilTheyAreClosed() async {
        let model = model(.failure(.checkFailed))
        await model.check(isQuiet: true)
        #expect(model.card == nil)
        await model.check()
        #expect(model.card == .problem(UpdateError.checkFailed.localizedDescription))
        #expect(model.control == .check)
        model.closeCard()
        #expect(model.card == nil)
    }

    @Test func aFailedInstallKeepsTheOffer() async {
        let model = model(
            .success(.available(version: "v2", changes: ["A."])), installs: .failure(.buildFailed("/code")))
        await model.check(isQuiet: true)
        model.toggleNews()
        await model.perform(.install("v2"))
        #expect(model.card == .problem(UpdateError.buildFailed("/code").localizedDescription))
        #expect(model.control == .install("v2"))
    }

    @Test func aCopyWithoutASourceHasNoButton() {
        #expect(UpdateModel(checkout: nil).control == nil)
        #expect(UpdateModel(checkout: nil).caption == .version)
    }

    @Test func aFolderWithoutARepositoryIsExplained() async {
        let model = model(.success(.noRemote))
        await model.check()
        guard case .problem = model.card else { return #expect(Bool(false)) }
        #expect(model.caption == .version)
    }
}
