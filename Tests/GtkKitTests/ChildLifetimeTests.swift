import XCTest
@testable import GtkKit

final class ChildLifetimeTests: XCTestCase {
    func testRotatedScaledReleasesItsChildWithItself() {
        MainActor.assumeIsolated {
            ensureGtk()
            weak var weakChild: Label?
            var parent: RotatedScaled? = {
                let child = Label("rotated")
                weakChild = child
                return RotatedScaled(child, angleDegrees: 10, scale: 1.1)
            }()
            XCTAssertNotNil(parent)
            XCTAssertNotNil(weakChild)
            parent = nil
            XCTAssertNil(weakChild)
        }
    }

    func testTransitionReleasesChildrenItStopsShowing() {
        MainActor.assumeIsolated {
            ensureGtk()
            weak var weakOld: Label?
            let transition = Transition([Label("a")], effect: .crossfade)
            do {
                let old = Label("old")
                weakOld = old
                transition.setChildren([old])
            }
            XCTAssertNotNil(weakOld)
            transition.setChildren([Label("new")])
            XCTAssertNil(weakOld)
            XCTAssertEqual(transition.selectedIndex, 0)
        }
    }

    func testCanvasReleasesItsDrawClosureWithItself() {
        MainActor.assumeIsolated {
            ensureGtk()
            final class Marker {}
            weak var weakMarker: Marker?
            var canvas: Canvas? = {
                let marker = Marker()
                weakMarker = marker
                return Canvas { _, _, _ in _ = marker }
            }()
            XCTAssertNotNil(canvas)
            XCTAssertNotNil(weakMarker)
            canvas = nil
            XCTAssertNil(weakMarker)
        }
    }
}
