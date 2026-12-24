import Observation
import SubbarCore
import SubbarLinuxStyle
import SubbarState

@MainActor
@Observable
public final class AppContext {
    public let store: SubscriptionStore
    public let icons: IconLibrary<PixelIcon>
    public let usage: UsageMonitor
    public let currency: CurrencyModel
    public let themes: ThemeModel
    public let updates: UpdateModel
    public var prefersDark = false

    public init(
        store: SubscriptionStore,
        icons: IconLibrary<PixelIcon>,
        usage: UsageMonitor,
        currency: CurrencyModel,
        themes: ThemeModel,
        updates: UpdateModel
    ) {
        self.store = store
        self.icons = icons
        self.usage = usage
        self.currency = currency
        self.themes = themes
        self.updates = updates
    }

    public var appearance: Theme.Appearance {
        ThemeAppearance.resolve(forced: themes.forcedAppearance, prefersDark: prefersDark)
    }

    public var palette: LinuxPalette? {
        themes.current.map { LinuxPalette(theme: $0, appearance: appearance) }
    }

    public var iconTint: IconTint? {
        palette.map { IconTint(shadow: $0.iconTintShadow, highlight: $0.iconTintHighlight) }
    }
}
