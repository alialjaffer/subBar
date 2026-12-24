import Foundation

public struct ThemeLibrary: Sendable {
    private static let sizeLimit = 4 * 1024 * 1024

    private let stockFolder: URL
    private let customFolder: URL

    public init(stockFolder: URL, customFolder: URL = .subbarSupport.appending(path: "Themes")) {
        self.stockFolder = stockFolder
        self.customFolder = customFolder
    }

    public func themes() -> [Theme] {
        load(from: stockFolder, origin: .stock) + load(from: customFolder, origin: .custom)
    }

    public func add(from file: URL) throws -> Theme {
        let size = try file.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
        guard size <= Self.sizeLimit else { throw ThemeError.tooLarge }
        var content = try ThemeContent(data: Data(contentsOf: file))
        let existing = load(from: customFolder, origin: .custom)
        if let same = existing.first(where: { $0.content.isSameLook(as: content) }) { return same }
        content.name = unusedName(for: content.name, among: existing)
        return try store(Theme(content: content, origin: .custom, fileName: unusedFileName(for: content.name)))
    }

    public func export(_ theme: Theme, to file: URL) throws {
        try theme.content.encoded().write(to: file, options: .atomic)
    }

    public func save(_ draft: ThemeDraft) throws -> Theme {
        let content = try ThemeContent(data: draft.content.encoded())
        let fileName = draft.replacing ?? unusedFileName(for: content.name)
        return try store(Theme(content: content, origin: .custom, fileName: fileName))
    }

    public func file(of theme: Theme) -> URL? {
        theme.origin == .custom ? location(of: theme) : nil
    }

    private func store(_ theme: Theme) throws -> Theme {
        try FileManager.default.createDirectory(at: customFolder, withIntermediateDirectories: true)
        try theme.content.encoded().write(to: location(of: theme), options: .atomic)
        return theme
    }

    private func unusedName(for name: String, among themes: [Theme]) -> String {
        let taken = Set(themes.map(\.name))
        guard taken.contains(name) else { return name }
        let base = name.prefix(ThemeContent.nameLimit - 4)
        return (2..<1000).lazy.map { "\(base) \($0)" }.first { !taken.contains($0) } ?? name
    }

    private func unusedFileName(for name: String) -> String {
        let base = Theme.slug(name)
        let taken = Set(load(from: customFolder, origin: .custom).map(\.fileName))
        return ([base] + (2...).lazy.prefix(1000).map { "\(base)-\($0)" }).first { !taken.contains($0) } ?? UUID().uuidString
    }

    public func remove(_ theme: Theme) throws {
        guard theme.origin == .custom else { return }
        try FileManager.default.removeItem(at: location(of: theme))
    }

    private func location(of theme: Theme) -> URL {
        customFolder.appending(path: theme.fileName + ".json")
    }

    private func load(from folder: URL, origin: Theme.Origin) -> [Theme] {
        let files = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
        return files
            .filter { $0.pathExtension == "json" }
            .compactMap { file in
                try? Theme(
                    data: Data(contentsOf: file), origin: origin,
                    fileName: file.deletingPathExtension().lastPathComponent)
            }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }
}
