import SubbarCore

package enum ThemeColorRole: String, CaseIterable, Sendable {
    case background, card, cardEdge, text, secondaryText, mutedText, accent, accentText, highlight, highlightText
    case control, border, badge, good, warning, critical

    package var label: String {
        switch self {
        case .background: "Background"
        case .card: "Calendar page"
        case .cardEdge: "Pages behind"
        case .text: "Text"
        case .secondaryText: "Secondary text"
        case .mutedText: "Weekdays"
        case .accent: "Main button"
        case .accentText: "Main button text"
        case .highlight: "Selection"
        case .highlightText: "Selection text"
        case .control: "Fields"
        case .border: "Lines"
        case .badge: "Day bubble"
        case .good: "Plenty left"
        case .warning: "Running low"
        case .critical: "Almost out"
        }
    }

    package func read(_ colors: ThemeColors) -> HexColor {
        switch self {
        case .highlight: colors.highlight ?? colors.accent
        case .highlightText: colors.highlightText ?? colors.accentText
        default: colors[keyPath: path]
        }
    }

    package func write(_ color: HexColor, _ colors: inout ThemeColors) {
        switch self {
        case .highlight: colors.highlight = color
        case .highlightText: colors.highlightText = color
        default: colors[keyPath: path] = color
        }
    }

    private var path: WritableKeyPath<ThemeColors, HexColor> {
        switch self {
        case .background: \.background
        case .card: \.card
        case .cardEdge: \.cardEdge
        case .text: \.text
        case .secondaryText: \.secondaryText
        case .mutedText: \.mutedText
        case .accent, .highlight: \.accent
        case .accentText, .highlightText: \.accentText
        case .control: \.control
        case .border: \.border
        case .badge: \.badge
        case .good: \.good
        case .warning: \.warning
        case .critical: \.critical
        }
    }
}
