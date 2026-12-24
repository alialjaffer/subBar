import AppKit
import CoreText
import SubbarCore
import SwiftUI

package enum Typeface {
    package static let installed = NSFontManager.shared.availableFontFamilies.filter { !$0.hasPrefix(".") }

    package static func font(_ family: String, size: CGFloat, weight: Font.Weight, isTitle: Bool = false) -> Font {
        switch family {
        case "System": .system(size: size, weight: weight)
        case "Serif": .system(size: size, weight: weight, design: .serif)
        case "Rounded": .system(size: size, weight: weight, design: .rounded)
        case "Monospaced": .system(size: size, weight: weight, design: .monospaced)
        default: bundled(family, size, weight, isTitle: isTitle) ?? installed(family, size, weight)
            ?? .system(size: size, weight: weight)
        }
    }

    private static func bundled(_ family: String, _ size: CGFloat, _ weight: Font.Weight, isTitle: Bool) -> Font? {
        guard let base = descriptors[family] else { return nil }
        var axes = [axisTag("wght"): family == "Fraunces" ? weight.axisValue : min(weight.axisValue, 700)]
        if family == "Fraunces" {
            axes[axisTag("SOFT")] = 90
            axes[axisTag("WONK")] = isTitle ? 1 : 0
            axes[axisTag("opsz")] = min(max(size, 9), 144)
        }
        let attributes = [kCTFontVariationAttribute: axes] as CFDictionary
        return Font(CTFontCreateWithFontDescriptor(CTFontDescriptorCreateCopyWithAttributes(base, attributes), size, nil))
    }

    private static func installed(_ family: String, _ size: CGFloat, _ weight: Font.Weight) -> Font? {
        NSFontManager.shared
            .font(withFamily: family, traits: [], weight: weight.managerValue, size: size)
            .map { Font($0 as CTFont) }
    }

    private static func axisTag(_ name: String) -> UInt32 {
        name.utf8.reduce(0) { $0 << 8 | UInt32($1) }
    }

    nonisolated(unsafe) private static let descriptors: [String: CTFontDescriptor] = {
        let folder = Bundle.main.bundleURL.appending(path: "Contents/Resources/Fonts")
        let files = ["Fraunces": "Fraunces", "Karla": "Karla", "Spline Sans Mono": "SplineSansMono"]
        return files.compactMapValues { name in
            let file = folder.appending(path: name + ".ttf") as CFURL
            return (CTFontManagerCreateFontDescriptorsFromURL(file) as? [CTFontDescriptor])?.first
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

    fileprivate var managerValue: Int {
        switch self {
        case .medium: 6
        case .semibold: 8
        case .bold, .heavy, .black: 9
        default: 5
        }
    }
}
