import Foundation
import SubbarLinuxServices

package enum StartupPolicy {
    package static let backgroundFlag = LaunchAtLogin.backgroundFlag
    package static let trayWait = Duration.seconds(4)

    package static func isBackground(_ arguments: [String]) -> Bool {
        arguments.contains(backgroundFlag)
    }

    package static func showsWindowAtStart(background: Bool) -> Bool {
        !background
    }

    package static func showsWindowAfterWait(trayShown: Bool) -> Bool {
        !trayShown
    }
}
