import Foundation

public struct ThemeContent: Codable, Hashable, Sendable {
    static let nameLimit = 40

    public var name: String
    public var style: ThemeStyle
    public var light: ThemeColors?
    public var dark: ThemeColors?
    public var picture: Data?

    init(data: Data) throws {
        do {
            self = try JSONDecoder().decode(ThemeContent.self, from: data)
        } catch let error as DecodingError {
            throw ThemeError(error)
        }
        name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, name.count <= Self.nameLimit else { throw ThemeError.badName }
        guard light != nil || dark != nil else { throw ThemeError.noColors }
    }

    public init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        name = try values.decode(String.self, forKey: .name)
        style = try values.decodeIfPresent(ThemeStyle.self, forKey: .style) ?? ThemeStyle()
        light = try values.decodeIfPresent(ThemeColors.self, forKey: .light)
        dark = try values.decodeIfPresent(ThemeColors.self, forKey: .dark)
        picture = try values.decodeIfPresent(Data.self, forKey: .picture)
    }

    func isSameLook(as other: ThemeContent) -> Bool {
        var renamed = other
        renamed.name = name
        return self == renamed
    }

    func encoded() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(self)
    }
}

public struct Theme: Identifiable, Hashable, Sendable {
    public enum Origin: String, Sendable {
        case stock, custom
    }

    public enum Appearance: Sendable, CaseIterable {
        case light, dark
    }

    public let origin: Origin
    public let content: ThemeContent
    let fileName: String

    public var id: String { "\(origin.rawValue)/\(fileName)" }
    public var name: String { content.name }
    public var style: ThemeStyle { content.style }

    public var onlyAppearance: Appearance? {
        if content.light == nil { return .dark }
        return content.dark == nil ? .light : nil
    }

    public func colors(for appearance: Appearance) -> ThemeColors {
        let preferred = appearance == .light ? content.light : content.dark
        return (preferred ?? content.light ?? content.dark)!
    }

    init(data: Data, origin: Origin, fileName: String? = nil) throws {
        self.init(content: try ThemeContent(data: data), origin: origin, fileName: fileName)
    }

    init(content: ThemeContent, origin: Origin, fileName: String? = nil) {
        self.content = content
        self.origin = origin
        self.fileName = fileName ?? Self.slug(content.name)
    }

    static func slug(_ name: String) -> String {
        let words = name.lowercased().split { !$0.isLetter && !$0.isNumber }
        return words.isEmpty ? "theme" : words.joined(separator: "-")
    }
}

public struct ThemeDraft: Equatable, Sendable {
    public var content: ThemeContent
    let replacing: String?

    public init(editing theme: Theme) {
        content = theme.content
        content.light = content.light?.filled
        content.dark = content.dark?.filled
        replacing = theme.origin == .custom ? theme.fileName : nil
        if theme.origin == .stock { content.name = String("My \(theme.name)".prefix(ThemeContent.nameLimit)) }
    }

    public var theme: Theme {
        Theme(content: content, origin: .custom, fileName: replacing ?? "draft")
    }

    public subscript(appearance: Theme.Appearance) -> ThemeColors? {
        get { appearance == .light ? content.light : content.dark }
        set { if appearance == .light { content.light = newValue } else { content.dark = newValue } }
    }
}

public enum ThemeError: LocalizedError, Equatable {
    case notATheme, tooLarge, badName, noColors
    case missing(String)
    case badColor(String, value: String)
    case badStyle(String)

    init(_ error: DecodingError) {
        func path(_ keys: [any CodingKey]) -> String { keys.map(\.stringValue).joined(separator: ".") }
        switch error {
        case .dataCorrupted(let context) where context.codingPath.first?.stringValue == "style",
             .typeMismatch(_, let context) where context.codingPath.first?.stringValue == "style":
            self = .badStyle(path(context.codingPath))
        case .keyNotFound(let key, let context):
            self = .missing(path(context.codingPath + [key]))
        case .dataCorrupted(let context) where !context.codingPath.isEmpty:
            self = .badColor(path(context.codingPath), value: context.debugDescription)
        case .typeMismatch(_, let context) where !context.codingPath.isEmpty:
            self = .badColor(path(context.codingPath), value: "a value that is not text")
        case .valueNotFound(_, let context) where !context.codingPath.isEmpty:
            self = .missing(path(context.codingPath))
        default:
            self = .notATheme
        }
    }

    public var errorDescription: String? {
        switch self {
        case .notATheme: "This file is not valid JSON."
        case .tooLarge: "This file is too large to be a theme."
        case .badName: "The theme needs a name of 1 to 40 characters."
        case .noColors: "The theme needs a \"light\" or a \"dark\" section."
        case .missing(let key): "The theme has no \"\(key)\"."
        case .badStyle(let key): "Subbar does not know the value of \"\(key)\"."
        case .badColor(let key, let value): "\"\(key)\" must look like #1A2B3C. Found \(value)."
        }
    }
}
