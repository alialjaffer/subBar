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

func wash(_ hex: UInt32, at center: NSPoint, reach: CGFloat, opacity: CGFloat) {
    let shade = color(hex)
    NSGradient(colors: [
        shade.withAlphaComponent(opacity), shade.withAlphaComponent(opacity * 0.45), shade.withAlphaComponent(0),
    ])!.draw(fromCenter: center, radius: 0, toCenter: center, radius: reach, options: [])
}

func drawIcon() {
    let plate = rounded(NSRect(x: 100, y: 100, width: 824, height: 824), 186)
    withShadow(24, 12, 0.28) { color(0xFFF9F2).setFill(); plate.fill() }
    NSGraphicsContext.saveGraphicsState()
    plate.addClip()
    wash(0xF4ACB7, at: NSPoint(x: 900, y: 900), reach: 700, opacity: 1)
    wash(0xFFD9C4, at: NSPoint(x: 120, y: 720), reach: 620, opacity: 1)
    wash(0xBFD3C8, at: NSPoint(x: 880, y: 160), reach: 620, opacity: 1)
    wash(0xC9B6E0, at: NSPoint(x: 140, y: 120), reach: 600, opacity: 1)
    NSGraphicsContext.restoreGraphicsState()

    let page = NSRect(x: 262, y: 252, width: 500, height: 470)
    withShadow(44, 18, 0.24) { color(0xFFFDFA).setFill(); rounded(page, 92).fill() }
    color(0x3B3144).setFill()
    for x in [392, 632] as [CGFloat] { rounded(NSRect(x: x - 16, y: 676, width: 32, height: 100), 16).fill() }

    let pigments: [Int: UInt32] = [1: 0xF4ACB7, 5: 0x7FA88F, 6: 0x9F86C0]
    for index in 0..<9 {
        color(pigments[index] ?? 0xEEE6E3).setFill()
        rounded(
            NSRect(x: 334 + CGFloat(index % 3) * 130, y: 540 - CGFloat(index / 3) * 112, width: 96, height: 84), 30
        ).fill()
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
