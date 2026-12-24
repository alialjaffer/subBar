import SubbarCore
import SubbarDesign
import SubbarState
import SwiftUI

struct ThemeEditor: View {
    static let width: CGFloat = 248

    private enum Drawer: Hashable { case color(String), titles, text, numbers }

    @Bindable var model: ThemeModel
    @Binding var draft: ThemeDraft

    @State private var openDrawer: Drawer?
    @Environment(\.palette) private var palette

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    TextField("Theme name", text: $draft.content.name).themedField(height: 32)
                    appearancePicker
                    colors
                    fonts
                    shape
                    calendar
                    limits
                    background
                }
                .padding(14)
            }
            .scrollIndicators(.never)
            footer
        }
        .frame(width: Self.width)
        .animation(Motion.quick, value: openDrawer)
        .animation(Motion.quick, value: draft.content.style)
    }

    private var appearance: Theme.Appearance { model.editedAppearance }

    @ViewBuilder
    private var appearancePicker: some View {
        if draft.content.light != nil, draft.content.dark != nil {
            SegmentedChoice(options: [(.light, "Light"), (.dark, "Dark")], selection: $model.editedAppearance)
        } else {
            let missing: Theme.Appearance = draft.content.light == nil ? .light : .dark
            Button(missing == .light ? "Add a light version" : "Add a dark version") {
                draft[missing] = draft[missing == .light ? .dark : .light]
                model.editedAppearance = missing
            }
            .buttonStyle(PillButtonStyle())
        }
    }

    private var colors: some View {
        section("Colors") {
            ForEach(ColorRole.allCases, id: \.self) { role in
                colorRow(role.label, id: role.rawValue, color: binding(for: role))
            }
            if draft.content.style.calendar == .notebook, draft.content.style.rings != .none {
                colorRow("Rings", id: "rings", color: ringBinding)
            }
            if let problems = draft[appearance]?.readabilityProblems, !problems.isEmpty {
                Text("Hard to read: " + problems.joined(separator: ", ").lowercased() + ".")
                    .themedText(size: 11)
                    .foregroundStyle(palette.critical)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var fonts: some View {
        section("Fonts") {
            fontRow("Titles", .titles, $draft.content.style.fonts.titles)
            fontRow("Text", .text, $draft.content.style.fonts.text)
            fontRow("Numbers", .numbers, $draft.content.style.fonts.numbers)
            ThemedSlider(label: "Text size", value: $draft.content.style.textScale, range: ThemeStyle.textScaleRange)
        }
    }

    private var shape: some View {
        section("Shape") {
            ThemedSlider(label: "Roundness", value: $draft.content.style.radius, range: ThemeStyle.radiusRange)
            ThemedSlider(
                label: "Icon roundness", value: $draft.content.style.iconRoundness, range: ThemeStyle.iconRoundnessRange)
            ThemedSlider(label: "Icon tilt", value: $draft.content.style.iconTilt, range: ThemeStyle.iconTiltRange)
            choice("Buttons", [(.rounded, "Rounded"), (.pill, "Pill")], $draft.content.style.buttons)
        }
    }

    private var calendar: some View {
        section("Calendar") {
            choice("Page", [(.notebook, "Notebook"), (.panel, "Flat"), (.strip, "Minimal")], $draft.content.style.calendar)
            if draft.content.style.calendar == .notebook {
                choice("Rings", [(.metal, "Wire"), (.none, "None")], $draft.content.style.rings)
            }
        }
    }

    private var limits: some View {
        section("AI limits") {
            choice("Layout", [(.strip, "Minimal"), (.list, "List")], $draft.content.style.limits)
        }
    }

    private var background: some View {
        section("Background") {
            ChipFlow {
                ForEach(ThemeStyle.Backdrop.allCases, id: \.self) { backdrop in
                    Chip(label: backdrop.label, isSelected: draft.content.style.backdrop == backdrop) {
                        draft.content.style.backdrop = backdrop
                        if backdrop == .picture, draft.content.picture == nil { model.choosePicture() }
                    }
                }
            }
            switch draft.content.style.backdrop {
            case .none: EmptyView()
            case .gradient, .wash:
                ForEach(0..<4, id: \.self) { index in
                    colorRow("Color \(index + 1)", id: "wash\(index)", color: washBinding(index))
                }
            case .picture:
                Button("Choose picture…", action: model.choosePicture).buttonStyle(PillButtonStyle())
                ThemedSlider(
                    label: "Fade", value: $draft.content.style.pictureFade, range: ThemeStyle.pictureFadeRange)
            }
        }
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let message = model.errorMessage {
                Text(message).themedText(size: 11).foregroundStyle(palette.critical)
                    .fixedSize(horizontal: false, vertical: true)
            }
            HStack(spacing: 8) {
                Button("Cancel", action: model.cancelEditing).buttonStyle(SecondaryButtonStyle())
                Button(action: model.saveEditing) { Text("Save").frame(maxWidth: .infinity) }
                    .buttonStyle(PrimaryButtonStyle())
            }
        }
        .padding(14)
        .overlay(alignment: .top) { palette.border.frame(height: 1) }
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).themedTitle(size: 14)
            content()
        }
    }

    private func choice<Value: Hashable>(
        _ label: String, _ options: [(value: Value, label: String)], _ selection: Binding<Value>
    ) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(label).themedText(size: 11.5).foregroundStyle(palette.secondaryText)
            SegmentedChoice(options: options, selection: selection)
        }
    }

    private func fontRow(_ label: String, _ drawer: Drawer, _ family: Binding<String>) -> some View {
        FontRow(label: label, family: family, isOpen: openDrawer == drawer) { toggle(drawer) }
    }

    private func colorRow(_ label: String, id: String, color: Binding<HexColor>) -> some View {
        let drawer = Drawer.color(id)
        return VStack(spacing: 8) {
            Button { toggle(drawer) } label: {
                HStack {
                    Text(label).themedText(size: 12.5).foregroundStyle(palette.text)
                    Spacer()
                    RoundedRectangle(cornerRadius: 6)
                        .fill(Color(color.wrappedValue))
                        .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(palette.border, lineWidth: 1))
                        .frame(width: 34, height: 20)
                }
            }
            .buttonStyle(PressableStyle(scale: 0.98))
            if openDrawer == drawer {
                ColorEditor(color: color).id("\(id)-\(appearance)")
            }
        }
    }

    private func toggle(_ drawer: Drawer) {
        openDrawer = openDrawer == drawer ? nil : drawer
    }

    private func binding(for role: ColorRole) -> Binding<HexColor> {
        Binding {
            draft[appearance].map(role.read) ?? HexColor("#000000")!
        } set: { color in
            guard var colors = draft[appearance] else { return }
            role.write(color, &colors)
            draft[appearance] = colors
        }
    }

    private var ringBinding: Binding<HexColor> {
        Binding {
            draft[appearance].map { $0.rings ?? $0.text } ?? HexColor("#000000")!
        } set: { draft[appearance]?.rings = $0 }
    }

    private func washBinding(_ index: Int) -> Binding<HexColor> {
        Binding {
            draft[appearance]?.washes?[index] ?? HexColor("#000000")!
        } set: { draft[appearance]?.washes?[index] = $0 }
    }
}

private enum ColorRole: String, CaseIterable {
    case background, card, cardEdge, text, secondaryText, mutedText, accent, accentText, highlight, highlightText
    case control, border, badge, good, warning, critical

    var label: String {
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

    func read(_ colors: ThemeColors) -> HexColor {
        switch self {
        case .highlight: colors.highlight ?? colors.accent
        case .highlightText: colors.highlightText ?? colors.accentText
        default: colors[keyPath: path]
        }
    }

    func write(_ color: HexColor, _ colors: inout ThemeColors) {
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

extension ThemeStyle.Backdrop {
    fileprivate var label: String {
        switch self {
        case .none: "Plain"
        case .gradient: "Gradient"
        case .wash: "Soft washes"
        case .picture: "Picture"
        }
    }
}
