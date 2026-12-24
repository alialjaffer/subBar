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
        let brightness = (0..<width * height).map { index -> UInt8 in
            let red = 299 * Int(pixels[index * 4])
            let green = 587 * Int(pixels[index * 4 + 1])
            let blue = 114 * Int(pixels[index * 4 + 2])
            return UInt8((red + green + blue) / 1000)
        }
        let (low, high) = darkestAndLightest(brightness)
        let range = max(high - low, 1)
        let isLight = (edgeBrightness(brightness, width: width, height: height) - low) / range > 0.5
        let amounts = (0...255).map { value -> Double in
            let level = min(max((Double(value) - low) / range, 0), 1)
            return pow(isLight ? 1 - level : level, 0.6)
        }
        for (index, value) in brightness.enumerated() {
            let amount = amounts[Int(value)]
            let alpha = Double(pixels[index * 4 + 3]) / 255
            pixels[index * 4] = mix(shadow.red, highlight.red, amount, alpha)
            pixels[index * 4 + 1] = mix(shadow.green, highlight.green, amount, alpha)
            pixels[index * 4 + 2] = mix(shadow.blue, highlight.blue, amount, alpha)
        }
    }

    private func darkestAndLightest(_ brightness: [UInt8]) -> (Double, Double) {
        var counts = [Int](repeating: 0, count: 256)
        for value in brightness { counts[Int(value)] += 1 }
        let ignored = brightness.count / 50
        func edge(_ values: some Sequence<Int>) -> Double {
            var passed = 0
            for value in values {
                passed += counts[value]
                if passed > ignored { return Double(value) }
            }
            return 0
        }
        return (edge(0...255), edge((0...255).reversed()))
    }

    private func edgeBrightness(_ brightness: [UInt8], width: Int, height: Int) -> Double {
        let insetX = width / 12, insetY = height / 12
        let samples = [
            (width / 2, insetY), (width / 2, height - 1 - insetY), (insetX, height / 2), (width - 1 - insetX, height / 2),
        ]
        let values = samples.map { Double(brightness[$0.1 * width + $0.0]) }.sorted()
        return (values[1] + values[2]) / 2
    }

    private func mix(_ from: UInt8, _ to: UInt8, _ amount: Double, _ alpha: Double) -> UInt8 {
        UInt8((Double(from) + (Double(to) - Double(from)) * amount) * alpha)
    }
}
