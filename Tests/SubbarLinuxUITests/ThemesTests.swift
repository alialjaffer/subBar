import CGtk
import Foundation
import GtkKit
import SubbarCore
import SubbarState
import XCTest
@testable import SubbarLinuxUI

final class ThemesTests: XCTestCase {
    func testLongestSideIsCappedAndAspectKept() {
        let big = PictureImport.fitSize(width: 4000, height: 2000)
        XCTAssertEqual(big.width, 1600)
        XCTAssertEqual(big.height, 800)
        let small = PictureImport.fitSize(width: 800, height: 600)
        XCTAssertEqual(small.width, 800)
        XCTAssertEqual(small.height, 600)
        let tall = PictureImport.fitSize(width: 1000, height: 3200)
        XCTAssertEqual(tall.height, 1600)
        XCTAssertEqual(tall.width, 500)
    }

    func testFontMarkupEscapesTheFamilyName() {
        XCTAssertEqual(
            ThemeFontFamilies.markup(for: "A&B <C>"),
            "<span font_family=\"A&amp;B &lt;C&gt;\">A&amp;B &lt;C&gt;</span>")
    }

    func testFontFilterMatchesWithoutCase() {
        let families = ["Karla", "Serif", "Spline Sans Mono"]
        XCTAssertEqual(ThemeFontFamilies.filtered(families, query: "SPLINE"), ["Spline Sans Mono"])
        XCTAssertEqual(ThemeFontFamilies.filtered(families, query: ""), families)
    }

    func testStockFontsComeFirst() {
        XCTAssertEqual(Array(ThemeFontFamilies.all.prefix(ThemeStyle.Fonts.builtIn.count)), ThemeStyle.Fonts.builtIn)
    }

    func testPictureIsScaledAndStoredAsJPEG() throws {
        try MainActor.assumeIsolated { try scalesPicture() }
    }

    func testAddingThemeImportsAndSelectsIt() throws {
        try MainActor.assumeIsolated { try addsTheme() }
    }

    func testDroppingThemeFilesImportsAndReportsErrors() throws {
        try MainActor.assumeIsolated { try dropsThemeFiles() }
    }

    func testRemovingCustomThemeDeletesFileAndMenuGatingMatchesOrigin() throws {
        try MainActor.assumeIsolated { try removesCustomTheme() }
    }

    func testLimitsLayoutAndIconRoundnessBindings() throws {
        try MainActor.assumeIsolated { try bindsLimitsAndIconRoundness() }
    }

    func testBackdropTempFileIsRemovedOnChangeClearAndDeinit() throws {
        try MainActor.assumeIsolated { try cleansBackdropTempFiles() }
    }
}

@MainActor
private func scalesPicture() throws {
    let source = FileManager.default.temporaryDirectory.appending(path: "picture-\(UUID().uuidString).png")
    defer { try? FileManager.default.removeItem(at: source) }
    let pixbuf = try XCTUnwrap(gdk_pixbuf_new(GDK_COLORSPACE_RGB, 0, 8, 2400, 1200))
    defer { g_object_unref(UnsafeMutableRawPointer(pixbuf)) }
    var error: UnsafeMutablePointer<GError>? = nil
    XCTAssertNotEqual(gdk_pixbuf_savev(pixbuf, source.path, "png", nil, nil, &error), 0)
    let data = try XCTUnwrap(PictureImport.jpeg(from: source))
    XCTAssertEqual(Array(data.prefix(2)), [0xFF, 0xD8])
    let texture = try XCTUnwrap(Texture(data: data))
    XCTAssertEqual(texture.width, 1600)
    XCTAssertEqual(texture.height, 800)
}

@MainActor
private func addsTheme() throws {
    let harness = try ThemeTestHarness()
    defer { harness.cleanup() }
    let initialCount = harness.model.themes.count
    let content = try harness.makeThemeContent(name: "Imported Aurora") {
        $0.style.limits = .list
        $0.style.iconRoundness = 0.42
    }
    let file = try harness.writeThemeFile(named: "aurora.json", content: content)
    harness.model.add(from: file)
    XCTAssertNil(harness.model.errorMessage)
    XCTAssertEqual(harness.model.themes.count, initialCount + 1)
    let selected = try XCTUnwrap(harness.model.selected)
    XCTAssertEqual(selected.origin, .custom)
    XCTAssertEqual(selected.name, "Imported Aurora")
    XCTAssertEqual(selected.style.limits, .list)
    XCTAssertEqual(selected.style.iconRoundness, 0.42, accuracy: 0.001)
    let stored = try XCTUnwrap(harness.model.file(of: selected))
    XCTAssertTrue(FileManager.default.fileExists(atPath: stored.path))
}

