import AppKit
import SubbarCore

package struct IconTint: Hashable, Sendable {
    let shadow: HexColor
    let highlight: HexColor

    package init(shadow: HexColor, highlight: HexColor) {
        self.shadow = shadow
        self.highlight = highlight
    }

    package func apply(to image: NSImage) -> NSImage? {
        guard let source = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else { return nil }
        let width = source.width, height = source.height
        var pixels = [UInt8](repeating: 0, count: width * height * 4)
        let result = pixels.withUnsafeMutableBytes { buffer -> CGImage? in
            guard let context = CGContext(
                data: buffer.baseAddress, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
            else { return nil }
            context.draw(source, in: CGRect(x: 0, y: 0, width: width, height: height))
            recolor(buffer.bindMemory(to: UInt8.self), width: width, height: height)
            return context.makeImage()
        }
        return result.map { NSImage(cgImage: $0, size: image.size) }
    }

    private func recolor(_ pixels: UnsafeMutableBufferPointer<UInt8>, width: Int, height: Int) {
        let brightness = (0..<width * height).map { index in
            0.299 * Double(pixels[index * 4]) + 0.587 * Double(pixels[index * 4 + 1])
                + 0.114 * Double(pixels[index * 4 + 2])
        }
        let sorted = brightness.sorted()
        let low = sorted[sorted.count / 50], high = sorted[sorted.count - 1 - sorted.count / 50]
        let range = max(high - low, 1)
        let edge = edgeBrightness(brightness, width: width, height: height)
        let isLight = (edge - low) / range > 0.5
        for (index, value) in brightness.enumerated() {
            let level = min(max((value - low) / range, 0), 1)
            let amount = pow(isLight ? 1 - level : level, 0.6)
            let alpha = Double(pixels[index * 4 + 3]) / 255
            pixels[index * 4] = mix(shadow.red, highlight.red, amount, alpha)
            pixels[index * 4 + 1] = mix(shadow.green, highlight.green, amount, alpha)
            pixels[index * 4 + 2] = mix(shadow.blue, highlight.blue, amount, alpha)
        }
    }

    private func edgeBrightness(_ brightness: [Double], width: Int, height: Int) -> Double {
        let insetX = width / 12, insetY = height / 12
        let samples = [
            (width / 2, insetY), (width / 2, height - 1 - insetY), (insetX, height / 2), (width - 1 - insetX, height / 2),
        ]
        let values = samples.map { brightness[$0.1 * width + $0.0] }.sorted()
        return (values[1] + values[2]) / 2
    }

    private func mix(_ from: UInt8, _ to: UInt8, _ amount: Double, _ alpha: Double) -> UInt8 {
        UInt8((Double(from) + (Double(to) - Double(from)) * amount) * alpha)
    }
}
