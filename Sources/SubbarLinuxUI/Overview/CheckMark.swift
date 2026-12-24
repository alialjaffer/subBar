import GtkKit

@MainActor
func checkMark(size: Double, color: RGBA) -> Canvas {
    Canvas { cr, width, height in
        cr.move(toX: width * 0.16, y: height * 0.52)
        cr.line(toX: width * 0.42, y: height * 0.8)
        cr.line(toX: width * 0.84, y: height * 0.2)
        cr.stroke(color: color, width: max(1.6, width * 0.24), cap: .round)
    }
    .sizeRequest(width: Int(size.rounded(.up)), height: Int(size.rounded(.up)))
}