@MainActor
private func dropsThemeFiles() throws {
    let harness = try ThemeTestHarness()
    defer { harness.cleanup() }
    let sidebar = ThemeSidebar(
        model: harness.model,
        prefersDark: { false },
        preferences: SettingsPreferences(defaults: harness.defaults),
        onClose: {})
    XCTAssertTrue(hasFileDropTarget(on: sidebar))

    let initialCount = harness.model.themes.count
    let firstContent = try harness.makeThemeContent(name: "Dropped One") {
        $0.style.radius = 8
    }
    let secondContent = try harness.makeThemeContent(name: "Dropped Two") {
        $0.style.radius = 24
    }
    let firstFile = try harness.writeThemeFile(named: "one.json", content: firstContent)
    let secondFile = try harness.writeThemeFile(named: "two.json", content: secondContent)
    importDroppedThemes([firstFile, secondFile], model: harness.model)
    XCTAssertNil(harness.model.errorMessage)
    XCTAssertEqual(harness.model.themes.count, initialCount + 2)
    XCTAssertEqual(harness.model.selected?.name, "Dropped Two")

    importDroppedThemes([firstFile], model: harness.model)
    XCTAssertEqual(harness.model.themes.count, initialCount + 2)

    let badFile = harness.root.appending(path: "broken.json")
    try Data("not json".utf8).write(to: badFile)
    importDroppedThemes([badFile], model: harness.model)
    XCTAssertNotNil(harness.model.errorMessage)
    XCTAssertEqual(harness.model.themes.count, initialCount + 2)

    let liveContent = try harness.makeThemeContent(name: "Dropped Live") {
        $0.style.radius = 16
    }
    let liveFile = try harness.writeThemeFile(named: "live.json", content: liveContent)
    let dropTarget = try XCTUnwrap(gtkkit_find_drop_target(sidebar.pointer))
    defer { g_object_unref(dropTarget) }
    var fileValue = GValue()
    let gfile = try XCTUnwrap(g_file_new_for_path(liveFile.path))
    let fileList = try XCTUnwrap(gdk_file_list_new_from_list(g_slist_append(nil, UnsafeMutableRawPointer(gfile))))
    g_value_init(&fileValue, gdk_file_list_get_type())
    g_value_set_boxed(&fileValue, UnsafeRawPointer(fileList))
    g_boxed_free(gdk_file_list_get_type(), UnsafeMutableRawPointer(fileList))
    XCTAssertNotEqual(gtkkit_emit_drop(dropTarget, &fileValue), 0)
    g_value_unset(&fileValue)
    XCTAssertEqual(harness.model.themes.count, initialCount + 3)
    XCTAssertEqual(harness.model.selected?.name, "Dropped Live")
}

@MainActor
private func removesCustomTheme() throws {
    let harness = try ThemeTestHarness()
    defer { harness.cleanup() }
    let stock = try XCTUnwrap(harness.model.themes.first { $0.origin == .stock })
    let stockMenu = themeSwatchMenu(stock, model: harness.model, close: {})
    XCTAssertNil(findWidget(in: stockMenu.pointer) { buttonLabel(of: $0) == "Remove theme" })

    let content = try harness.makeThemeContent(name: "Removable")
    let file = try harness.writeThemeFile(named: "removable.json", content: content)
    harness.model.add(from: file)
    let custom = try XCTUnwrap(harness.model.selected)
    let stored = try XCTUnwrap(harness.model.file(of: custom))
    XCTAssertTrue(FileManager.default.fileExists(atPath: stored.path))

    let customMenu = themeSwatchMenu(custom, model: harness.model, close: {})
    let removeButton = try XCTUnwrap(findWidget(in: customMenu.pointer) { buttonLabel(of: $0) == "Remove theme" })
    clickButton(removeButton)
    XCTAssertFalse(harness.model.themes.contains { $0.id == custom.id })
    XCTAssertFalse(FileManager.default.fileExists(atPath: stored.path))

    let countBeforeStockRemove = harness.model.themes.count
    harness.model.remove(stock)
    XCTAssertEqual(harness.model.themes.count, countBeforeStockRemove)
}

