import SubbarCore
import SubbarDesign
import SwiftUI

struct ThemedSurface: ViewModifier {
    let theme: Theme?
    var appearance: Theme.Appearance?

    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        content
            .foregroundStyle(palette.text)
            .themedText(size: 13)
            .tint(palette.accent)
            .background(Paper())
            .background { palette.background.padding(-Metrics.panelSize.width) }
            .background(WindowAppearance(appearance: appearance ?? theme?.onlyAppearance))
            .environment(\.palette, palette)
    }

    private var palette: Palette {
        theme.map { Palette($0, appearance ?? (colorScheme == .dark ? .dark : .light)) } ?? .system
    }
}

private struct WindowAppearance: NSViewRepresentable {
    let appearance: Theme.Appearance?

    func makeNSView(context: Context) -> AppearanceView { AppearanceView() }

    func updateNSView(_ view: AppearanceView, context: Context) {
        view.wanted = switch appearance {
        case .light: NSAppearance(named: .aqua)
        case .dark: NSAppearance(named: .darkAqua)
        case nil: nil
        }
    }

    final class AppearanceView: NSView {
        var wanted: NSAppearance? {
            didSet { window?.appearance = wanted }
        }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            window?.appearance = wanted
        }
    }
}
