import AppKit

guard CommandLine.arguments.count == 3, let artwork = NSImage(contentsOfFile: CommandLine.arguments[1]) else {
    print("usage: MakeIcon <artwork.svg> <folder.iconset>")
    exit(64)
}

func png(pixels: Int) -> Data {
    let bitmap = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels, bitsPerSample: 8, samplesPerPixel: 4,
        hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    let context = NSGraphicsContext(bitmapImageRep: bitmap)!
    context.imageInterpolation = .high
    NSGraphicsContext.current = context
    artwork.draw(in: NSRect(x: 0, y: 0, width: pixels, height: pixels))
    context.flushGraphics()
    return bitmap.representation(using: .png, properties: [:])!
}

let folder = URL(filePath: CommandLine.arguments[2])
try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
for size in [16, 32, 128, 256, 512] {
    try png(pixels: size).write(to: folder.appending(path: "icon_\(size)x\(size).png"))
    try png(pixels: size * 2).write(to: folder.appending(path: "icon_\(size)x\(size)@2x.png"))
}
