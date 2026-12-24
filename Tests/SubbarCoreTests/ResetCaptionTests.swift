import Foundation
import Testing
@testable import SubbarCore

@Suite struct ResetCaptionTests {
    @Test func missingResetLeavesABlankLine() {
        #expect(ResetCaption.text(resetsAt: nil, now: .now) == " ")
    }

    @Test func resetInTwoHoursSaysSo() {
        let now = Date(timeIntervalSince1970: 0)
        let text = ResetCaption.text(resetsAt: now.addingTimeInterval(7200), now: now)
        #expect(text.hasPrefix("Resets in "))
        #expect(text.hasSuffix("2h"))
    }

    @Test func shortResetsAreClampedToOneMinute() {
        let now = Date(timeIntervalSince1970: 0)
        #expect(ResetCaption.text(resetsAt: now.addingTimeInterval(5), now: now).hasSuffix("1m"))
    }
}
