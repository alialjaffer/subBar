import SubbarCore
import SubbarDesign
import SwiftUI
import WidgetKit

package struct ChargesView: View {
    private let entry: SubbarEntry
    private let family: WidgetFamily

    package init(entry: SubbarEntry, family: WidgetFamily) {
        self.entry = entry
        self.family = family
    }

    package var body: some View {
        WidgetSurface(entry: entry) { snapshot in
            switch family {
            case .systemSmall:
                VStack(alignment: .leading, spacing: 0) {
                    MonthTotal(snapshot: snapshot, day: entry.today)
                    Spacer(minLength: 8)
                    rows(snapshot, limit: 1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            case .systemMedium:
                HStack(alignment: .top, spacing: 18) {
                    MonthTotal(snapshot: snapshot, day: entry.today).frame(width: 112, alignment: .leading)
                    VStack(spacing: 10) { rows(snapshot, limit: 3) }
                }
                .frame(maxHeight: .infinity, alignment: .top)
            default:
                VStack(alignment: .leading, spacing: 12) {
                    MonthTotal(snapshot: snapshot, day: entry.today)
                    WidgetMonth(snapshot: snapshot, entry: entry)
                }
            }
        }
    }

    private func rows(_ snapshot: WidgetSnapshot, limit: Int) -> some View {
        ForEach(snapshot.nextCharges(from: entry.today, limit: limit)) { charge in
            NextCharge(charge: charge, snapshot: snapshot, entry: entry, showsPrice: family != .systemSmall)
        }
    }
}

private struct MonthTotal: View {
    let snapshot: WidgetSnapshot
    let day: CalendarDay

    @Environment(\.palette) private var palette

    var body: some View {
        let month = day.calendarMonth
        let total = snapshot.subscriptions.charges(in: month).total(using: snapshot.converter)
        VStack(alignment: .leading, spacing: 1) {
            Text(MoneyFormat(main: snapshot.mainCurrency).string(total.amount, in: snapshot.mainCurrency))
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(palette.headline)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text("Due in \(month.name)").themedLabel(size: 11).foregroundStyle(palette.secondaryText)
        }
    }
}

private struct NextCharge: View {
    let charge: Charge
    let snapshot: WidgetSnapshot
    let entry: SubbarEntry
    let showsPrice: Bool

    @Environment(\.palette) private var palette

    var body: some View {
        HStack(spacing: 9) {
            WidgetIcon(subscription: charge.subscription, entry: entry, size: 28)
            VStack(alignment: .leading, spacing: 0) {
                Text(charge.subscription.name).font(.system(size: 12, weight: .semibold))
                Text(charge.day == entry.today ? "Today" : charge.day.shortLabel)
                    .font(.system(size: 10.5))
                    .foregroundStyle(palette.secondaryText)
            }
            if showsPrice {
                Spacer(minLength: 4)
                Text(price).font(.system(size: 12, weight: .semibold)).monospacedDigit()
            }
        }
        .lineLimit(1)
    }

    private var price: String {
        let subscription = charge.subscription
        let format = MoneyFormat(main: snapshot.mainCurrency)
        guard let converted = snapshot.converter.price(of: subscription) else {
            return format.string(subscription.price, in: subscription.currency)
        }
        return format.string(converted, in: snapshot.mainCurrency)
    }
}

private struct WidgetMonth: View {
    let snapshot: WidgetSnapshot
    let entry: SubbarEntry

    @Environment(\.palette) private var palette

    var body: some View {
        let month = entry.today.calendarMonth
        let charges = Dictionary(grouping: snapshot.subscriptions.charges(in: month), by: \.day)
        VStack(spacing: 4) {
            HStack(spacing: 0) {
                ForEach(WeekdayLabels.short(startingOn: snapshot.firstWeekday), id: \.self) { label in
                    Text(label)
                        .themedLabel(size: 10, weight: .medium)
                        .foregroundStyle(palette.mutedText)
                        .frame(maxWidth: .infinity)
                }
            }
            ForEach(month.weeks(startingOn: snapshot.firstWeekday), id: \.first) { week in
                HStack(spacing: 0) {
                    ForEach(week, id: \.self) { day in
                        cell(day, charges: charges[day] ?? [], isInMonth: day.calendarMonth == month)
                            .frame(maxWidth: .infinity)
                            .frame(minHeight: 30, maxHeight: .infinity)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func cell(_ day: CalendarDay, charges: [Charge], isInMonth: Bool) -> some View {
        let isToday = day == entry.today
        if let first = charges.first {
            WidgetIcon(subscription: first.subscription, entry: entry, size: 25)
                .overlay(alignment: .bottomTrailing) {
                    Text(String(day.day))
                        .font(.system(size: 8, weight: .semibold))
                        .foregroundStyle(isToday ? palette.accentText : palette.text)
                        .padding(.horizontal, 3)
                        .frame(minWidth: 13, minHeight: 12)
                        .background(isToday ? palette.accent : palette.badge, in: palette.shape(100))
                        .offset(x: 6, y: 4)
                }
        } else {
            Text(String(day.day))
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(
                    isToday ? palette.accentText : isInMonth ? palette.text : palette.mutedText.opacity(0.55))
                .frame(width: 24, height: 24)
                .background(isToday ? palette.accent : .clear, in: palette.shape(12))
        }
    }
}
