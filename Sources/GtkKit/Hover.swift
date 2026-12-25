import CGtk

private func hoverCheck(_ data: UnsafeMutableRawPointer?) -> Int32 {
    guard let data else { return 0 }
    let tracker = Unmanaged<HoverTracker>.fromOpaque(data).takeUnretainedValue()
    MainActor.assumeIsolated {
        tracker.settle()
    }
    return 0
}

private func hoverRelease(_ data: UnsafeMutableRawPointer?) {
    guard let data else { return }
    let tracker = Unmanaged<HoverTracker>.fromOpaque(data).takeUnretainedValue()
    MainActor.assumeIsolated {
        tracker.cancel()
    }
    Unmanaged<HoverTracker>.fromOpaque(data).release()
}

@MainActor
private final class HoverTracker {
    let action: @MainActor (Bool) -> Void
    private var isInside = false
    private var reported = false
    private var pending: UInt32 = 0

    init(action: @escaping @MainActor (Bool) -> Void) {
        self.action = action
    }

    func crossed(isInside: Bool) {
        cancel()
        self.isInside = isInside
        pending = g_idle_add_full(G_PRIORITY_DEFAULT_IDLE, hoverCheck, Unmanaged.passUnretained(self).toOpaque(), nil)
    }

    func settle() {
        pending = 0
        guard isInside != reported else { return }
        reported = isInside
        action(isInside)
    }

    func cancel() {
        guard pending != 0 else { return }
        g_source_remove(pending)
        pending = 0
    }
}

extension Widget {
    @MainActor
    func trackHover(_ action: @escaping @MainActor (Bool) -> Void) {
        guard let controller = gtk_event_controller_motion_new() else { return }
        let motion = UnsafeMutableRawPointer(controller)
        let tracker = HoverTracker(action: action)
        let trackerPointer = Unmanaged.passRetained(tracker).toOpaque()
        "gtkkit.hover".withCString {
            gtkkit_set_data_full(UnsafeMutableRawPointer(motion), $0, trackerPointer, hoverRelease)
        }
        connectClosure(UnsafeMutableRawPointer(motion), "enter") { _, _ in tracker.crossed(isInside: true) }
        connectClosure(UnsafeMutableRawPointer(motion), "leave") { _, _ in tracker.crossed(isInside: false) }
        gtkkit_add_controller(pointer, motion)
    }
}
