import Foundation

public struct ThemeLibrary: Sendable {
    private static let sizeLimit = 64 * 1024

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
        let theme = try Theme(data: Data(contentsOf: file), origin: .custom)
        try FileManager.default.createDirectory(at: customFolder, withIntermediateDirectories: true)
        try theme.encoded().write(to: location(of: theme), options: .atomic)
        return theme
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
