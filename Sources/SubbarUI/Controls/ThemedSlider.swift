import SubbarDesign
import SwiftUI

struct ThemedSlider: View {
    let label: String
    @Binding var value: Double
    let range: ClosedRange<Double>

    @Environment(\.palette) private var palette

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(label).themedText(size: 11.5).foregroundStyle(palette.secondaryText)
            GeometryReader { proxy in
                let travel = proxy.size.width - 16
                let position = (value - range.lowerBound) / (range.upperBound - range.lowerBound)
                ZStack(alignment: .leading) {
                    Capsule().fill(palette.control).overlay(Capsule().strokeBorder(palette.border, lineWidth: 1))
                        .frame(height: 6)
                    Capsule().fill(palette.highlight).frame(width: 8 + travel * position, height: 6)
                    Circle().fill(palette.accent).frame(width: 16, height: 16).offset(x: travel * position)
                }
                .frame(maxHeight: .infinity)
                .contentShape(.rect)
                .gesture(DragGesture(minimumDistance: 0).onChanged { drag in
                    let share = min(max((drag.location.x - 8) / travel, 0), 1)
                    value = range.lowerBound + share * (range.upperBound - range.lowerBound)
                })
            }
            .frame(height: 18)
        }
        .accessibilityRepresentation { Slider(value: $value, in: range) { Text(label) } }
    }
}
