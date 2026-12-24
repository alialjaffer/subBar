import CGtk
import Foundation
import GtkKit
import SubbarCore
import SubbarLinuxStyle
import SubbarState

final class ClippedIconSurface {
    let pointer: OpaquePointer
    let width: Int
    let height: Int

    init?(image: PixelIcon) {
        guard let surface = cairo_image_surface_create(CAIRO_FORMAT_ARGB32, Int32(image.width), Int32(image.height)),
              cairo_surface_status(surface) == CAIRO_STATUS_SUCCESS,
              let destination = cairo_image_surface_get_data(surface)
        else {
            return nil
        }
        let stride = Int(cairo_image_surface_get_stride(surface))
        cairo_surface_flush(surface)
        image.rgba.withUnsafeBytes { raw in
            let source = raw.bindMemory(to: UInt8.self)
            for row in 0..<image.height {
                let targetRow = destination.advanced(by: row * stride)
                    .withMemoryRebound(to: UInt32.self, capacity: image.width) { $0 }
                let sourceRow = row * image.width * 4
                for column in 0..<image.width {
                    let offset = sourceRow + column * 4
                    let a = UInt32(source[offset + 3])
                    let r = (UInt32(source[offset]) * a + 127) / 255
                    let g = (UInt32(source[offset + 1]) * a + 127) / 255
                    let b = (UInt32(source[offset + 2]) * a + 127) / 255
                    targetRow[column] = (a << 24) | (r << 16) | (g << 8) | b
                }
            }
        }
        cairo_surface_mark_dirty(surface)
        self.pointer = surface
        self.width = image.width
        self.height = image.height
    }

    deinit {
        cairo_surface_destroy(pointer)
    }
}

@MainActor
public final class SubscriptionIcon: Widget {
    private let tile: RotatedScaled

    public init(
        name: String, image: PixelIcon?, badge: String?, size: Int, themed: Bool,
        roundness: Double = ThemeStyle().iconRoundness, isRound: Bool = false
    ) {
        let clampedRoundness = Self.effectiveRoundness(roundness: roundness, isRound: isRound)
        let content: Widget
        if let image, let surface = ClippedIconSurface(image: image) {
            let edge = Self.edgeColor(for: image, roundness: clampedRoundness, isRound: isRound)
            let canvas = Canvas { cairo, width, height in
                Self.draw(
                    surface: surface, on: cairo.context, width: width, height: height,
                    roundness: clampedRoundness, edge: edge)
            }
            canvas.keep(surface)
            content = canvas.sizeRequest(width: size, height: size)
        } else {
            let tileClass = isRound ? "icon-tile-round" : "icon-tile"
            content = letterTile(name: name, size: size, themed: themed)
                .sizeRequest(width: size, height: size)
                .css(tileClass)
        }
        let tile = RotatedScaled(content)
        var overlays: [Widget] = []
        if let badge, !badge.isEmpty {
            overlays.append(Label(badge).css("day-badge", "text-8-bold").align(horizontal: .end, vertical: .start))
        }
        let overlay = Overlay(child: tile, overlays: overlays)
        self.tile = tile
        super.init(overlay.pointer)
    }

    public func pulse(paid: Bool) {
        tile.animate(duration: PaidMotion.duration) { [weak self] progress in
            let pose = PaidMotion.pose(at: progress, paid: paid)
            self?.tile.setTransform(angleDegrees: pose.angle, scale: pose.scale)
        }
    }

    static func effectiveRoundness(roundness: Double, isRound: Bool) -> Double {
        let raw = isRound ? 0.5 : roundness
        return min(max(raw, ThemeStyle.iconRoundnessRange.lowerBound), ThemeStyle.iconRoundnessRange.upperBound)
    }

    static func edgeColor(for image: PixelIcon, roundness: Double, isRound: Bool) -> HexColor? {
        guard isRound || abs(roundness - ThemeStyle().iconRoundness) > 0.03 else { return nil }
        return image.rgba.withUnsafeBytes { raw in
            IconEdge.color(of: raw.bindMemory(to: UInt8.self), width: image.width, height: image.height)
        }
    }

