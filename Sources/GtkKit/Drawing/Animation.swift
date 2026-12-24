import CGtk

private final class AnimationState: @unchecked Sendable {
    weak var widget: Widget?
    let duration: Double
    var onFrame: (@MainActor (Double) -> Void)?
    var completion: (@MainActor () -> Void)?
    var startTime: Int? = nil
    var tickID: UInt32 = 0
    var finished = false

    init(duration: Double, onFrame: @escaping @MainActor (Double) -> Void, completion: (@MainActor () -> Void)?) {
        self.duration = duration
        self.onFrame = onFrame
        self.completion = completion
    }
}

@MainActor
public final class Animation {
    private let state: AnimationState

    fileprivate init(state: AnimationState) {
        self.state = state
    }

    public var isFinished: Bool {
        state.finished
    }

    public func cancel() {
        guard !state.finished else { return }
        state.finished = true
        if state.tickID != 0, let widget = state.widget {
            gtk_widget_remove_tick_callback(widget.pointer, state.tickID)
        }
        state.tickID = 0
        state.onFrame = nil
        state.completion = nil
    }
}

extension Widget {
    @discardableResult
    public func animate(
        duration: Double = 0.25,
        onFrame: @escaping @MainActor (Double) -> Void,
        completion: (@MainActor () -> Void)? = nil
    ) -> Animation {
        let state = AnimationState(duration: duration, onFrame: onFrame, completion: completion)
        state.widget = self
        let animation = Animation(state: state)
        if !animationsEnabled() || duration <= 0 {
            state.finished = true
            state.onFrame = nil
            state.completion = nil
            onFrame(1)
            completion?()
            return animation
        }
        keep(state)
        let userData = Unmanaged.passUnretained(state).toOpaque()
        state.tickID = gtk_widget_add_tick_callback(pointer, animationTick, userData, nil)
        return animation
    }
}

private func animationsEnabled() -> Bool {
    guard let settings = gtk_settings_get_default() else { return true }
    var value = GValue()
    g_value_init(&value, GType(5 << 2))
    defer { g_value_unset(&value) }
    g_object_get_property(
        UnsafeMutableRawPointer(settings).assumingMemoryBound(to: GObject.self),
        "gtk-enable-animations",
        &value
    )
    return g_value_get_boolean(&value) != 0
}

private func animationTick(
    _ widget: UnsafeMutablePointer<GtkWidget>?,
    _ clock: OpaquePointer?,
    _ userData: UnsafeMutableRawPointer?
) -> gboolean {
    guard let clock, let userData else { return 0 }
    let state = Unmanaged<AnimationState>.fromOpaque(userData).takeUnretainedValue()
    let now = gdk_frame_clock_get_frame_time(clock)
    return MainActor.assumeIsolated {
        if state.finished { return 0 }
        if state.startTime == nil {
            state.startTime = now
        }
        let elapsed = Double(now - (state.startTime ?? now)) / 1_000_000
        let progress = min(1, max(0, elapsed / state.duration))
        state.onFrame?(progress)
        if progress >= 1 {
            state.finished = true
            state.tickID = 0
            let completion = state.completion
            state.onFrame = nil
            state.completion = nil
            completion?()
            return 0
        }
        return 1
    }
}
