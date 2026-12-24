import SwiftUI

struct MeterBar: View {
    private static let segment: CGFloat = 4
    private static let gap: CGFloat = 2

    let fraction: Double
    let tint: Color

    @Environment(\.palette) private var palette

    var body: some View {
        GeometryReader { proxy in
            if palette.style.meters == .blocks {
                segments(width: proxy.size.width)
            } else {
                Capsule().fill(palette.control)
                Capsule().fill(tint).frame(width: proxy.size.width * fraction)
            }
        }
        .frame(height: palette.style.meters == .blocks ? 7 : 5)
    }

    private func segments(width: CGFloat) -> some View {
        let count = max(1, Int((width + Self.gap) / (Self.segment + Self.gap)))
        let lit = Int((Double(count) * fraction).rounded(.up))
        return HStack(spacing: Self.gap) {
            ForEach(0..<count, id: \.self) { index in
                Rectangle().fill(index < lit ? tint : palette.border).frame(width: Self.segment)
            }
        }
        .transformEffect(CGAffineTransform(a: 1, b: 0, c: -0.35, d: 1, tx: 2.4, ty: 0))
    }
}