    static func draw(
        surface: ClippedIconSurface, on context: OpaquePointer, width: Double, height: Double,
        roundness: Double, edge: HexColor?
    ) {
        let side = min(width, height)
        guard side > 0 else { return }
        let x = (width - side) / 2
        let y = (height - side) / 2
        let outerRadius = side * roundness

        cairo_save(context)
        traceRoundedRectangle(on: context, x: x, y: y, width: side, height: side, radius: outerRadius)
        cairo_clip(context)
        if let edge {
            traceRoundedRectangle(on: context, x: x, y: y, width: side, height: side, radius: outerRadius)
            cairo_set_source_rgba(
                context, Double(edge.red) / 255, Double(edge.green) / 255, Double(edge.blue) / 255, 1)
            cairo_fill(context)
            let inset = side * IconEdge.inset
            let innerSide = side * (1 - 2 * IconEdge.inset)
            let innerRoundness = max(roundness, 0.23)
            cairo_save(context)
            traceRoundedRectangle(
                on: context, x: x + inset, y: y + inset, width: innerSide, height: innerSide,
                radius: innerSide * innerRoundness)
            cairo_clip(context)
            paintImage(surface, on: context, x: x + inset, y: y + inset, width: innerSide, height: innerSide)
            cairo_restore(context)
        } else {
            paintImage(surface, on: context, x: x, y: y, width: side, height: side)
        }
        cairo_restore(context)

        if side > 0.5 {
            traceRoundedRectangle(
                on: context, x: x + 0.25, y: y + 0.25, width: side - 0.5, height: side - 0.5,
                radius: max(outerRadius - 0.25, 0))
            cairo_set_source_rgba(context, 0, 0, 0, 0.08)
            cairo_set_line_width(context, 0.5)
            cairo_stroke(context)
        }
    }

    private static func traceRoundedRectangle(
        on context: OpaquePointer, x: Double, y: Double, width: Double, height: Double, radius: Double
    ) {
        let r = min(radius, min(width, height) / 2)
        cairo_new_sub_path(context)
        cairo_arc(context, x + width - r, y + r, r, -.pi / 2, 0)
        cairo_arc(context, x + width - r, y + height - r, r, 0, .pi / 2)
        cairo_arc(context, x + r, y + height - r, r, .pi / 2, .pi)
        cairo_arc(context, x + r, y + r, r, .pi, 3 * .pi / 2)
        cairo_close_path(context)
    }

    private static func paintImage(
        _ surface: ClippedIconSurface, on context: OpaquePointer, x: Double, y: Double, width: Double, height: Double
    ) {
        let imageWidth = Double(surface.width)
        let imageHeight = Double(surface.height)
        guard imageWidth > 0, imageHeight > 0 else { return }
        let scale = max(width / imageWidth, height / imageHeight)
        let offsetX = x + (width - imageWidth * scale) / 2
        let offsetY = y + (height - imageHeight * scale) / 2
        cairo_save(context)
        cairo_translate(context, offsetX, offsetY)
        cairo_scale(context, scale, scale)
        cairo_set_source_surface(context, surface.pointer, 0, 0)
        if let pattern = cairo_get_source(context) {
            cairo_pattern_set_filter(pattern, CAIRO_FILTER_BEST)
        }
        cairo_paint(context)
        cairo_restore(context)
    }
}

@MainActor
private func letterTile(name: String, size: Int, themed: Bool) -> Widget {
    let fill = themed ? "tile-themed" : "tile-color-\(TileStyle.colorIndex(for: name))"
    return Label(TileStyle.initial(for: name))
        .css(fill, letterClass(for: size))
        .align(horizontal: .center, vertical: .center)
}

private func letterClass(for size: Int) -> String {
    switch size {
    case ..<32: "title-14"
    case ..<40: "title-16"
    default: "title-34"
    }
}

@MainActor
public func subscriptionIcon(
    _ subscription: Subscription, size: Int, context: AppContext, isRound: Bool = false,
    showsBadge: Bool = true
) -> SubscriptionIcon {
    let followsTheme = UserDefaults.standard.bool(forKey: PreferenceKey.iconsFollowTheme)
    let image = subscription.appID.flatMap { context.icons.image(for: $0, tint: followsTheme ? context.iconTint : nil) }
    let roundness = context.palette?.style.iconRoundness ?? ThemeStyle().iconRoundness
    return SubscriptionIcon(
        name: subscription.name, image: image, badge: showsBadge ? subscription.badge : nil, size: size,
        themed: followsTheme, roundness: roundness, isRound: isRound)
}
