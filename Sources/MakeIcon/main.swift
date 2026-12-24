import AppKit
import SubbarDesign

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
    withShadow(24, 12, 0.35) { color(0x160A2B).setFill(); plate.fill() }
    NSGradient(starting: color(0x5A1878), ending: color(0x160A2B))!.draw(in: plate, angle: -90)

    let context = NSGraphicsContext.current!.cgContext
    context.saveGState()
    context.translateBy(x: 0, y: 1024)
    context.scaleBy(x: 1, y: -1)
    context.addPath(SunShape().path(in: CGRect(x: 262, y: 176, width: 500, height: 500)).cgPath)
    context.clip()
    let colors = [color(0xFF3D8B).cgColor, color(0xFFC23C).cgColor] as CFArray
    let gradient = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: colors, locations: [0, 1])!
    context.drawLinearGradient(
        gradient, start: CGPoint(x: 0, y: 676), end: CGPoint(x: 0, y: 176), options: [])
    context.restoreGState()

    let page = NSRect(x: 252, y: 196, width: 520, height: 344)
    color(0xFF3D8B).setFill()
    rounded(page.offsetBy(dx: 26, dy: -26), 64).fill()
    color(0x1F1038).setFill()
    rounded(page, 64).fill()
    color(0x29D9E8).setStroke()
    let outline = rounded(page.insetBy(dx: 9, dy: 9), 55)
    outline.lineWidth = 18
    outline.stroke()

    let accents: [Int: UInt32] = [1: 0xFFC23C, 6: 0xFF3D8B, 3: 0x2DE2D0]
    for index in 0..<8 {
        color(accents[index] ?? 0x4A2C73).setFill()
        rounded(
            NSRect(x: 308 + CGFloat(index % 4) * 108, y: 392 - CGFloat(index / 4) * 116, width: 84, height: 84), 22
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
