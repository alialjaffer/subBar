import Foundation

package enum IconEdge {
    package static let inset = 0.05
    private static let sampleCount = 48
    private static let tolerance = 28

    package static func color(of pixels: UnsafeBufferPointer<UInt8>, width: Int, height: Int) -> HexColor? {
        let samples = (0..<sampleCount).map { index -> [UInt8] in
            let angle = Double(index) / Double(sampleCount) * 2 * .pi
            let x = Int(Double(width - 1) * (0.5 + (0.5 - inset) * cos(angle)))
            let y = Int(Double(height - 1) * (0.5 + (0.5 - inset) * sin(angle)))
            let start = (y * width + x) * 4
            return Array(pixels[start..<start + 4])
        }
        let middle = (0..<4).map { channel in samples.map { $0[channel] }.sorted()[sampleCount / 2] }
        let matching = samples.count { sample in
            zip(sample, middle).allSatisfy { abs(Int($0) - Int($1)) <= tolerance }
        }
        guard middle[3] == 255, matching >= sampleCount * 9 / 10 else { return nil }
        return HexColor(red: middle[0], green: middle[1], blue: middle[2])
    }
}
