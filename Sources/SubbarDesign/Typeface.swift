import AppKit
import CoreText
import SwiftUI

enum Typeface {
    static func display(_ size: CGFloat, weight: Font.Weight = .semibold) -> Font {
        font("Fraunces", size, ["wght": weight.axisValue, "SOFT": 90, "WONK": 1, "opsz": min(max(size, 9), 144)])
            ?? .system(size: size, weight: weight, design: .serif)
    }

    static func text(_ size: CGFloat, weight: Font.Weight) -> Font {
        font("Karla", size, ["wght": weight.axisValue]) ?? .system(size: size, weight: weight)
    }

    static func figure(_ size: CGFloat, weight: Font.Weight) -> Font {
        font("SplineSansMono", size, ["wght": min(weight.axisValue, 700)])
            ?? .system(size: size, weight: weight, design: .monospaced)
    }

    private static func font(_ file: String, _ size: CGFloat, _ axes: [String: CGFloat]) -> Font? {
        guard let base = descriptors[file] else { return nil }
        let variation = Dictionary(uniqueKeysWithValues: axes.map { (axisTag($0.key), $0.value) })
        let attributes = [kCTFontVariationAttribute: variation] as CFDictionary
        return Font(CTFontCreateWithFontDescriptor(CTFontDescriptorCreateCopyWithAttributes(base, attributes), size, nil))
    }

    private static func axisTag(_ name: String) -> UInt32 {
        name.utf8.reduce(0) { $0 << 8 | UInt32($1) }
    }

    nonisolated(unsafe) private static let descriptors: [String: CTFontDescriptor] = {
        let folder = Bundle.main.bundleURL.appending(path: "Contents/Resources/Fonts")
        return ["Fraunces", "Karla", "SplineSansMono"].reduce(into: [:]) { found, name in
            let file = folder.appending(path: name + ".ttf") as CFURL
            found[name] = (CTFontManagerCreateFontDescriptorsFromURL(file) as? [CTFontDescriptor])?.first
        }
    }()
}

extension Font.Weight {
    fileprivate var axisValue: CGFloat {
        switch self {
        case .medium: 500
        case .semibold: 600
        case .bold, .heavy, .black: 700
        default: 400
        }
    }
}
