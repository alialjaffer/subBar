import Foundation
import Observation
import SubbarCore

@MainActor
@Observable
public final class ThemeModel {
    private(set) var themes: [Theme]
    private(set) var errorMessage: String?
    private var selectedID: String {
        didSet { defaults.set(selectedID, forKey: PreferenceKey.theme) }
    }

    private let library: ThemeLibrary
    private let defaults: UserDefaults

    public init(library: ThemeLibrary = .bundled, defaults: UserDefaults = .standard) {
        self.library = library
        self.defaults = defaults
        themes = Self.ordered(library.themes())
        selectedID = defaults.string(forKey: PreferenceKey.theme) ?? PreferenceDefault.theme
    }

    private var previewed: Theme?

    var current: Theme? { previewed ?? selected }

    var selected: Theme? {
        themes.first { $0.id == selectedID } ?? themes.first { $0.id == PreferenceDefault.theme } ?? themes.first
    }

    func preview(_ theme: Theme) {
        previewed = theme
    }

    func endPreview(of theme: Theme? = nil) {
        if theme == nil || theme == previewed { previewed = nil }
    }

    func select(_ theme: Theme) {
        selectedID = theme.id
    }

    func add(from file: URL) {
        perform { selectedID = try library.add(from: file).id }
    }

    func remove(_ theme: Theme) {
        perform { try library.remove(theme) }
    }

    private func perform(_ change: () throws -> Void) {
        previewed = nil
        do {
            try change()
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
        themes = Self.ordered(library.themes())
    }

    private static func ordered(_ themes: [Theme]) -> [Theme] {
        themes.filter { $0.id == PreferenceDefault.theme } + themes.filter { $0.id != PreferenceDefault.theme }
    }
}

extension ThemeLibrary {
    public static var bundled: ThemeLibrary {
        ThemeLibrary(stockFolder: Bundle.main.bundleURL.appending(path: "Contents/Resources/Themes"))
    }
}
