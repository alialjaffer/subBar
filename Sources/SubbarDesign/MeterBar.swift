import SwiftUI

struct MeterBar: View {
    let fraction: Double
    let tint: Color

    @Environment(\.palette) private var palette

    var body: some View {
        GeometryReader { proxy in
            palette.shape(100).fill(palette.style.backdrop != .none ? palette.border : palette.control)
            palette.shape(100).fill(tint).frame(width: proxy.size.width * fraction)
        }
        .frame(height: 5)
    }
}
