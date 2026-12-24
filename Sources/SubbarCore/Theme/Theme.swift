import Foundation

public struct ThemeColors: Codable, Hashable, Sendable {
    public let background: HexColor
    public let card: HexColor
    public let cardEdge: HexColor
    public let border: HexColor
    public let control: HexColor
    public let badge: HexColor
    public let text: HexColor
    public let secondaryText: HexColor
    public let mutedText: HexColor
    public let accent: HexColor
    public let accentText: HexColor
    public let good: HexColor
    public let warning: HexColor
    public let critical: HexColor
}

public struct Theme: Identifiable, Hashable, Sendable {
    public enum Origin: String, Sendable {
        case stock, custom
    }

    public enum Appearance: Sendable {
        case light, dark
    }

    public let origin: Origin
    public let name: String
    let fileName: String
    private let light: ThemeColors?
    private let dark: ThemeColors?

    public var id: String { "\(origin.rawValue)/\(fileName)" }

    public var onlyAppearance: Appearance? {
        if light == nil { return .dark }
        return dark == nil ? .light : nil
    }

    public func colors(for appearance: Appearance) -> ThemeColors {
        let preferred = appearance == .light ? light : dark
        return (preferred ?? light ?? dark)!
    }

    init(data: Data, origin: Origin, fileName: String? = nil) throws {
        let file: File
        do {
            file = try JSONDecoder().decode(File.self, from: data)
        } catch let error as DecodingError {
            throw ThemeError(error)
        }
        let name = file.name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, name.count <= 40 else { throw ThemeError.badName }
        guard file.light != nil || file.dark != nil else { throw ThemeError.noColors }
        self.origin = origin
        self.name = name
        self.fileName = fileName ?? Self.slug(name)
        light = file.light
        dark = file.dark
    }

    func encoded() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(File(name: name, light: light, dark: dark))
    }

    private static func slug(_ name: String) -> String {
        let words = name.lowercased().split { !$0.isLetter && !$0.isNumber }
        return words.isEmpty ? "theme" : words.joined(separator: "-")
    }

    private struct File: Codable {
        let name: String
        let light: ThemeColors?
        let dark: ThemeColors?
    }
}

public enum ThemeError: LocalizedError, Equatable {
    case notATheme, tooLarge, badName, noColors
    case missing(String)
    case badColor(String, value: String)

    init(_ error: DecodingError) {
        func path(_ keys: [any CodingKey]) -> String { keys.map(\.stringValue).joined(separator: ".") }
        switch error {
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
        case .badColor(let key, let value): "\"\(key)\" must look like #1A2B3C. Found \(value)."
        }
    }
}
