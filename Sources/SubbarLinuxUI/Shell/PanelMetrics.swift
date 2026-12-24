import Foundation

package enum PanelMetrics {
    package static let width = 360
    package static let height = 690

    package static func maximumHeight(trackedCount: Int) -> Int {
        height + usageHeight(for: trackedCount)
    }

    package static func usageHeight(for count: Int) -> Int {
        count == 0 ? 0 : 26 + min(count, 3) * 46
    }
}
