import AppKit
import SubbarCore
import SubbarState
import SwiftUI

extension IconTint {
    package func apply(to image: NSImage) -> NSImage? {
        let result = image.withPixels { context, pixels, width, height in
            recolor(pixels, width: width, height: height)
            return context.makeImage()
        }
        return result.map { NSImage(cgImage: $0, size: image.size) }
    }
}

extension NSImage {
    fileprivate func withPixels<Result>(
        _ work: (CGContext, UnsafeMutableBufferPointer<UInt8>, Int, Int) -> Result?
    ) -> Result? {
        guard let source = cgImage(forProposedRect: nil, context: nil, hints: nil) else { return nil }
        let width = source.width, height = source.height
        var pixels = [UInt8](repeating: 0, count: width * height * 4)
        return pixels.withUnsafeMutableBytes { buffer in
            guard let context = CGContext(
                data: buffer.baseAddress, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
            else { return nil }
            context.draw(source, in: CGRect(x: 0, y: 0, width: width, height: height))
            return work(context, buffer.bindMemory(to: UInt8.self), width, height)
        }
    }
}

@MainActor
package enum IconEdges {
    private final class Edge {
        let color: Color?
        init(_ color: Color?) { self.color = color }
    }

    private static let known = NSCache<NSImage, Edge>()

    package static func color(of image: NSImage) -> Color? {
        if let edge = known.object(forKey: image) { return edge.color }
        let color = image.withPixels { _, pixels, width, height in
            IconEdge.color(of: UnsafeBufferPointer(pixels), width: width, height: height)
        }
        let edge = Edge(color.map(Color.init))
        known.setObject(edge, forKey: image)
        return edge.color
    }
}

extension NSImage: IconImage {
    public func tinted(_ tint: IconTint) -> Self? {
        tint.apply(to: self) as? Self
    }
}
