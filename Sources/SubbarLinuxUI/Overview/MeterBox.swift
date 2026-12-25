import Foundation
import GtkKit
import SubbarCore
import SubbarLinuxStyle

@MainActor
func meterBox(_ meter: UsageMeter, title: String, palette: LinuxPalette?) -> Widget {
    let fraction = meter.remainingPercent / 100
    let percent = fraction.formatted(.percent.precision(.fractionLength(0)))
    let isLow = meter.remainingPercent <= 10
    let top = Box(.horizontal, children: [
        Label(title).css("text-10-5", "secondary").ellipsize(.end).xalign(0).hexpand(),
        Label(percent).css(classes: isLow ? ["figure-10-5", "critical-text"] : ["figure-10-5"]),
    ])
    let caption = Label(ResetCaption.text(resetsAt: meter.resetsAt, now: .now)).css("text-9", "muted").xalign(0)
    return Box(.vertical, spacing: 3, children: [
        top,
        meterBar(fraction: fraction, tint: meterTint(meter.remainingPercent, palette: palette), palette: palette),
        caption,
    ])
    .hexpand()
    .tooltip(meter.resetsAt.map { "Resets \($0.formatted(date: .abbreviated, time: .shortened))" })
}

@MainActor
private func meterTint(_ remaining: Double, palette: LinuxPalette?) -> RGBA {
    switch remaining {
    case ...10: palette?.critical.rgba() ?? RGBA(hex: 0xE5484D)
    case ...30: palette?.warning.rgba() ?? RGBA(hex: 0xF76B15)
    default: palette?.good.rgba() ?? RGBA(hex: 0x30A46C)
    }
}
