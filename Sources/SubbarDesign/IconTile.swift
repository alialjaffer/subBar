import SwiftUI

package struct IconTile: View {
    private let name: String
    private let image: Image?
    private let size: CGFloat
    private let isThemed: Bool
    private let isRound: Bool

    @Environment(\.palette) private var palette

    package init(name: String, image: Image?, size: CGFloat, isThemed: Bool = false, isRound: Bool = false) {
        self.name = name
        self.image = image
        self.size = size
        self.isThemed = isThemed
        self.isRound = isRound
    }

    package var body: some View {
        artwork
            .frame(width: size, height: size)
            .clipShape(shape)
            .overlay(shape.strokeBorder(.black.opacity(0.08), lineWidth: 0.5))
            .accessibilityHidden(true)
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: size * (isRound ? 0.5 : 0.23), style: isRound ? .circular : .continuous)
    }

    @ViewBuilder
    private var artwork: some View {
        if let image {
            image.resizable().interpolation(.high).scaledToFill()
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
