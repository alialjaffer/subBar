import Foundation
import GtkKit
import SubbarCore
import SubbarLinuxStyle
import SubbarState

enum LimitDialMetrics {
    static let defaultSize: Double = 53
    static func scale(for size: Double) -> Double {
        size / defaultSize
    }

    static func iconSize(for size: Double) -> Int {
        Int((36 * scale(for: size)).rounded())
    }

    static func tickAngle(index: Int) -> Double {
        Double(index) * (2 * .pi / Double(LimitRing.notches))
    }

    static func tickRect(for size: Double, edge: Double = 0) -> (width: Double, height: Double, top: Double, radius: Double) {
        let factor = scale(for: size)
        let width = 1.8 * factor
        let outward = LimitRing.outwardGrowth * edge * factor
        let inward = LimitRing.inwardGrowth * edge * factor
        return (width: width, height: 5 * factor + outward + inward, top: -size / 2 - outward, radius: width / 2)
    }

    static func margin(for size: Double) -> Double {
        (LimitRing.outwardGrowth * scale(for: size)).rounded(.up)
    }

    static func fallbackRing(for size: Double) -> (radius: Double, lineWidth: Double) {
        let factor = scale(for: size)
        let lineWidth = 1.8 * factor
        let padding = 4 * factor
        return (radius: max(size / 2 - padding - lineWidth / 2, 0), lineWidth: lineWidth)
    }
}

func limitSoftTrackColor(_ palette: LinuxPalette?) -> RGBA {
    palette?.mutedText.rgba(alpha: 0.3) ?? RGBA(hex: 0x8E8E93, alpha: 0.3)
}

func limitMeterTint(_ remainingPercent: Double, palette: LinuxPalette?) -> RGBA {
    switch remainingPercent {
    case ...10: palette?.critical.rgba() ?? RGBA(hex: 0xE5484D)
    case ...30: palette?.warning.rgba() ?? RGBA(hex: 0xF76B15)
    default: palette?.good.rgba() ?? RGBA(hex: 0x30A46C)
    }
}

func limitMeterTextClass(_ remainingPercent: Double) -> String? {
    switch remainingPercent {
    case ...10: "critical-text"
    case ...30: "warning-text"
    default: nil
    }
}

func limitMeterTextClasses(_ remainingPercent: Double, base: String) -> [String] {
    if let tint = limitMeterTextClass(remainingPercent) {
        return [base, tint]
    }
    return [base]
}

func limitBalanceColorClass(balance: UsageReport.Balance, plan: Subscription, report: UsageReport) -> String? {
    if balance.amount <= 0 { return "critical-text" }
    return plan.hasLowBalance(report) ? "warning-text" : nil
}

func limitSpokenReading(for reading: UsageMonitor.Reading?, now: Date, format: MoneyFormat) -> String {
    switch reading {
    case .report(let report):
        let balance = report.balance.map { "Balance \(format.string($0.amount, in: $0.currency))" }
        let meters = report.meters.map { meter in
            let reset = meter.timeLeftLabel(at: now).map { ", resets in \($0)" } ?? ""
            return "\(meter.window.label) \(meter.remainingLabel) remaining\(reset)"
        }
        let credits = report.credits.map { "Credits \($0.label)" }
        return ([balance].compactMap { $0 } + meters + [credits].compactMap { $0 }).joined(separator: ". ")
    case .problem(let message):
        return message
    case nil:
        return "Loading"
    }
}

@MainActor
func drawLimitDialRing(
    _ cr: Cairo,
    width: Double,
    height: Double,
    diameter: Double? = nil,
    timeLeft: Double?,
    isBlocked: Bool,
    isLowBalance: Bool,
    turns: Double = 0,
    palette: LinuxPalette?
) {
    let size = diameter ?? min(width, height)
    guard size > 0 else { return }
    let centerX = width / 2
    let centerY = height / 2
    let track = limitSoftTrackColor(palette)
    if let timeLeft {
        let ring = LimitRing(timeLeft: timeLeft)
        let highlight = palette?.highlight.rgba() ?? RGBA(hex: 0x0A84FF)
        let tint = isBlocked
            ? (palette?.critical.rgba() ?? RGBA(hex: 0xE5484D))
            : (palette?.accent.rgba() ?? RGBA(hex: 0x0A84FF))
        for index in 0..<LimitRing.notches {
            let edge = isBlocked ? 0 : ring.edge(at: index)
            let rect = LimitDialMetrics.tickRect(for: size, edge: edge)
            cr.save()
            cr.translate(x: centerX, y: centerY)
            cr.rotate(LimitDialMetrics.tickAngle(index: index) + 2 * .pi * turns)
            cr.roundedRectangle(
                x: -rect.width / 2,
                y: rect.top,
                width: rect.width,
                height: rect.height,
                radius: rect.radius
            )
            cr.fill(color: ring.isLit(index) ? tint : track, preserve: true)
            cr.fill(color: RGBA(red: highlight.red, green: highlight.green, blue: highlight.blue, alpha: edge))
            cr.restore()
        }
    } else {
        let ring = LimitDialMetrics.fallbackRing(for: size)
        let tint = isLowBalance ? (palette?.warning.rgba() ?? RGBA(hex: 0xF76B15)) : track
        cr.newPath()
        cr.arc(centerX: centerX, centerY: centerY, radius: ring.radius, startAngle: 0, endAngle: .pi * 2)
        cr.stroke(color: tint, width: ring.lineWidth, cap: .butt)
    }
}

