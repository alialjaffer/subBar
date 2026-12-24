import SubbarCore
import SubbarDesign
import SwiftUI

struct ThemedSurface: ViewModifier {
    let theme: Theme?
    var isProminent = true

    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        content
            .foregroundStyle(palette.text)
            .tint(palette.accent)
            .background(alignment: .topTrailing) {
                HorizonBackdrop(size: CGSize(width: Metrics.panelSize.width, height: 420), radius: isProminent ? 230 : 104)
            }
            .background(palette.background)
            .background(WindowAppearance(appearance: theme?.onlyAppearance))
            .environment(\.palette, palette)
    }

    private var palette: Palette {
        theme.map { Palette($0.colors(for: colorScheme == .dark ? .dark : .light), style: $0.style) } ?? .system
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
