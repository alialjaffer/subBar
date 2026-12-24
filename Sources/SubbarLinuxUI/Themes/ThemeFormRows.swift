import GtkKit
import SubbarState

@MainActor
func themeSectionTitle(_ text: String) -> Label {
    Label(text).css("title-14").xalign(0)
}

@MainActor
func themeCaption(_ text: String) -> Label {
    Label(text).css("text-11-5", "secondary").xalign(0)
}

@MainActor
func themeSliderRow(
    _ label: String, range: ClosedRange<Double>, step: Double,
    read: @escaping @MainActor () -> Double,
    write: @escaping @MainActor (Double) -> Void
) -> Box {
    let slider = Slider(value: read(), min: range.lowerBound, max: range.upperBound, step: step) { value in
        write(value)
    }
    .css("slider")
    .accessibleLabel(label)
    slider.bind { [weak slider] _ in
        let value = read()
        if let slider, slider.value != value {
            slider.value = value
        }
    }
    return Box(.vertical, spacing: 5, children: [themeCaption(label), slider])
}

@MainActor
func themeChoiceRow<Value: Hashable>(
    _ label: String, options: [(value: Value, label: String)],
    read: @escaping @MainActor () -> Value,
    write: @escaping @MainActor (Value) -> Void
) -> Box {
    let choice = SegmentedChoice(options: options, selection: read(), onChange: write)
    choice.bind { [weak choice] _ in
        choice?.select(read())
    }
    return Box(.vertical, spacing: 5, children: [themeCaption(label), choice])
}

@MainActor
func themeErrorLabel(_ model: ThemeModel) -> Label {
    let label = Label("").css("critical-text", "text-11").wrap().xalign(0)
    label.bind { [weak label] _ in
        let message = model.errorMessage ?? ""
        label?.setText(message)
        label?.visible(!message.isEmpty)
    }
    return label
}
