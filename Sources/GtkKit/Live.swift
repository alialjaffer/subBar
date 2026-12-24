import CGtk
import Foundation
import Observation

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
        rebuild()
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
        withObservationTracking {
            child = build()
        } onChange: { [weak self] in
            if Thread.isMainThread {
                MainActor.assumeIsolated {
                    self?.schedule()
                }
            } else {
                Task { @MainActor in
                    self?.schedule()
                }
            }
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
    let pointer: UnsafeMutablePointer<GtkWidget>
    let update: @MainActor (Widget) -> Void
    var scheduled = false
    var sourceID: UInt32 = 0
    var stopped = false

    init(pointer: UnsafeMutablePointer<GtkWidget>, update: @escaping @MainActor (Widget) -> Void) {
        self.pointer = pointer
        self.update = update
    }

    func start() {
        run()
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
        withObservationTracking {
            let widget = Widget(pointer)
            update(widget)
        } onChange: { [weak self] in
            if Thread.isMainThread {
                MainActor.assumeIsolated {
                    self?.schedule()
                }
            } else {
                Task { @MainActor in
                    self?.schedule()
                }
            }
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
    public final func bind(_ update: @escaping @MainActor (Widget) -> Void) -> Self {
        bindCounter += 1
        let key = "gtkkit.bind.\(bindCounter)"
        let state = BindState(pointer: pointer, update: update)
        let pointerValue = Unmanaged.passRetained(state).toOpaque()
        key.withCString {
            gtkkit_set_data_full(UnsafeMutableRawPointer(pointer), $0, pointerValue, bindDestroy)
        }
        state.start()
        return self
    }
}
