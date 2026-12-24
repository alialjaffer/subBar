import AppKit
import Testing
@testable import SubbarCore
@testable import SubbarUI

@Suite struct IconImageTests {
    @Test func anImageTakesATint() throws {
        let space = CGColorSpace(name: CGColorSpace.sRGB)!
        let context = try #require(
            CGContext(
                data: nil, width: 4, height: 4, bitsPerComponent: 8, bytesPerRow: 0, space: space,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        context.setFillColor(CGColor(red: 0, green: 0, blue: 0, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: 2, height: 4))
        context.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
        context.fill(CGRect(x: 2, y: 0, width: 2, height: 4))
        let source = try #require(context.makeImage())
        let image = NSImage(cgImage: source, size: NSSize(width: 4, height: 4))
        let tint = IconTint(shadow: try #require(HexColor("#112233")), highlight: try #require(HexColor("#AABBCC")))
        let tinted = try #require(image.tinted(tint))
        #expect(tinted.size == image.size)
    }
}
