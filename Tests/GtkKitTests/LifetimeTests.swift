import CGtk
import Observation
import XCTest
@testable import GtkKit

@MainActor @Observable private final class CountModel {
    var count = 0
}

private final class WeakRef {
    weak var value: AnyObject?

    init(_ value: AnyObject) {
        self.value = value
    }
}

@MainActor
private final class Screen: Box {
    private(set) var count = 0
    private let counter: Label
    let increment: Button

    init() {
        counter = Label("0")
        increment = Button("+")
        super.init(.vertical, spacing: 4)
        append(counter)
        append(Box(.horizontal, children: [increment]))
        increment.onClick { [weak self] in
            self?.bump()
        }
    }

    private func bump() {
        count += 1
        counter.setText("\(count)")
    }
}

final class LifetimeTests: XCTestCase {
    func testSubclassWithNestedStateSurvivesCallerDroppingIt() {
        MainActor.assumeIsolated {
            ensureGtk()
            let window = Window(title: "screen")
            var screen: Screen? = Screen()
            weak let weakScreen = screen
            let button = screen!.increment
            window.content(screen!)
            screen = nil
            XCTAssertNotNil(weakScreen)
            gtkkit_emit(button.pointer, "clicked")
            gtkkit_emit(button.pointer, "clicked")
            XCTAssertEqual(weakScreen?.count, 2)
            withExtendedLifetime(window) {}
        }
    }

    func testRemovedChildIsReleased() {
        MainActor.assumeIsolated {
            ensureGtk()
            let box = Box(.vertical)
            var child: Label? = Label("removed")
            weak let weakChild = child
            box.append(child!)
            child = nil
            XCTAssertNotNil(weakChild)
            box.removeAll()
            XCTAssertNil(weakChild)
        }
    }

    func testRebuiltLiveSubtreeIsReleased() {
        MainActor.assumeIsolated {
            ensureGtk()
            let model = CountModel()
            var built: [WeakRef] = []
            let live = Live {
                let label = Label("\(model.count)")
                built.append(WeakRef(label))
                return label
            }
            withExtendedLifetime(live) {}
            model.count = 1
            runLoop()
            XCTAssertEqual(built.count, 2)
            XCTAssertNil(built[0].value)
            XCTAssertNotNil(built[1].value)
        }
    }

    func testDestroyedWindowReleasesWholeTree() {
        MainActor.assumeIsolated {
            ensureGtk()
            var window: Window? = Window(title: "tree")
            weak var weakLeaf: Label?
            do {
                let leaf = Label("leaf")
                weakLeaf = leaf
                window?.content(Box(.vertical, children: [Box(.horizontal, children: [leaf])]))
            }
            XCTAssertNotNil(weakLeaf)
            window?.destroy()
            window = nil
            runLoop()
            XCTAssertNil(weakLeaf)
        }
    }

    func testApplicationKeepsWindowUntilDestroyed() {
        MainActor.assumeIsolated {
            ensureGtk()
            let app = Application(id: "com.subbar.gtkkit.lifetime")
            XCTAssertNotEqual(g_application_register(app.appPointer, nil, nil), 0)
            var window: Window? = Window(title: "kept")
            weak let weakWindow = window
            app.add(window!)
            window = nil
            XCTAssertNotNil(weakWindow)
            weakWindow?.destroy()
            XCTAssertNil(weakWindow)
        }
    }
}
