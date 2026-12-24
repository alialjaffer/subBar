import Foundation
import GtkKit
import SubbarCore
import SubbarLinuxStyle

@MainActor
func yearSummary(forecast: YearForecast, context: AppContext, palette: LinuxPalette) -> Widget {
    let currency = context.currency
    let heading = Label("The next 12 months").css("text-12", "secondary").xalign(0)
    let total = Label(MoneyText.string(forecast.total, in: currency)).css("title-34").ellipsize(.end).xalign(0)
    let average = Label("\(MoneyText.string(forecast.total / Decimal(12), in: currency)) a month on average")
        .css("text-12", "secondary")
        .xalign(0)
    let amounts = forecast.months.map { MoneyText.string($0.amount, in: currency) }
    let chart = yearChart(model: YearChartModel(months: forecast.months, amountTexts: amounts), palette: palette)
    return Box(.vertical, spacing: 16, children: [
        Box(.vertical, spacing: 2, children: [heading, total, average]).hexpand(),
        chart,
    ])
    .hexpand()
}
