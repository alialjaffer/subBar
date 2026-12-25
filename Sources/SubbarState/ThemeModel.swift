import Foundation
import Observation
import SubbarCore

@MainActor
@Observable
public final class ThemeModel {
    package private(set) var themes: [Theme]
    package private(set) var errorMessage: String?
    private var selectedID: String {
        didSet { defaults.save(selectedID, forKey: PreferenceKey.theme) }
    }

    private let library: ThemeLibrary
    private let defaults: UserDefaults

    public init(library: ThemeLibrary, defaults: UserDefaults = .standard) {
        self.library = library
        self.defaults = defaults
        themes = Self.ordered(library.themes())
        selectedID = defaults.string(forKey: PreferenceKey.theme) ?? PreferenceDefault.theme
    }

    private static let hoverPause = Duration.milliseconds(140)

    private var previewed: Theme?
    @ObservationIgnored private var hovered: Theme?
    @ObservationIgnored private var pendingPreview: Task<Void, Never>?
    package var draft: ThemeDraft?
    private var originalDraft: ThemeDraft?
    package var editedAppearance = Theme.Appearance.light

    package var current: Theme? { draft?.theme ?? previewed ?? selected }

    package var hasUnsavedEdits: Bool { draft != nil && draft != originalDraft }

    package var forcedAppearance: Theme.Appearance? { draft == nil ? nil : editedAppearance }

    package var selected: Theme? {
        themes.first { $0.id == selectedID } ?? themes.first { $0.id == PreferenceDefault.theme } ?? themes.first
    }

    package func hoverChanged(over theme: Theme, isInside: Bool) {
        guard isInside || hovered == theme else { return }
        hovered = isInside ? theme : nil
        pendingPreview?.cancel()
        pendingPreview = Task { [weak self] in
            try? await Task.sleep(for: Self.hoverPause)
            guard !Task.isCancelled else { return }
            self?.previewed = self?.hovered
        }
    }

    package func endPreview() {
        pendingPreview?.cancel()
        hovered = nil
        previewed = nil
    }

    package func select(_ theme: Theme) {
        endPreview()
        selectedID = theme.id
    }

    package func startEditing(_ theme: Theme, in appearance: Theme.Appearance) {
        endPreview()
        errorMessage = nil
        editedAppearance = theme.onlyAppearance ?? appearance
        draft = ThemeDraft(editing: theme)
        originalDraft = draft
    }

    package func cancelEditing() {
        draft = nil
        errorMessage = nil
    }

    package func saveEditing() {
        guard let draft else { return }
        perform {
            selectedID = try library.save(draft).id
            self.draft = nil
        }
    }

    package func setPicture(_ data: Data) {
        draft?.content.picture = data
    }

    package func fileToShare(_ theme: Theme) -> URL? {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        let file = folder.appending(path: Self.shareName(of: theme))
        var isWritten = false
        perform {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try library.export(theme, to: file)
            isWritten = true
        }
        return isWritten ? file : nil
    }

    package func export(_ theme: Theme, to file: URL) {
        perform { try library.export(theme, to: file) }
    }

    package func file(of theme: Theme) -> URL? {
        library.file(of: theme)
    }

    package func add(from file: URL) {
        perform { selectedID = try library.add(from: file).id }
    }

    package func remove(_ theme: Theme) {
        perform { try library.remove(theme) }
    }

    package static func shareName(of theme: Theme) -> String {
        theme.name.replacing("/", with: "-") + ".json"
    }

    private func perform(_ change: () throws -> Void) {
        endPreview()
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
