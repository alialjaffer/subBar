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

func paint(_ hex: UInt32, _ rect: CGRect, seed: Int, opacity: CGFloat = 1) {
    let context = NSGraphicsContext.current!.cgContext
    let stroke = BrushStroke(seed: seed)
    context.saveGState()
    context.addPath(stroke.path(in: rect).cgPath)
    context.setFillColor(color(hex).withAlphaComponent(opacity).cgColor)
    context.fillPath()
    context.addPath(stroke.path(in: rect).cgPath)
    context.clip()
    context.addPath(stroke.bristles(in: rect).cgPath)
    context.setStrokeColor(NSColor.white.withAlphaComponent(0.28).cgColor)
    context.setLineWidth(4)
    context.strokePath()
    context.restoreGState()
}

func drawIcon() {
    let plate = rounded(NSRect(x: 100, y: 100, width: 824, height: 824), 186)
    withShadow(24, 12, 0.28) { color(0xFFF9F2).setFill(); plate.fill() }

    NSGraphicsContext.saveGraphicsState()
    plate.addClip()
    paint(0xFFE5D9, CGRect(x: 40, y: 700, width: 700, height: 170), seed: 12)
    paint(0xD8E2DC, CGRect(x: 470, y: 590, width: 560, height: 160), seed: 13)
    paint(0xFFCAD4, CGRect(x: 20, y: 500, width: 760, height: 170), seed: 14)
    paint(0xF4ACB7, CGRect(x: 560, y: 470, width: 420, height: 70), seed: 15, opacity: 0.8)
    paint(0xC9BEDD, CGRect(x: 60, y: 170, width: 900, height: 150), seed: 16, opacity: 0.7)
    NSGraphicsContext.restoreGraphicsState()

    let page = NSRect(x: 262, y: 262, width: 500, height: 470)
    withShadow(40, 16, 0.22) { color(0xFFFDFA).setFill(); rounded(page, 86).fill() }
    color(0x3B3144).setFill()
    for x in [392, 632] as [CGFloat] { rounded(NSRect(x: x - 15, y: 690, width: 30, height: 92), 15).fill() }

    let pigments: [Int: UInt32] = [1: 0xF4ACB7, 5: 0x7FA88F, 6: 0x9F86C0]
    for index in 0..<9 {
        let spot = CGRect(
            x: 326 + CGFloat(index % 3) * 132, y: 552 - CGFloat(index / 3) * 112, width: 108, height: 76)
        if let pigment = pigments[index] {
            paint(pigment, spot.insetBy(dx: -8, dy: -8), seed: 40 + index)
        } else {
            color(0xE9E2E0).setFill()
            NSBezierPath(ovalIn: NSRect(x: spot.midX - 19, y: spot.midY - 19, width: 38, height: 38)).fill()
        }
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
