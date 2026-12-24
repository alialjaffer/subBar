import CFontconfig

public enum SystemFonts {
    public static let installed: [String] = families()

    public static func families() -> [String] {
        _ = FcInit()
        var names = Set<String>()
        for set in [FcSetSystem, FcSetApplication] {
            guard let fonts = FcConfigGetFonts(nil, set) else { continue }
            for index in 0..<Int(fonts.pointee.nfont) {
                guard let pattern = fonts.pointee.fonts[index] else { continue }
                var value: UnsafeMutablePointer<FcChar8>? = nil
                guard FcPatternGetString(pattern, "family", 0, &value) == FcResultMatch, let value else { continue }
                let name = String(cString: UnsafeRawPointer(value).assumingMemoryBound(to: CChar.self))
                if !name.isEmpty, !name.hasPrefix(".") {
                    names.insert(name)
                }
            }
        }
        return names.sorted { $0.localizedStandardCompare($1) == .orderedAscending }
    }
}