@MainActor
func limitDial(
    plan: Subscription,
    report: UsageReport?,
    now: Date,
    palette: LinuxPalette?,
    context: AppContext,
    size: Double = LimitDialMetrics.defaultSize,
    turns: Double = 0
) -> Widget {
    let pixelSize = Int(size.rounded())
    let iconPixels = LimitDialMetrics.iconSize(for: size)
    let wait = report?.blockingMeter(at: now)?.timeLeftLabel(at: now)
    let timeLeft = report?.timeLeft(on: plan.clock, at: now)
    let isLowBalance = report.map(plan.hasLowBalance) ?? false

    let ring = Canvas { cr, width, height in
        drawLimitDialRing(
            cr,
            width: width,
            height: height,
            diameter: size,
            timeLeft: timeLeft,
            isBlocked: wait != nil,
            isLowBalance: isLowBalance,
            turns: turns,
            palette: palette
        )
    }
    .sizeRequest(
        width: pixelSize + 2 * Int(LimitDialMetrics.margin(for: size)),
        height: pixelSize + 2 * Int(LimitDialMetrics.margin(for: size)))
    .align(horizontal: .center, vertical: .center)

    let iconWidget = limitDialIcon(plan: plan, size: iconPixels, context: context)
    var center: Widget
    if let wait {
        let cover = Canvas { cr, width, height in
            let radius = min(width, height) / 2
            cr.arc(centerX: width / 2, centerY: height / 2, radius: radius, startAngle: 0, endAngle: .pi * 2)
            cr.fill(color: palette?.background.rgba(alpha: 0.8) ?? RGBA(hex: 0x1C1C1E, alpha: 0.8))
        }
        .sizeRequest(width: iconPixels, height: iconPixels)
        let label = Label(wait)
            .css(waitFontClass(for: size))
            .ellipsize(.end)
            .align(horizontal: .center, vertical: .center)
            .margin(top: 0, leading: 3, bottom: 0, trailing: 3)
        center = Overlay(child: iconWidget, overlays: [cover, label])
    } else {
        center = iconWidget
    }
    if let badge = plan.badge, !badge.isEmpty {
        center = Overlay(
            child: center,
            overlays: [Label(badge).css("icon-label").align(horizontal: .center, vertical: .end)]
        )
    }

    return Overlay(
        child: Box().sizeRequest(width: pixelSize, height: pixelSize),
        overlays: [ring, center.align(horizontal: .center, vertical: .center)])
}

@MainActor
private func limitDialIcon(plan: Subscription, size: Int, context: AppContext) -> Widget {
    if let image = plan.appID.flatMap({ context.icons.image(for: $0, tint: context.iconTint) }),
       let masked = circleMaskedIcon(image),
       let picture = Picture(rgba: masked.rgba, width: masked.width, height: masked.height) {
        return picture.sizeRequest(width: size, height: size)
    }
    return subscriptionIcon(plan, size: size, context: context, isRound: true, showsBadge: false)
}

private func circleMaskedIcon(_ icon: PixelIcon) -> PixelIcon? {
    let width = icon.width
    let height = icon.height
    guard width > 0, height > 0 else { return nil }
    let centerX = Double(width) / 2
    let centerY = Double(height) / 2
    let radius = min(centerX, centerY)
    var pixels = icon.rgba
    pixels.withUnsafeMutableBytes { raw in
        let bytes = raw.bindMemory(to: UInt8.self)
        for y in 0..<height {
            let dy = Double(y) + 0.5 - centerY
            for x in 0..<width {
                let dx = Double(x) + 0.5 - centerX
                let distance = (dx * dx + dy * dy).squareRoot()
                let coverage = min(max(radius - distance + 0.5, 0), 1)
                let offset = (y * width + x) * 4 + 3
                bytes[offset] = UInt8((Double(bytes[offset]) * coverage).rounded())
            }
        }
    }
    return PixelIcon(width: width, height: height, rgba: pixels)
}

private func waitFontClass(for size: Double) -> String {
    let scaled = 13 * LimitDialMetrics.scale(for: size)
    switch scaled {
    case ..<10.75: return "figure-10-5"
    case ..<11.5: return "figure-11"
    case ..<12.5: return "figure-12"
    case ..<13.5: return "figure-13"
    default: return "figure-14"
    }
}

@MainActor
func limitCaption(plan: Subscription, report: UsageReport, now: Date, format: MoneyFormat) -> Widget {
    if let balance = report.balance {
        var classes = ["figure-11"]
        if let tint = limitBalanceColorClass(balance: balance, plan: plan, report: report) {
            classes.append(tint)
        }
        return Label(format.short(balance.amount, in: balance.currency))
            .css(classes: classes)
            .ellipsize(.end)
            .align(horizontal: .center)
    }
    if let credits = report.creditsInUse(at: now) {
        return Label("\(credits.label) cr")
            .css("figure-11")
            .ellipsize(.end)
            .align(horizontal: .center)
    }
    if let meter = report.lowestMeter(at: now) {
        return Box(.horizontal, spacing: 3, children: [
            Label(meter.window.shortLabel).css("text-10-5", "muted").ellipsize(.end),
            Label(meter.remainingLabel)
                .css(classes: limitMeterTextClasses(meter.remainingPercent, base: "figure-11"))
                .ellipsize(.end),
        ])
        .align(horizontal: .center)
    }
    return Box()
}