@MainActor
private func bindsLimitsAndIconRoundness() throws {
    let harness = try ThemeTestHarness()
    defer { harness.cleanup() }
    let stock = try XCTUnwrap(harness.model.selected)
    harness.model.startEditing(stock, in: .light)
    harness.model.draft?.content.style.limits = .strip
    harness.model.draft?.content.style.iconRoundness = 0.23
    let editor = ThemeEditor(model: harness.model)

    let roundnessLabel = try XCTUnwrap(findWidget(in: editor.pointer) { labelText(of: $0) == "Icon roundness" })
    let roundnessSlider = try XCTUnwrap(gtk_widget_get_next_sibling(roundnessLabel))
    XCTAssertTrue(isWidget(roundnessSlider, ofType: gtk_scale_get_type()))
    let range = UnsafeMutableRawPointer(roundnessSlider).assumingMemoryBound(to: GtkRange.self)
    XCTAssertEqual(gtk_range_get_value(range), 0.23, accuracy: 0.001)

    gtk_range_set_value(range, 0.45)
    XCTAssertEqual(try XCTUnwrap(harness.model.draft?.content.style.iconRoundness), 0.45, accuracy: 0.001)

    harness.model.draft?.content.style.iconRoundness = 0.12
    runMainLoop(milliseconds: 30)
    XCTAssertEqual(gtk_range_get_value(range), 0.12, accuracy: 0.001)

    let limitsTitle = try XCTUnwrap(findWidget(in: editor.pointer) { labelText(of: $0) == "AI limits" })
    let limitsSection = try XCTUnwrap(gtk_widget_get_parent(limitsTitle))
    let minimalButton = try XCTUnwrap(findWidget(in: limitsSection) { buttonLabel(of: $0) == "Minimal" })
    let listButton = try XCTUnwrap(findWidget(in: limitsSection) { buttonLabel(of: $0) == "List" })
    XCTAssertTrue(hasCSSClass(minimalButton, "selected"))
    XCTAssertFalse(hasCSSClass(listButton, "selected"))

    clickButton(listButton)
    runMainLoop(milliseconds: 30)
    XCTAssertEqual(harness.model.draft?.content.style.limits, .list)
    XCTAssertTrue(hasCSSClass(listButton, "selected"))
    XCTAssertFalse(hasCSSClass(minimalButton, "selected"))

    harness.model.draft?.content.style.limits = .strip
    runMainLoop(milliseconds: 30)
    XCTAssertTrue(hasCSSClass(minimalButton, "selected"))
    XCTAssertFalse(hasCSSClass(listButton, "selected"))
}

@MainActor
private func cleansBackdropTempFiles() throws {
    let harness = try ThemeTestHarness()
    defer { harness.cleanup() }
    let firstPicture = try makeSampleJPEG(width: 8, height: 8, red: 220, green: 40, blue: 40)
    let secondPicture = try makeSampleJPEG(width: 8, height: 8, red: 40, green: 120, blue: 220)
    let thirdPicture = try makeSampleJPEG(width: 8, height: 8, red: 40, green: 200, blue: 80)

    let base = try XCTUnwrap(harness.model.selected)
    harness.model.startEditing(base, in: .light)
    harness.model.draft?.content.style.backdrop = .picture
    harness.model.setPicture(firstPicture)

    var sync: ThemeStyleSync? = ThemeStyleSync(context: harness.context, directory: harness.backdropFolder)
    sync?.start()
    var files = try harness.backdropFiles()
    XCTAssertEqual(files.count, 1)
    let firstFile = files[0]
    XCTAssertEqual(try Data(contentsOf: firstFile), firstPicture)

    harness.model.draft?.content.style.radius = 12
    runMainLoop(milliseconds: 30)
    files = try harness.backdropFiles()
    XCTAssertEqual(files, [firstFile])

    harness.model.setPicture(secondPicture)
    runMainLoop(milliseconds: 30)
    files = try harness.backdropFiles()
    XCTAssertEqual(files.count, 1)
    let secondFile = files[0]
    XCTAssertNotEqual(secondFile, firstFile)
    XCTAssertFalse(FileManager.default.fileExists(atPath: firstFile.path))
    XCTAssertEqual(try Data(contentsOf: secondFile), secondPicture)

    harness.model.draft?.content.picture = nil
    runMainLoop(milliseconds: 30)
    XCTAssertTrue(try harness.backdropFiles().isEmpty)

    harness.model.setPicture(thirdPicture)
    runMainLoop(milliseconds: 30)
    files = try harness.backdropFiles()
    XCTAssertEqual(files.count, 1)
    let thirdFile = files[0]
    XCTAssertEqual(try Data(contentsOf: thirdFile), thirdPicture)

    sync = nil
    XCTAssertFalse(FileManager.default.fileExists(atPath: thirdFile.path))
    XCTAssertTrue(try harness.backdropFiles().isEmpty)
}
