import SubbarCore
import SwiftUI
import WidgetKit

package struct ChargesWidget: Widget {
    package init() {}

    package var body: some WidgetConfiguration {
        StaticConfiguration(kind: WidgetKind.charges, provider: SubbarProvider()) { entry in
            FamilyReader { ChargesView(entry: entry, family: $0) }
        }
        .configurationDisplayName("Charges")
        .description("This month's total and what is due next.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

package struct LimitsWidget: Widget {
    package init() {}

    package var body: some WidgetConfiguration {
        StaticConfiguration(kind: WidgetKind.limits, provider: SubbarProvider()) { entry in
            FamilyReader { LimitsView(entry: entry, family: $0) }
        }
        .configurationDisplayName("AI limits")
        .description("What is left of your AI plans.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

private struct FamilyReader<Content: View>: View {
    @ViewBuilder let content: (WidgetFamily) -> Content

    @Environment(\.widgetFamily) private var family

    var body: some View {
        content(family)
    }
}
