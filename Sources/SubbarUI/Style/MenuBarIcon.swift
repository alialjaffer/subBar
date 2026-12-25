import AppKit

public enum MenuBarIcon {
    @MainActor public static let periscope: NSImage = {
        let image = NSImage(size: NSSize(width: 14, height: 17), flipped: true) { _ in
            NSColor.black.set()
            face.fill()
            lens.fill()
            NSBezierPath(roundedRect: NSRect(x: 0, y: 12, width: 8, height: 2), xRadius: 0.8, yRadius: 0.8).fill()
            NSBezierPath(rect: NSRect(x: 1, y: 15, width: 6, height: 2)).fill()
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = "subBar"
        return image
    }()

    private static var face: NSBezierPath {
        let path = NSBezierPath()
        path.windingRule = .evenOdd
        path.move(to: NSPoint(x: 1, y: 11))
        path.appendArc(from: NSPoint(x: 1, y: 1.5), to: NSPoint(x: 9, y: 1.5), radius: 5)
        path.line(to: NSPoint(x: 9, y: 1.5))
        path.line(to: NSPoint(x: 9, y: 7))
        path.appendArc(from: NSPoint(x: 7, y: 7), to: NSPoint(x: 7, y: 11), radius: 0.9)
        path.line(to: NSPoint(x: 7, y: 11))
        path.close()
        for x in [2.75, 5.75] {
            path.appendOval(in: NSRect(x: x, y: 4.75, width: 1.5, height: 1.5))
        }
        path.move(to: NSPoint(x: 3.75, y: 7.2))
        path.curve(
            to: NSPoint(x: 6.25, y: 7.2), controlPoint1: NSPoint(x: 4.2, y: 8.6),
            controlPoint2: NSPoint(x: 5.8, y: 8.6))
        path.line(to: NSPoint(x: 5.6, y: 6.95))
        path.curve(
            to: NSPoint(x: 4.4, y: 6.95), controlPoint1: NSPoint(x: 5.3, y: 7.65),
            controlPoint2: NSPoint(x: 4.7, y: 7.65))
        path.close()
        return path
    }

    private static var lens: NSBezierPath {
        let path = NSBezierPath(roundedRect: NSRect(x: 10, y: 0, width: 4, height: 8), xRadius: 1.5, yRadius: 1.5)
        path.windingRule = .evenOdd
        path.appendRoundedRect(NSRect(x: 11.5, y: 2, width: 1, height: 4), xRadius: 0.5, yRadius: 0.5)
        return path
    }
}
