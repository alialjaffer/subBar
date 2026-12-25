import Foundation
import XCTest

@testable import SubbarCore
@testable import SubbarLinuxStyle

final class StyleTests: XCTestCase {
    private var root: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
    }

    private func colors() -> ThemeColors {
        ThemeColors(
            background: HexColor("#FFFFFF")!,
            card: HexColor("#FEFEFE")!,
            cardEdge: HexColor("#F0F0F0")!,
            border: HexColor("#DDDDDD")!,
            control: HexColor("#EEEEEE")!,
            badge: HexColor("#FEFEFE")!,
            text: HexColor("#222222")!,
            secondaryText: HexColor("#555555")!,
            mutedText: HexColor("#888888")!,
            accent: HexColor("#112233")!,
            accentText: HexColor("#FFFFFF")!,
            good: HexColor("#228833")!,
            warning: HexColor("#CC8800")!,
            critical: HexColor("#CC3344")!,
            highlight: nil,
            highlightText: nil,
            rings: HexColor("#334455")!,
            washes: nil)
    }

    func testPaletteDerivedValues() {
        var style = ThemeStyle()
        style.radius = 18
        style.buttons = .rounded
        style.backdrop = .none
        let light = LinuxPalette(colors(), style: style)
        XCTAssertTrue(light.isLight)
        XCTAssertEqual(light.highlight, light.accent)
        XCTAssertEqual(light.highlightText, light.accentText)
        XCTAssertEqual(light.washes, [light.accent])
        XCTAssertEqual(light.shadow, light.text)
        XCTAssertEqual(light.rings, HexColor("#334455"))
        XCTAssertEqual(light.iconTintShadow, light.control)
        XCTAssertEqual(light.iconTintHighlight, light.accent)
        XCTAssertEqual(light.meterTrough, light.control)
        XCTAssertEqual(light.corner(18), 18)
        XCTAssertEqual(light.corner(9), 9)
        XCTAssertEqual(light.buttonCorner, 8)
        style.buttons = .pill
        style.backdrop = .wash
        let pill = LinuxPalette(colors(), style: style)
        XCTAssertEqual(pill.buttonCorner, 100)
        XCTAssertEqual(pill.meterTrough, pill.border)
        style.radius = 3
        let tight = LinuxPalette(colors(), style: style)
        XCTAssertEqual(tight.corner(18), 3)
        XCTAssertEqual(tight.buttonCorner, 3)
        var darkColors = colors()
        darkColors.background = HexColor("#101010")!
        darkColors.highlight = HexColor("#ABCDEF")!
        darkColors.highlightText = HexColor("#010203")!
        let washes = [HexColor("#111111")!, HexColor("#222222")!, HexColor("#333333")!, HexColor("#444444")!]
        darkColors.washes = washes
        darkColors.rings = nil
        let dark = LinuxPalette(darkColors, style: style)
        XCTAssertFalse(dark.isLight)
        XCTAssertEqual(dark.shadow, HexColor("#000000"))
        XCTAssertEqual(dark.highlight, HexColor("#ABCDEF"))
        XCTAssertEqual(dark.highlightText, HexColor("#010203"))
        XCTAssertEqual(dark.washes, washes)
        XCTAssertNil(dark.rings)
    }

    func testStylesheetHasCompleteClassesAndFonts() throws {
        let theme = try Theme(
            data: Data(contentsOf: root.appending(path: "Resources/Themes/pastel.json")),
            origin: .stock, fileName: "pastel")
        let css = ThemeStylesheet.css(
            for: theme, appearance: .light, picturePath: "/tmp/Subbar Picture.png")
        let classes = [
            "window.subbar-window", ".backdrop-none", ".backdrop-gradient", ".backdrop-wash",
            ".backdrop-picture", ".side-panel", ".card", ".card-edge-1", ".card-edge-2",
            ".title-42", ".title-33-6", ".title-16", ".title-15", ".title-14", ".text-13-5", ".text-13", ".text-13-semibold",
            ".text-11-5-medium", ".text-10-5", ".text-9", ".text-7", ".figure-14", ".figure-13",
            ".figure-10-5-regular", ".secondary", ".muted", ".on-accent", ".button-primary",
            ".button-secondary", ".button-pill", ".button-icon", ".button-danger", ".segmented",
            ".segmented button.selected", "entry:focus", "switch:checked", "scale > trough",
            "dropdown > button", "popover > contents", ".list-row:hover", ".day-cell",
            "button.day-cell.today", "button.day-cell.selected", "button.day-cell:hover",
            ".day-cell.outside", ".day-cell.drop-target", ".day-badge", ".day-badge.inverted",
            ".meter-trough", ".meter-fill.good", ".meter-fill.warning", ".meter-fill.critical",
            ".banner", "tooltip", "scrollbar slider", ".calendar-popover",
        ]
        for name in classes {
            XCTAssertTrue(css.contains(name), "Missing \(name)")
        }
        XCTAssertTrue(css.contains("\"Fraunces\", serif"))
        XCTAssertTrue(css.contains("font-variation-settings: \"wght\""))
        XCTAssertTrue(css.contains("url(\"file:///tmp/Subbar%20Picture.png\")"))
        XCTAssertTrue(css.contains("radial-gradient"))
        XCTAssertTrue(css.contains("linear-gradient(to bottom right"))
        XCTAssertFalse(css.contains("--"))
        if let dump = ProcessInfo.processInfo.environment["SUBBAR_STYLE_DUMP"] {
            let folder = URL(fileURLWithPath: dump)
            for (name, appearance) in [("light", Theme.Appearance.light), ("dark", Theme.Appearance.dark)] {
                let text = ThemeStylesheet.css(for: theme, appearance: appearance)
                try text.write(to: folder.appending(path: "sample-\(name).css"), atomically: true, encoding: .utf8)
            }
            let picture = ThemeStylesheet.css(
                for: theme, appearance: .light, picturePath: folder.appending(path: "sample-picture.png").path)
            try picture.write(to: folder.appending(path: "sample-picture.css"), atomically: true, encoding: .utf8)
        }
    }

    func testFontStyleMapping() throws {
        var style = ThemeStyle()
        style.fonts.titles = "Serif"
        style.fonts.text = "Rounded"
        style.fonts.numbers = "Monospaced"
        style.textScale = 1.15
        let palette = LinuxPalette(colors(), style: style)
        let css = ThemeStylesheet.css(for: palette)
        XCTAssertTrue(css.contains("font-family: serif;"))
        XCTAssertTrue(css.contains("font-family: sans-serif;"))
        XCTAssertTrue(css.contains("font-family: monospace;"))
        XCTAssertTrue(css.contains(".text-13 {"))
        XCTAssertFalse(css.contains("font-variation-settings"))
        style.fonts.titles = "Fraunces"
        style.fonts.text = "Karla"
        style.fonts.numbers = "Spline Sans Mono"
        let bundled = ThemeStylesheet.css(for: LinuxPalette(colors(), style: style))
        XCTAssertTrue(bundled.contains("\"SOFT\" 90"))
        XCTAssertTrue(bundled.contains("\"WONK\" 1"))
        XCTAssertTrue(bundled.contains("\"opsz\""))
        XCTAssertTrue(bundled.contains("letter-spacing:"))
        style.fonts.text = "Fraunces"
        let frauncesText = ThemeStylesheet.css(for: LinuxPalette(colors(), style: style))
        XCTAssertTrue(frauncesText.contains("\"WONK\" 0"))
    }

    func testIconsExist() throws {
        let actions = root.appending(path: "Resources/linux/icons/hicolor/scalable/actions")
        for icon in IconName.allCases {
            let file = actions.appending(path: icon.fileName)
            let text = try String(contentsOf: file, encoding: .utf8)
            XCTAssertTrue(text.contains("viewBox=\"0 0 16 16\""), icon.fileName)
            XCTAssertTrue(text.contains("<svg"), icon.fileName)
            XCTAssertEqual(IconName(systemName: icon.systemName), icon)
        }
        let tray = try String(contentsOf: actions.appending(path: "subbar-tray-symbolic.svg"), encoding: .utf8)
        XCTAssertTrue(tray.contains("<svg"))
        XCTAssertFalse(tray.contains("stroke"), "GNOME recolors only fills in tray icons")
        let app = root.appending(path: "Resources/linux/icons/hicolor/scalable/apps/com.subbar.app.svg")
        let appText = try String(contentsOf: app, encoding: .utf8)
        XCTAssertTrue(appText.contains("width=\"1024\""))
        XCTAssertTrue(appText.contains("#B11623"))
    }

    func testGtkParsesEveryStockThemeInBothAppearances() throws {
        let library = ThemeLibrary(stockFolder: root.appending(path: "Resources/Themes"))
        let themes = library.themes()
        XCTAssertGreaterThanOrEqual(themes.count, 7)
        let folder = FileManager.default.temporaryDirectory.appending(path: "subbar-css-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        var count = 0
        for theme in themes {
            for appearance in Theme.Appearance.allCases {
                let css = ThemeStylesheet.css(
                    for: theme, appearance: appearance, picturePath: "/tmp/subbar-picture.png")
                let file = folder.appending(path: "\(theme.id.replacingOccurrences(of: "/", with: "-"))-\(appearance).css")
                try css.write(to: file, atomically: true, encoding: .utf8)
                count += 1
            }
        }
        let script = root.appending(path: "Tests/SubbarLinuxStyleTests/csscheck.py")
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        process.arguments = ["python3", script.path, folder.path]
        let output = Pipe()
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        try process.run()
        process.waitUntilExit()
        let text = String(data: output.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
        XCTAssertEqual(process.terminationStatus, 0, text)
        XCTAssertEqual(text.trimmingCharacters(in: .whitespacesAndNewlines), "ok \(count)")
    }
}
