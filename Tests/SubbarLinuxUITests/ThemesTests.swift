import SubbarCore
import XCTest
@testable import SubbarLinuxUI

@MainActor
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
}
