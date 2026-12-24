import Foundation
import SubbarCore
import SubbarState

public struct PixelIcon: IconImage, Sendable {
    public let width: Int
    public let height: Int
    public let rgba: Data

    public init?(width: Int, height: Int, rgba: Data) {
        guard width > 0, height > 0, rgba.count == width * height * 4 else { return nil }
        self.width = width
        self.height = height
        self.rgba = rgba
    }

    public init?(data: Data) {
        guard let decoded = PixelDecoder.decode(data) else { return nil }
        self = decoded
    }

    public func tinted(_ tint: IconTint) -> PixelIcon? {
        var pixels = rgba
        pixels.withUnsafeMutableBytes { raw in
            tint.recolor(raw.bindMemory(to: UInt8.self), width: width, height: height)
        }
        return PixelIcon(width: width, height: height, rgba: pixels)
    }
}
