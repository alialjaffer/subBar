import AppKit
import SwiftUI

enum Motion {
    static let quick = Animation.spring(duration: 0.22, bounce: 0.2)
    static let fade = Animation.easeInOut(duration: 0.18)
    static let fan = Animation.spring(duration: 0.44, bounce: 0.2)
    static let pop = Animation.spring(duration: 0.38, bounce: 0.45)
}

enum Haptics {
    @MainActor
    static func tick() {
        NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
    }
}

struct PressableStyle: ButtonStyle {
    var scale: CGFloat = 0.94

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .contentShape(.rect)
            .scaleEffect(configuration.isPressed ? scale : 1)
            .animation(Motion.quick, value: configuration.isPressed)
    }
}
