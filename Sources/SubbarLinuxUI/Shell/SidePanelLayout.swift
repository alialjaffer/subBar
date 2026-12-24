import SubbarState

package enum SidePanelLayout {
    package static let settingsWidth = 212
    package static let themesWidth = 156
    package static let themeEditorWidth = 248

    package static func width(of panel: PanelModel.SidePanel?, isEditingTheme: Bool) -> Int {
        switch panel {
        case nil: 0
        case .settings: settingsWidth
        case .themes: isEditingTheme ? themeEditorWidth : themesWidth
        }
    }
}
