import Foundation
#if canImport(CoreGraphics)
import CoreGraphics
#endif

package struct DayCardLayout: Equatable {
    package enum Step: Equatable {
        case move(CGPoint)
        case line(CGPoint)
        case curve(CGPoint, CGPoint, CGPoint)
    }

    package static let rowHeight: CGFloat = 42
    package static let headerHeight: CGFloat = 42
    package static let dayRadius: CGFloat = 19
    private static let padding: CGFloat = 8
    private static let inset: CGFloat = 8
    private static let gap = dayRadius + 9
    private static let fillet: CGFloat = 11
    private static let fullRows = 4
    private static let overhang: CGFloat = 14
    private static let edge: CGFloat = 10
    private static let arc: CGFloat = 0.5523

    package let day: CGPoint
    package let frame: CGRect
    package let rowsHeight: CGFloat

    package init(day: CGPoint, calendar: CGRect, height: CGFloat, count: Int) {
        let chrome = Self.headerHeight + 2 * Self.padding
        let above = day.y - Self.gap - (calendar.minY - Self.overhang)
        let below = height - Self.edge - day.y - Self.gap
        let wanted = count <= Self.fullRows
            ? CGFloat(count) * Self.rowHeight : (CGFloat(Self.fullRows) + 0.5) * Self.rowHeight
        let fitsInCalendar = calendar.maxY - day.y - Self.gap >= wanted + chrome
        let opensUp = !fitsInCalendar && (above >= wanted + chrome || above >= below)
        let room = (opensUp ? above : below) - chrome
        let half = Self.rowHeight / 2
        rowsHeight = wanted <= room
            ? wanted : max(((room - half) / Self.rowHeight).rounded(.down), 1) * Self.rowHeight + half
        self.day = day
        let size = CGSize(width: calendar.width - 2 * Self.inset, height: rowsHeight + chrome)
        let y = opensUp ? day.y - Self.gap - size.height : day.y + Self.gap
        frame = CGRect(origin: CGPoint(x: calendar.minX + Self.inset, y: y), size: size)
    }

    package func scrolls(count: Int) -> Bool { CGFloat(count) * Self.rowHeight > rowsHeight }

    package func outline(corner: CGFloat) -> [Step] {
        let opensUp = frame.maxY < day.y
        let near = opensUp ? frame.maxY : frame.minY
        let far = opensUp ? frame.minY : frame.maxY
        let out: CGFloat = opensUp ? 1 : -1
        let corner = min(corner, frame.height / 2)
        let bend = corner * (1 - Self.arc)
        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }

        func side(_ sign: CGFloat) -> [(CGPoint, CGPoint, CGPoint, CGPoint)] {
            let wall = sign > 0 ? frame.maxX : frame.minX
            let neck = day.x + sign * Self.dayRadius
            let start = point(wall, near - out * corner)
            guard abs(wall - neck) >= corner + Self.fillet else {
                let end = point(neck, near + out * Self.fillet)
                return [(start, point(wall, near), point(neck, near - out * 2), end)]
            }
            let turn = point(wall - sign * corner, near)
            let lead = point(neck + sign * Self.fillet, near)
            let end = point(neck, near + out * Self.fillet)
            return [
                (start, point(wall, near - out * bend), point(wall - sign * bend, near), turn),
                (lead, point(neck, near), point(neck, near), end),
            ]
        }

        var steps: [Step] = [
            .move(point(frame.minX, far + out * corner)),
            .curve(
                point(frame.minX, far + out * bend), point(frame.minX + bend, far), point(frame.minX + corner, far)),
            .line(point(frame.maxX - corner, far)),
            .curve(
                point(frame.maxX - bend, far), point(frame.maxX, far + out * bend),
                point(frame.maxX, far + out * corner)),
        ]
        for (start, first, second, end) in side(1) { steps += [.line(start), .curve(first, second, end)] }
        let radius = Self.dayRadius
        let pull = radius * Self.arc
        steps += [
            .line(point(day.x + radius, day.y)),
            .curve(
                point(day.x + radius, day.y + out * pull), point(day.x + pull, day.y + out * radius),
                point(day.x, day.y + out * radius)),
            .curve(
                point(day.x - pull, day.y + out * radius), point(day.x - radius, day.y + out * pull),
                point(day.x - radius, day.y)),
        ]
        for (start, first, second, end) in side(-1).reversed() { steps += [.line(end), .curve(second, first, start)] }
        steps.append(.line(point(frame.minX, far + out * corner)))
        return steps
    }
}
