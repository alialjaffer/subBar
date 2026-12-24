import CGtk

private func hoverCheck(_ data: UnsafeMutableRawPointer?) -> Int32 {
    guard let data else { return 0 }
    let tracker = Unmanaged<HoverTracker>.fromOpaque(data).takeUnretainedValue()
    MainActor.assumeIsolated {
        tracker.check()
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
    let motion: UnsafeMutableRawPointer
    let action: @MainActor (Bool) -> Void
    private var reported = false
    private var pending: UInt32 = 0

    init(motion: UnsafeMutableRawPointer, action: @escaping @MainActor (Bool) -> Void) {
        self.motion = motion
        self.action = action
    }

    func enter() {
        cancel()
        guard !reported else { return }
        reported = true
        action(true)
    }

    func leave() {
        cancel()
        pending = g_idle_add_full(G_PRIORITY_DEFAULT_IDLE, hoverCheck, Unmanaged.passUnretained(self).toOpaque(), nil)
    }

    func check() {
        pending = 0
        guard reported, gtkkit_motion_contains_pointer(motion) == 0 else { return }
        reported = false
        action(false)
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
        let tracker = HoverTracker(motion: motion, action: action)
        let trackerPointer = Unmanaged.passRetained(tracker).toOpaque()
        "gtkkit.hover".withCString {
            gtkkit_set_data_full(UnsafeMutableRawPointer(motion), $0, trackerPointer, hoverRelease)
        }
        connectClosure(UnsafeMutableRawPointer(motion), "enter") { _, _ in tracker.enter() }
        connectClosure(UnsafeMutableRawPointer(motion), "leave") { _, _ in tracker.leave() }
        gtkkit_add_controller(pointer, motion)
    }
}
