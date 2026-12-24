import CGtk

@_silgen_name("_dispatch_get_main_queue_handle_4CF")
private func dispatchMainQueueHandle() -> Int32

@MainActor
public enum Loop {
    private static var installed = false

    public static func install() {
        guard !installed else { return }
        installed = true
        gtkkit_touch_main_queue()
        _ = gtkkit_watch_dispatch_fd(dispatchMainQueueHandle())
    }
}
