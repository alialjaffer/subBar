import AppKit

func color(_ hex: UInt32) -> NSColor {
    NSColor(
        srgbRed: CGFloat(hex >> 16 & 0xFF) / 255, green: CGFloat(hex >> 8 & 0xFF) / 255,
        blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
}

func rounded(_ rect: NSRect, _ radius: CGFloat) -> NSBezierPath {
    NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius)
}

func withShadow(_ blur: CGFloat, _ offset: CGFloat, _ opacity: CGFloat, _ draw: () -> Void) {
    NSGraphicsContext.saveGraphicsState()
    let shadow = NSShadow()
    shadow.shadowBlurRadius = blur
    shadow.shadowOffset = NSSize(width: 0, height: -offset)
    shadow.shadowColor = .black.withAlphaComponent(opacity)
    shadow.set()
    draw()
    NSGraphicsContext.restoreGraphicsState()
}

func drawIcon() {
    let plate = rounded(NSRect(x: 100, y: 100, width: 824, height: 824), 186)
    withShadow(24, 12, 0.3) { color(0x2B2B30).setFill(); plate.fill() }
    NSGradient(starting: color(0x3A3A42), ending: color(0x151518))!.draw(in: plate, angle: -90)

    color(0xBFC0C7).setFill()
    rounded(NSRect(x: 262, y: 236, width: 500, height: 440), 70).fill()
    withShadow(30, 14, 0.35) {
        color(0xFFFFFF).setFill()
        rounded(NSRect(x: 232, y: 266, width: 560, height: 460), 80).fill()
    }

    for column in 0..<5 {
        let x = 300 + CGFloat(column) * 106
        let ring = rounded(NSRect(x: x - 15, y: 682, width: 30, height: 104), 15)
        NSGradient(colors: [color(0x8E8E92), color(0xF7F7F9), color(0x77777C)])!.draw(in: ring, angle: 0)
    }

    let accents: [Int: UInt32] = [1: 0x1ED760, 6: 0xD97757, 8: 0x0061FE]
    for index in 0..<12 {
        let rect = NSRect(
            x: 292 + CGFloat(index % 4) * 118, y: 542 - CGFloat(index / 4) * 104, width: 84, height: 84)
        color(accents[index] ?? 0xE9E9ED).setFill()
        rounded(rect, 24).fill()
    }
}

func png(pixels: Int) -> Data {
    let bitmap = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels, bitsPerSample: 8, samplesPerPixel: 4,
        hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    let context = NSGraphicsContext(bitmapImageRep: bitmap)!
    NSGraphicsContext.current = context
    context.cgContext.scaleBy(x: CGFloat(pixels) / 1024, y: CGFloat(pixels) / 1024)
    drawIcon()
    context.flushGraphics()
    return bitmap.representation(using: .png, properties: [:])!
}

guard CommandLine.arguments.count == 2 else {
    print("usage: MakeIcon <folder.iconset>")
    exit(64)
}
let folder = URL(filePath: CommandLine.arguments[1])
try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
for size in [16, 32, 128, 256, 512] {
    try png(pixels: size).write(to: folder.appending(path: "icon_\(size)x\(size).png"))
    try png(pixels: size * 2).write(to: folder.appending(path: "icon_\(size)x\(size)@2x.png"))
}
