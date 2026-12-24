import AppKit
import SubbarCore
import SubbarState

extension IconTint {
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
}

extension NSImage: IconImage {
    public func tinted(_ tint: IconTint) -> Self? {
        tint.apply(to: self) as? Self
    }
}
