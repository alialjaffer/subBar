import SubbarCore
import SwiftUI

package struct IconTile: View {
    private let name: String
    private let image: Image?
    private let size: CGFloat
    private let isThemed: Bool
    private let isRound: Bool
    private let edge: Color?

    @Environment(\.palette) private var palette

    package init(name: String, image: Image?, size: CGFloat, isThemed: Bool = false, isRound: Bool = false, edge: Color? = nil) {
        self.name = name
        self.image = image
        self.size = size
        self.isThemed = isThemed
        self.isRound = isRound
        self.edge = edge
    }

    package var body: some View {
        artwork
            .frame(width: size, height: size)
            .clipShape(shape)
            .overlay(shape.strokeBorder(.black.opacity(0.08), lineWidth: 0.5))
            .accessibilityHidden(true)
    }

    private var shape: RoundedRectangle {
        shape(of: size, roundness: roundness)
    }

    private var roundness: Double { isRound ? 0.5 : palette.style.iconRoundness }

    private func shape(of size: CGFloat, roundness: Double) -> RoundedRectangle {
        RoundedRectangle(cornerRadius: size * roundness, style: roundness > 0.35 ? .circular : .continuous)
    }

    @ViewBuilder
    private var artwork: some View {
        if let image {
            if let edge {
                image.resizable().interpolation(.high).scaledToFill()
                    .mask { shape(of: size * (1 - 2 * IconEdge.inset), roundness: max(roundness, 0.23)).padding(size * IconEdge.inset) }
                    .background(edge)
            } else {
                image.resizable().interpolation(.high).scaledToFill()
            }
        } else {
            Text(name.trimmingCharacters(in: .whitespaces).prefix(1).uppercased())
                .themedTitle(size: size * 0.5)
                .foregroundStyle(isThemed ? palette.accent : .white)
                .frame(width: size, height: size)
                .background(initialBackground)
        }
    }

    private var initialBackground: Color {
        if isThemed { return palette.control }
        let palette: [UInt32] = [0x5B6CFF, 0xE8597A, 0x1E9E7A, 0xD9822B, 0x8A5BD6, 0x2F8FCE]
        let seed = name.unicodeScalars.reduce(0) { ($0 + Int($1.value)) % palette.count }
        return Color(hex: palette[seed])
    }
}
