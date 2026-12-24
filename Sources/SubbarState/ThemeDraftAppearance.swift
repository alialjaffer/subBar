import SubbarCore

package extension ThemeDraft {
    mutating func addVersion(_ appearance: Theme.Appearance) {
        let other: Theme.Appearance = appearance == .light ? .dark : .light
        self[appearance] = self[other]
    }

    var hasBothAppearances: Bool {
        content.light != nil && content.dark != nil
    }

    func missingAppearance() -> Theme.Appearance? {
        if content.light == nil { return .light }
        return content.dark == nil ? .dark : nil
    }
}
