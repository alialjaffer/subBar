import SwiftUI

package struct MeterBar: View {
    private let fraction: Double
    private let tint: Color
    private let track: Color?

    @Environment(\.palette) private var palette

    package init(fraction: Double, tint: Color, track: Color? = nil) {
        self.fraction = fraction
        self.tint = tint
        self.track = track
    }

    package var body: some View {
        GeometryReader { proxy in
            palette.shape(100).fill(track ?? palette.track)
            palette.shape(100).fill(tint).frame(width: proxy.size.width * fraction)
        }
        .frame(height: 5)
    }
}
