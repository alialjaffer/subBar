import Foundation
import GtkKit
import SubbarLinuxStyle
import SubbarState

@MainActor
package final class ThemeApplier {
    private let context: AppContext
    private let window: Window
    private var observer: Live?

    package init(context: AppContext, window: Window) {
        self.context = context
        self.window = window
        context.prefersDark = Styles.prefersDark
        Styles.onDarkChange { [weak context] isDark in context?.prefersDark = isDark }
        observer = Live { [weak self] in
            self?.applyCurrentTheme()
            return Box()
        }
    }

    private func applyCurrentTheme() {
        guard let palette = context.palette else { return }
        Styles.load(css: SharedStyle.css(for: palette, picturePath: backdropPath(palette.picture)))
        WindowBackdrop.apply(palette.style.backdrop, to: window)
    }

    private func backdropPath(_ picture: Data?) -> String? {
        guard let picture else { return nil }
        let file = FileManager.default.temporaryDirectory
            .appending(path: "subbar-backdrop-\(ProcessInfo.processInfo.processIdentifier).img")
        do {
            try picture.write(to: file, options: .atomic)
            return file.path
        } catch {
            return nil
        }
    }
}
