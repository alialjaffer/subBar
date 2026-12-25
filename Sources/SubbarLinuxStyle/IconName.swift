import Foundation

public enum IconName: String, CaseIterable, Sendable {
    case plus
    case paintpalette
    case chartBarXaxis = "chart.bar.xaxis"
    case listBullet = "list.bullet"
    case gearshape
    case chevronLeft = "chevron.left"
    case chevronRight = "chevron.right"
    case chevronDown = "chevron.down"
    case xmark
    case checkmark
    case checkmarkCircleFill = "checkmark.circle.fill"
    case circle
    case pencil
    case warning = "exclamationmark.triangle.fill"
    case download = "square.and.arrow.down"
    case sparkles
    case playTV = "play.tv"
    case musicNote = "music.note"
    case gamecontroller
    case briefcase
    case externaldrive
    case graduationcap
    case newspaper
    case heart
    case conversation = "bubble.left.and.bubble.right"
    case banknote
    case bag
    case wrench = "wrench.and.screwdriver"
    case grid = "square.grid.2x2"
    case tray = "calendar.badge.clock"
    case calendar
    case bell
    case bellFill = "bell.fill"

    public static let appIconName = "com.subbar.app"
    public static let appIconFileName = "com.subbar.app.svg"

    public init?(systemName: String) {
        self.init(rawValue: systemName)
    }

    public var systemName: String { rawValue }

    public var resourceName: String {
        switch self {
        case .plus: "subbar-plus-symbolic"
        case .paintpalette: "subbar-paintpalette-symbolic"
        case .chartBarXaxis: "subbar-chart-bar-xaxis-symbolic"
        case .listBullet: "subbar-list-bullet-symbolic"
        case .gearshape: "subbar-gearshape-symbolic"
        case .chevronLeft: "subbar-chevron-left-symbolic"
        case .chevronRight: "subbar-chevron-right-symbolic"
        case .chevronDown: "subbar-chevron-down-symbolic"
        case .xmark: "subbar-xmark-symbolic"
        case .checkmark: "subbar-checkmark-symbolic"
        case .checkmarkCircleFill: "subbar-checkmark-circle-fill-symbolic"
        case .circle: "subbar-circle-symbolic"
        case .pencil: "subbar-pencil-symbolic"
        case .warning: "subbar-warning-symbolic"
        case .download: "subbar-download-symbolic"
        case .sparkles: "subbar-sparkles-symbolic"
        case .playTV: "subbar-play-tv-symbolic"
        case .musicNote: "subbar-music-note-symbolic"
        case .gamecontroller: "subbar-gamecontroller-symbolic"
        case .briefcase: "subbar-briefcase-symbolic"
        case .externaldrive: "subbar-externaldrive-symbolic"
        case .graduationcap: "subbar-graduationcap-symbolic"
        case .newspaper: "subbar-newspaper-symbolic"
        case .heart: "subbar-heart-symbolic"
        case .conversation: "subbar-conversation-symbolic"
        case .banknote: "subbar-banknote-symbolic"
        case .bag: "subbar-bag-symbolic"
        case .wrench: "subbar-wrench-symbolic"
        case .grid: "subbar-grid-symbolic"
        case .tray: "subbar-tray-symbolic"
        case .calendar: "subbar-calendar-symbolic"
        case .bell: "subbar-bell-symbolic"
        case .bellFill: "subbar-bell-fill-symbolic"
        }
    }

    public static func bell(isOn: Bool) -> IconName { isOn ? .bellFill : .bell }

    public var fileName: String { resourceName + ".svg" }
}
