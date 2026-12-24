import SubbarCore
import SubbarDesign
import SwiftUI

struct CalendarCard: View {
    let model: OverviewModel
    let charges: [Charge]
    let onEdit: (Subscription) -> Void
    let onAdd: (CalendarDay) -> Void
    let onDrop: (ChargeDrag, CalendarDay) -> Bool

    @AppStorage(PreferenceKey.firstWeekday) private var firstWeekday = PreferenceDefault.firstWeekday
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.palette) private var palette

    var body: some View {
        VStack(spacing: 10) {
            monthBar
            weekdayRow
            MonthGrid(
                model: model, charges: charges, firstWeekday: firstWeekday, onEdit: onEdit, onAdd: onAdd,
                onDrop: onDrop)
                .id(model.month)
                .transition(pageTransition)
        }
        .padding(.horizontal, 14)
        .padding(.top, palette.style.calendar == .notebook ? 20 : 12)
        .padding(.bottom, 12)
        .clipped()
        .background { CardBackground() }
        .overlay(alignment: .top) {
            if palette.style.calendar == .notebook { SpiralBinding().offset(y: -8) }
        }
        .animation(.spring(duration: 0.28, bounce: 0.12), value: model.month)
    }

    private var monthBar: some View {
        HStack(spacing: 5) {
            Button { model.show(model.today.calendarMonth) } label: {
                HStack(spacing: 5) {
                    Text(model.month.name)
                    Text(String(model.month.year)).foregroundStyle(palette.mutedText)
                }
                .themedLabel(size: 16, weight: .semibold)
            }
            .buttonStyle(.plain)
            .help("Go to the current month")
            Spacer()
            IconButton(label: "Previous month", systemImage: "chevron.left") {
                model.show(model.month.adding(months: -1))
            }
            IconButton(label: "Next month", systemImage: "chevron.right") {
                model.show(model.month.adding(months: 1))
            }
        }
        .padding(.leading, 5)
    }

    private var weekdayRow: some View {
        HStack(spacing: 0) {
            ForEach(WeekdayLabels.short(startingOn: firstWeekday), id: \.self) { label in
                Text(label)
                    .themedLabel(size: 10.5, weight: .medium)
                    .foregroundStyle(palette.mutedText)
                    .frame(maxWidth: .infinity)
            }
        }
    }

    private var pageTransition: AnyTransition {
        if reduceMotion { return .opacity }
        let incoming: Edge = model.isMovingForward ? .trailing : .leading
        return .push(from: incoming)
    }
}

private struct CardBackground: View {
    @Environment(\.palette) private var palette

    var body: some View {
        ZStack {
            if palette.style.calendar == .notebook {
                page(palette.cardEdge).padding(.horizontal, 7).offset(y: 8)
                page(palette.cardEdge).padding(.horizontal, 3).offset(y: 4)
            }
            if palette.style.calendar == .poster {
                palette.shape(16).fill(palette.accent).offset(x: 5, y: 5)
            }
            page(palette.card)
        }
        .compositingGroup()
        .shadow(color: .black.opacity(0.09), radius: 12, y: 6)
    }

    private func page(_ fill: Color) -> some View {
        let shape = palette.shape(18)
        return shape.fill(fill).overlay(shape.strokeBorder(
                palette.style.calendar == .poster ? palette.outline ?? palette.border : palette.border,
                lineWidth: palette.style.calendar == .poster ? 1.5 : 1))
    }
}

private struct SpiralBinding: View {
    private let metal = LinearGradient(
        colors: [Color(hex: 0x8E8E92), Color(hex: 0xF4F4F6), Color(hex: 0xA6A6AA), Color(hex: 0x6E6E73)],
        startPoint: .leading, endPoint: .trailing)

    var body: some View {
        HStack(spacing: 0) {
            ForEach(0..<12, id: \.self) { _ in
                ZStack(alignment: .bottom) {
                    Circle().fill(.black.opacity(0.28)).frame(width: 9, height: 9).offset(y: 1)
                    Capsule().fill(metal).frame(width: 5.5, height: 19)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding(.horizontal, 20)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
