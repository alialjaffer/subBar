import Testing
@testable import SubbarCore

@Suite struct IconTintTests {
    @Test func recolorsShadowsAndHighlightsAndKeepsAlpha() throws {
        let shadow = try #require(HexColor("#112233"))
        let highlight = try #require(HexColor("#AABBCC"))
        let tint = IconTint(shadow: shadow, highlight: highlight)
        var pixels = [UInt8](repeating: 0, count: 4 * 4 * 4)
        for index in 0..<16 {
            pixels[index * 4 + 3] = 255
        }
        let white = 15 * 4
        pixels[white] = 255
        pixels[white + 1] = 255
        pixels[white + 2] = 255
        pixels.withUnsafeMutableBufferPointer { buffer in
            tint.recolor(buffer, width: 4, height: 4)
        }
        #expect(Array(pixels[0..<4]) == [shadow.red, shadow.green, shadow.blue, 255])
        #expect(Array(pixels[white..<white + 4]) == [highlight.red, highlight.green, highlight.blue, 255])
    }
}
