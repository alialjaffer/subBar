import CGtk
import Foundation
import Observation

@MainActor
private enum Tracking {
    private static var depth = 0
    private static var waiting: [@MainActor () -> Void] = []

    static func whenFree(_ work: @escaping @MainActor () -> Void) {
        guard depth > 0 else { return work() }
        waiting.append(work)
    }

    static func observe(_ work: @MainActor () -> Void, onChange: @escaping @MainActor () -> Void) {
        depth += 1
        withObservationTracking(work) {
            if Thread.isMainThread {
                MainActor.assumeIsolated(onChange)
            } else {
                Task { @MainActor in onChange() }
            }
        }
        depth -= 1
        while depth == 0, !waiting.isEmpty { waiting.removeFirst()() }
    }
}

private func liveIdle(_ data: UnsafeMutableRawPointer?) -> Int32 {
    guard let data else { return 0 }
    let state = Unmanaged<LiveState>.fromOpaque(data).takeUnretainedValue()
    MainActor.assumeIsolated {
        state.runScheduled()
    }
    return 0
}

private func liveDestroy(_ data: UnsafeMutableRawPointer?) {
    guard let data else { return }
    let state = Unmanaged<LiveState>.fromOpaque(data).takeUnretainedValue()
    MainActor.assumeIsolated {
        state.stop()
    }
    Unmanaged<LiveState>.fromOpaque(data).release()
}

@MainActor
private final class LiveState {
    let container: UnsafeMutablePointer<GtkWidget>
    let build: @MainActor () -> Widget
    var current: Widget?
    var scheduled = false
    var sourceID: UInt32 = 0
    var stopped = false

    init(container: UnsafeMutablePointer<GtkWidget>, build: @escaping @MainActor () -> Widget) {
        self.container = container
        self.build = build
    }

    func start() {
        Tracking.whenFree { [self] in
            if !stopped { rebuild() }
        }
    }

    func schedule() {
        guard !stopped, !scheduled else { return }
        scheduled = true
        sourceID = g_idle_add_full(
            G_PRIORITY_DEFAULT_IDLE,
            liveIdle,
            Unmanaged.passUnretained(self).toOpaque(),
            nil
        )
    }

    func runScheduled() {
        scheduled = false
        sourceID = 0
        guard !stopped else { return }
        rebuild()
    }

    func rebuild() {
        var child: Widget?
        Tracking.observe {
            child = build()
        } onChange: { [weak self] in
            self?.schedule()
        }
        guard let child else { return }
        let box = UnsafeMutableRawPointer(container).assumingMemoryBound(to: GtkBox.self)
        if let current {
            disownChild(current.pointer, from: container)
            if gtk_widget_get_parent(current.pointer) == container {
                gtk_box_remove(box, current.pointer)
            }
        }
        adoptChild(child, into: container)
        current = child
        gtk_box_append(box, child.pointer)
    }

    func stop() {
        guard !stopped else { return }
        stopped = true
        if sourceID != 0 {
            g_source_remove(sourceID)
            sourceID = 0
        }
        if let current {
            disownChild(current.pointer, from: container)
        }
        current = nil
    }
}

@MainActor
public final class Live: Widget {
    private let state: LiveState

    public init(_ build: @escaping @MainActor () -> Widget) {
        let container = gtk_box_new(GTK_ORIENTATION_VERTICAL, 0)!
        let state = LiveState(container: container, build: build)
        self.state = state
        super.init(container)
        let pointer = Unmanaged.passRetained(state).toOpaque()
        "gtkkit.live".withCString {
            gtkkit_set_data_full(UnsafeMutableRawPointer(container), $0, pointer, liveDestroy)
        }
        state.start()
    }
}

@MainActor
public final class Untracked: Box {
    public init(_ build: @escaping @MainActor () -> Widget) {
        super.init(.vertical)
        Tracking.whenFree { self.append(build()) }
    }
}

private func bindDestroy(_ data: UnsafeMutableRawPointer?) {
    guard let data else { return }
    let state = Unmanaged<BindState>.fromOpaque(data).takeUnretainedValue()
    MainActor.assumeIsolated {
        state.stop()
    }
    Unmanaged<BindState>.fromOpaque(data).release()
}

@MainActor
private final class BindState {
    let perform: @MainActor () -> Void
    var scheduled = false
    var sourceID: UInt32 = 0
    var stopped = false

    init(perform: @escaping @MainActor () -> Void) {
        self.perform = perform
    }

    func start() {
        Tracking.whenFree { [self] in
            if !stopped { run() }
        }
    }

    func schedule() {
        guard !stopped, !scheduled else { return }
        scheduled = true
        sourceID = g_idle_add_full(
            G_PRIORITY_DEFAULT_IDLE,
            bindIdle,
            Unmanaged.passUnretained(self).toOpaque(),
            nil
        )
    }

    func runScheduled() {
        scheduled = false
        sourceID = 0
        guard !stopped else { return }
        run()
    }

    func run() {
        Tracking.observe {
            perform()
        } onChange: { [weak self] in
            self?.schedule()
        }
    }

    func stop() {
        guard !stopped else { return }
        stopped = true
        if sourceID != 0 {
            g_source_remove(sourceID)
            sourceID = 0
        }
    }
}

private func bindIdle(_ data: UnsafeMutableRawPointer?) -> Int32 {
    guard let data else { return 0 }
    let state = Unmanaged<BindState>.fromOpaque(data).takeUnretainedValue()
    MainActor.assumeIsolated {
        state.runScheduled()
    }
    return 0
}

@MainActor private var bindCounter = 0

extension Widget {
    @discardableResult
    public final func bind(_ update: @escaping @MainActor (Self) -> Void) -> Self {
        bindCounter += 1
        let key = "gtkkit.bind.\(bindCounter)"
        let state = BindState { [weak self] in
            guard let self else { return }
            update(self)
        }
        let pointerValue = Unmanaged.passRetained(state).toOpaque()
        key.withCString {
            gtkkit_set_data_full(UnsafeMutableRawPointer(pointer), $0, pointerValue, bindDestroy)
        }
        state.start()
        return self
    }
}
