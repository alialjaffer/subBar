import Testing
@testable import SubbarCore

@Suite struct IconEdgeTests {
    private func color(_ pixel: (Int, Int) -> [UInt8]) -> HexColor? {
        let size = 100
        let pixels = (0..<size * size).flatMap { pixel($0 % size, $0 / size) }
        return pixels.withUnsafeBufferPointer { IconEdge.color(of: $0, width: size, height: size) }
    }

    @Test func aBrightRimIsIgnored() {
        let found = color { x, y in
            min(x, y, 99 - x, 99 - y) < 3 ? [200, 200, 200, 255] : [20, 18, 16, 255]
        }
        #expect(found?.text == "#141210")
    }

    @Test func aPatternedOrClearEdgeKeepsTheIconAsItIs() {
        #expect(color { x, _ in [UInt8(x * 2), 0, 0, 255] } == nil)
        #expect(color { _, _ in [0, 0, 0, 0] } == nil)
    }
}
