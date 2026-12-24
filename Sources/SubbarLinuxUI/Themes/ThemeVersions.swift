import SubbarCore
import SubbarState

@MainActor
struct Versions: Equatable {
    let hasLight: Bool
    let hasDark: Bool

    init(_ model: ThemeModel) {
        hasLight = model.draft?.content.light != nil
        hasDark = model.draft?.content.dark != nil
    }
}
