import Foundation
import GtkKit
import SubbarCore

@MainActor
func editorUsageFields(model: EditorModel, bundledHelper: URL, submit: @escaping @MainActor () -> Void) -> Widget {
    Live { () -> Widget in
        guard let provider = model.shape.usage else { return Box(.vertical) }
        let parts = editorUsageParts(model: model, provider: provider, bundledHelper: bundledHelper, submit: submit)
        return Box(.vertical, spacing: 14, children: parts)
    }
}

@MainActor
private func editorUsageParts(
    model: EditorModel, provider: UsageProvider, bundledHelper: URL, submit: @escaping @MainActor () -> Void
) -> [Widget] {
    let profile = provider.profile
    var parts: [Widget]
    switch profile.access {
    case .apiKey:
        let isNew = provider != model.savedProvider
        let key = SecureEntry(
            placeholder: isNew ? "Paste your key" : "Saved. Paste to replace.",
            get: { "" },
            set: { text in model.edit { $0.apiKey = text } }
        )
        .css("field")
        .accessibleLabel("API key")
        key.onSubmit { _ in submit() }
        parts = [stackedField("API key", key)]
        if let note = profile.note { parts.append(editorFieldNote(note)) }
    case .tool(let name):
        parts = [editorLocationField(model: model, label: "\(name) location", provider: provider, submit: submit)]
        let dependent = Box(.vertical, spacing: 14, children: [
            profile.note.map { editorFieldNote($0) } ?? Box(.vertical),
            editorSignInFields(model: model, provider: provider),
        ])
        parts.append(editorVisibility(dependent) { model.read { $0.usageAccount?.locationExists ?? true } })
    case .folder:
        let location = editorLocationField(model: model, label: "Tool folder", provider: provider, submit: submit)
        let claude = editorClaudeRow(model: model, bundledHelper: bundledHelper)
        parts = [location, editorVisibility(claude) { model.read { $0.usageAccount?.locationExists ?? true } }]
    }
    if profile.access != .apiKey {
        parts.append(editorClockField(model: model))
        parts.append(editorLimitGroupField(model: model))
    }
    parts.append(editorWarningField(model: model, isBalance: profile.access == .apiKey, submit: submit))
    parts.append(editorRecurringPaymentField(model: model))
    return parts
}

@MainActor
private func editorClockField(model: EditorModel) -> Widget {
    let choice = SegmentedChoice(
        options: LimitClock.allCases.map { (value: $0, label: $0.label) },
        selection: model.read { $0.clock }
    ) { clock in
        model.chooseClock(clock)
    }
    choice.bind { [weak choice] _ in
        choice?.select(model.read { $0.clock })
    }
    return stackedField("Clock around the icon", choice)
}

@MainActor
private func editorLimitGroupField(model: EditorModel) -> Widget {
    Live { () -> Widget in
        guard let account = model.read({ $0.usageAccount }), let groups = model.context.usage.groups(of: account) else {
            return Box(.vertical)
        }
        let shown = model.read { $0.shownGroups(of: groups) }
        let chips = groups.map { group in
            editorChip(group.name, isSelected: shown.contains(group.id)) { model.toggleGroup(group.id, of: groups) }
        }
        let field = stackedField("Limits to show", editorChipFlow(chips))
        guard groups.count > LimitGroup.mostShown else { return field }
        return Box(.vertical, spacing: 4, children: [
            field, editorFieldNote("Two at most. Add another subscription to see more."),
        ])
    }
}

@MainActor
private func editorWarningField(model: EditorModel, isBalance: Bool, submit: @escaping @MainActor () -> Void) -> Widget {
    let label = isBalance ? "Warn me when the balance is below" : "Warn me when a limit is below"
    let control: Widget
    if isBalance {
        let entry = Entry(placeholder: "No warning")
            .themedField()
            .accessibleLabel("Lowest balance")
        entry.onChange { text in model.setWarning(editorDecimal(text)) }
        entry.onSubmit { _ in submit() }
        entry.bind { [weak entry] _ in
            guard let entry else { return }
            let wanted = model.read { $0.warnBelow }
            guard editorDecimal(entry.text) != wanted else { return }
            entry.text = wanted.map { "\($0)" } ?? ""
        }
        control = entry
    } else {
        let shares: [(value: Decimal?, label: String)] = [(nil, "Off"), (10, "10%"), (25, "25%"), (50, "50%")]
        let choice = SegmentedChoice(options: shares, selection: model.read { $0.warnBelow }) { value in
            model.setWarning(value)
        }
        choice.bind { [weak choice] _ in
            choice?.select(model.read { $0.warnBelow })
        }
        control = choice
    }
    let alerts = model.context.alerts
    Task { await alerts.updatePermission() }
    let note = Live { () -> Widget in
        guard model.read({ $0.warnBelow != nil }) else { return Box(.vertical) }
        switch alerts.isAllowed {
        case false?:
            return editorFieldNote("Notifications are off for subBar.", critical: true)
        case nil:
            return editorFieldNote("When you save, subBar asks if it can send notifications.")
        case true?:
            return Box(.vertical)
        }
    }
    return Box(.vertical, spacing: 6, children: [stackedField(label, control), note])
}

@MainActor
private func editorRecurringPaymentField(model: EditorModel) -> Widget {
    let toggle = Toggle(isOn: model.read { $0.hasCharges }) { isOn in
        model.setHasCharges(isOn)
    }
    .css("switch")
    .accessibleLabel("Recurring payment")
    toggle.bind { [weak toggle] _ in
        let wanted = model.read { $0.hasCharges }
        if let toggle, toggle.isOn != wanted { toggle.isOn = wanted }
    }
    let row = Box(.horizontal, spacing: 8, children: [
        Label("Recurring payment").css("text-12-5").xalign(0).hexpand(),
        toggle,
    ])
    return Box(.vertical, spacing: 4, children: [
        row,
        editorFieldNote("Turn this off for top-up credits and free plans."),
    ])
}

@MainActor
private func editorLocationField(
    model: EditorModel, label: String, provider: UsageProvider, submit: @escaping @MainActor () -> Void
) -> Widget {
    let standard = UsageAccount(provider: provider, subscriptionID: UUID()).defaultLocation ?? ""
    let location = Entry(
        placeholder: standard,
        get: { model.read { $0.toolLocation } },
        set: { text in model.edit { $0.toolLocation = text } }
    )
    .themedField()
    .tooltip("Leave empty to use \(standard)")
    .accessibleLabel(label)
    location.onSubmit { _ in submit() }
    let missing = editorFieldNote(
        "\(provider.profile.service) was not found at this location.", critical: true)
    return Box(.vertical, spacing: 14, children: [
        stackedField(label, location),
        editorVisibility(missing) { model.read { $0.usageAccount?.locationExists == false } },
    ])
}
