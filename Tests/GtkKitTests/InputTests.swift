import Foundation
import Testing
@testable import GtkKit
import CGtk

@MainActor private var gtkReady = false

@MainActor private func prepareGtk() {
    if !gtkReady {
        gtk_init()
        gtkReady = true
    }
}

@Suite struct InputTests {
    @Test @MainActor func dropdownSelectsAndReports() {
        prepareGtk()
        var changes: [Int] = []
        let dropdown = Dropdown(["One", "Two", "Three"], selected: 1) { changes.append($0) }
        #expect(dropdown.selected == 1)
        dropdown.selected = 2
        #expect(dropdown.selected == 2)
        #expect(changes == [2])
        dropdown.onChange { changes.append($0) }
        dropdown.selected = 0
        #expect(dropdown.selected == 0)
        #expect(changes == [2, 0])
    }

    @Test @MainActor func popoverAndMenuButtonBuild() {
        prepareGtk()
        let menu = MenuButton(label: "Menu", content: Label("Inside").margin(8))
        #expect(UnsafeMutableRawPointer(gtk_menu_button_get_popover(OpaquePointer(menu.pointer))) == UnsafeMutableRawPointer(menu.popover.pointer))
        let iconMenu = MenuButton(icon: "open-menu-symbolic", content: Label("Other").margin(8))
        #expect(UnsafeMutableRawPointer(gtk_menu_button_get_popover(OpaquePointer(iconMenu.pointer))) == UnsafeMutableRawPointer(iconMenu.popover.pointer))
    }

    @Test @MainActor func dateFieldKeepsSelectedDay() throws {
        prepareGtk()
        let initial = Calendar.current.date(from: DateComponents(year: 2026, month: 3, day: 14))!
        let field = DateField(initial)
        let initialParts = Calendar.current.dateComponents([.year, .month, .day], from: field.date)
        #expect(initialParts.year == 2026)
        #expect(initialParts.month == 3)
        #expect(initialParts.day == 14)
        let next = Calendar.current.date(from: DateComponents(year: 2027, month: 11, day: 5))!
        field.date = next
        let nextParts = Calendar.current.dateComponents([.year, .month, .day], from: field.date)
        #expect(nextParts.year == 2027)
        #expect(nextParts.month == 11)
        #expect(nextParts.day == 5)
    }

    @Test @MainActor func dragAndDropAttachToWidget() {
        prepareGtk()
        _ = Label("Drop")
            .draggable(text: "payload")
            .dropTarget(accept: { _ in }, onHover: { _ in })
            .fileDropTarget(accept: { _ in }, onHover: { _ in })
    }

    @Test @MainActor func stylesLoadAndWatchDarkMode() {
        prepareGtk()
        Styles.load(css: ".first { color: red; }")
        Styles.load(css: ".second { color: blue; }")
        _ = Styles.prefersDark
        Styles.onDarkChange { _ in }
    }
}
