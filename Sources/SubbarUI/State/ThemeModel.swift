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
        themes = library.themes()
        selectedID = defaults.string(forKey: PreferenceKey.theme) ?? PreferenceDefault.theme
    }

    var current: Theme? {
        themes.first { $0.id == selectedID } ?? themes.first { $0.id == PreferenceDefault.theme } ?? themes.first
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
        do {
            try change()
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
        themes = library.themes()
    }
}

extension ThemeLibrary {
    public static var bundled: ThemeLibrary {
        ThemeLibrary(stockFolder: Bundle.main.bundleURL.appending(path: "Contents/Resources/Themes"))
    }
}
