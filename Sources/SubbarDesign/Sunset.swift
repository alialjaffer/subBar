import SwiftUI

package struct SunShape: Shape {
    private static let stripes = 6

    package init() {}

    package func path(in rect: CGRect) -> Path {
        let sun = Path(ellipseIn: rect)
        var gaps = Path()
        for index in 0..<Self.stripes {
            let position = 0.46 + Double(index) * 0.095
            let thickness = 0.014 + Double(index) * 0.0085
            gaps.addRect(
                CGRect(
                    x: rect.minX, y: rect.minY + rect.height * position,
                    width: rect.width, height: rect.height * thickness))
        }
        return sun.subtracting(gaps)
    }
}

package struct Sun: View {
    @Environment(\.palette) private var palette

    package init() {}

    package var body: some View {
        SunShape()
            .fill(LinearGradient(colors: [palette.warning, palette.accent], startPoint: .top, endPoint: .bottom))
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

package struct DuskBackground: View {
    @Environment(\.palette) private var palette

    package init() {}

    package var body: some View {
        if let sky = palette.sky {
            LinearGradient(colors: [sky, palette.background], startPoint: .top, endPoint: UnitPoint(x: 0.5, y: 0.55))
        } else {
            palette.background
        }
    }
}
