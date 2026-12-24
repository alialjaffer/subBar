import AppKit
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

    private static let hoverPause = Duration.milliseconds(140)

    private var previewed: Theme?
    @ObservationIgnored private var hovered: Theme?
    @ObservationIgnored private var pendingPreview: Task<Void, Never>?
    var draft: ThemeDraft?
    private var originalDraft: ThemeDraft?
    var editedAppearance = Theme.Appearance.light

    var current: Theme? { draft?.theme ?? previewed ?? selected }

    var hasUnsavedEdits: Bool { draft != nil && draft != originalDraft }

    var forcedAppearance: Theme.Appearance? { draft == nil ? nil : editedAppearance }

    var selected: Theme? {
        themes.first { $0.id == selectedID } ?? themes.first { $0.id == PreferenceDefault.theme } ?? themes.first
    }

    func hoverChanged(over theme: Theme, isInside: Bool) {
        guard isInside || hovered == theme else { return }
        hovered = isInside ? theme : nil
        pendingPreview?.cancel()
        pendingPreview = Task { [weak self] in
            try? await Task.sleep(for: Self.hoverPause)
            guard !Task.isCancelled else { return }
            self?.previewed = self?.hovered
        }
    }

    func endPreview() {
        pendingPreview?.cancel()
        hovered = nil
        previewed = nil
    }

    func select(_ theme: Theme) {
        endPreview()
        selectedID = theme.id
    }

    func startEditing(_ theme: Theme, in appearance: Theme.Appearance) {
        endPreview()
        errorMessage = nil
        editedAppearance = theme.onlyAppearance ?? appearance
        draft = ThemeDraft(editing: theme)
        originalDraft = draft
    }

    func cancelEditing() {
        draft = nil
        errorMessage = nil
    }

    func saveEditing() {
        guard let draft else { return }
        perform {
            selectedID = try library.save(draft).id
            self.draft = nil
        }
    }

    func choosePicture() {
        FilePanels.open(.image, message: "Choose a picture for the background") { [weak self] file in
            guard let picture = Self.compressedPicture(at: file) else { return }
            self?.draft?.content.picture = picture
        }
    }

    func chooseThemeFile() {
        FilePanels.open(.json, message: "Choose a Subbar theme file") { [weak self] in self?.add(from: $0) }
    }

    func fileToShare(_ theme: Theme) -> URL? {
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

    func export(_ theme: Theme) {
        FilePanels.save(.json, name: Self.shareName(of: theme)) { [weak self] file in
            self?.perform { try self?.library.export(theme, to: file) }
        }
    }

    func showInFinder(_ theme: Theme) {
        guard let file = library.file(of: theme) else { return }
        NSWorkspace.shared.activateFileViewerSelecting([file])
    }

    func add(from file: URL) {
        perform { selectedID = try library.add(from: file).id }
    }

    func remove(_ theme: Theme) {
        perform { try library.remove(theme) }
    }

    private static func shareName(of theme: Theme) -> String {
        theme.name.replacing("/", with: "-") + ".json"
    }

    private static func compressedPicture(at file: URL) -> Data? {
        let options = [
            kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: 1600,
        ] as CFDictionary
        guard let source = CGImageSourceCreateWithURL(file as CFURL, nil),
              let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options)
        else { return nil }
        return NSBitmapImageRep(cgImage: image).representation(using: .jpeg, properties: [.compressionFactor: 0.75])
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

extension ThemeLibrary {
    public static var bundled: ThemeLibrary {
        ThemeLibrary(stockFolder: Bundle.main.bundleURL.appending(path: "Contents/Resources/Themes"))
    }
}
