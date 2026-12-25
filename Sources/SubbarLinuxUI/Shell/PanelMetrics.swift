import Foundation
import SubbarCore

package enum PanelMetrics {
    package static let width = 360
    package static let height = 690

    package static func maximumHeight(trackedCount: Int, layout: ThemeStyle.Limits) -> Int {
        height + usageHeight(for: trackedCount, layout: layout)
    }

    package static func usageHeight(for count: Int, layout: ThemeStyle.Limits) -> Int {
        guard count > 0 else { return 0 }
        switch layout {
        case .list: return 26 + min(count, 3) * 46
        case .strip: return 26 + LimitStripMetrics.height(for: count)
        }
    }
}
