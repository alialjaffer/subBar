import AppKit

public enum MenuBarIcon {
    @MainActor public static let periscope: NSImage = {
        let image = NSImage(size: NSSize(width: 22, height: 17), flipped: true) { _ in
            NSColor.black.set()
            scope.stroke()
            NSBezierPath(roundedRect: NSRect(x: 13, y: 0.5, width: 3.4, height: 5.2), xRadius: 1.3, yRadius: 1.3).fill()
            water.stroke()
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = "subBar"
        return image
    }()

    private static var scope: NSBezierPath {
        let path = NSBezierPath()
        path.lineWidth = 2.7
        path.move(to: NSPoint(x: 8.6, y: 12.1))
        path.appendArc(from: NSPoint(x: 8.6, y: 3.1), to: NSPoint(x: 13.4, y: 3.1), radius: 2.9)
        path.line(to: NSPoint(x: 13.4, y: 3.1))
        return path
    }

    private static var water: NSBezierPath {
        let path = NSBezierPath()
        path.lineWidth = 1.8
        path.lineCapStyle = .round
        path.move(to: NSPoint(x: 1.6, y: 14.6))
        for wave in 0..<4 {
            let start = 1.6 + 4.7 * Double(wave)
            let peak = wave.isMultiple(of: 2) ? 13.2 : 16
            path.curve(
                to: NSPoint(x: start + 4.7, y: 14.6), controlPoint1: NSPoint(x: start + 1.57, y: peak),
                controlPoint2: NSPoint(x: start + 3.13, y: peak))
        }
        return path
    }
}
