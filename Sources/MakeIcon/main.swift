import AppKit
import SubbarCore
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
    let frame = NSRect(x: 100, y: 100, width: 824, height: 824)
    let plate = rounded(frame, 186)
    withShadow(24, 12, 0.35) { color(0x060609).setFill(); plate.fill() }

    NSGraphicsContext.saveGraphicsState()
    plate.addClip()
    let context = NSGraphicsContext.current!
    context.imageInterpolation = .none
    context.cgContext.interpolationQuality = .none
    let planet = Horizon(width: 64, height: 64, center: CGPoint(x: 66, y: -4), radius: 46)
    if let image = planet.image(colors) { context.cgContext.draw(image, in: frame) }
    NSGraphicsContext.restoreGraphicsState()

    let page = NSRect(x: 212, y: 212, width: 420, height: 420)
    color(0x0C0C11).setFill()
    page.fill()
    color(0xF7F4F8).setStroke()
    let outline = NSBezierPath(rect: page.insetBy(dx: 11, dy: 11))
    outline.lineWidth = 22
    outline.stroke()

    let accents: [Int: UInt32] = [1: 0xFFB05C, 5: 0xFF4FC4, 6: 0x35E0C0]
    for index in 0..<9 {
        color(accents[index] ?? 0x3A3946).setFill()
        NSRect(
            x: 270 + CGFloat(index % 3) * 112, y: 494 - CGFloat(index / 3) * 112, width: 80, height: 80
        ).fill()
    }
}

let theme = try Theme.stock(at: URL(filePath: "Resources/Themes/subbar.json"))
let colors = HorizonColors(theme.colors(for: .dark))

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
