import GtkKit
import SubbarCore

@MainActor
func editorDateRow(model: EditorModel) -> Widget {
    let first = editorDrawerButton(
        label: "First payment",
        text: { CalendarDay(model.read { $0.firstCharge }).fullLabel },
        isOpen: { model.shape.openDrawer == .firstCharge },
        action: { model.toggle(.firstCharge) })
    let firstDrawer = Live { () -> Widget in
        guard model.shape.openDrawer == .firstCharge else { return Box(.vertical) }
        return editorCalendarDrawer(
            selection: CalendarDay(model.draft.firstCharge), minimum: nil, firstWeekday: model.firstWeekday
        ) { day in
            model.edit { $0.firstCharge = day.date() }
            model.closeDrawers()
        }
    }
    let endToggle = Toggle(isOn: model.draft.hasEndDate) { isOn in
        model.edit { $0.hasEndDate = isOn }
    }
    .css("switch")
    .accessibleLabel("End date")
    let endRow = Box(.horizontal, spacing: 8, children: [
        Label("End date?").css("text-12", "secondary").xalign(0).hexpand(),
        endToggle,
    ])
    .margin(top: 4, leading: 0, bottom: 0, trailing: 0)
    let endFields = Live { () -> Widget in
        guard model.shape.hasEndDate else { return Box(.vertical) }
        return editorEndDateFields(model: model)
    }
    return stackedField("First payment", Box(.vertical, spacing: 8, children: [first, firstDrawer, endRow, endFields]))
}

@MainActor
private func editorEndDateFields(model: EditorModel) -> Widget {
    let end = editorDrawerButton(
        label: "End date",
        text: { CalendarDay(model.read { $0.endDate }).fullLabel },
        isOpen: { model.shape.openDrawer == .endDate },
        action: { model.toggle(.endDate) })
    let drawer = Live { () -> Widget in
        guard model.shape.openDrawer == .endDate else { return Box(.vertical) }
        return editorCalendarDrawer(
            selection: CalendarDay(model.draft.endDate),
            minimum: CalendarDay(model.draft.firstCharge),
            firstWeekday: model.firstWeekday
        ) { day in
            model.edit { $0.endDate = day.date() }
            model.closeDrawers()
        }
    }
    return Box(.vertical, spacing: 8, children: [end, drawer])
}
