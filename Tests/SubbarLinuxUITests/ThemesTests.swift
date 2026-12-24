import CGtk
import Foundation
import GtkKit
import SubbarCore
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
}

@MainActor
private func scalesPicture() throws {
    let source = FileManager.default.temporaryDirectory.appending(path: "picture-\(UUID().uuidString).png")
    defer { try? FileManager.default.removeItem(at: source) }
    let pixbuf = try XCTUnwrap(gdk_pixbuf_new(GDK_COLORSPACE_RGB, 0, 8, 2400, 1200))
    var error: UnsafeMutablePointer<GError>? = nil
    XCTAssertNotEqual(gdk_pixbuf_savev(pixbuf, source.path, "png", nil, nil, &error), 0)
    let data = try XCTUnwrap(PictureImport.jpeg(from: source))
    XCTAssertEqual(Array(data.prefix(2)), [0xFF, 0xD8])
    let texture = try XCTUnwrap(Texture(data: data))
    XCTAssertEqual(texture.width, 1600)
    XCTAssertEqual(texture.height, 800)
}
