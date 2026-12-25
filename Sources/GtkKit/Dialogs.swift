import CGtk
import Foundation

public struct FileFilter: Sendable {
    public let name: String
    public let patterns: [String]

    public init(name: String, patterns: [String]) {
        self.name = name
        self.patterns = patterns
    }
}

private final class FileDialogBox {
    let dialog: OpaquePointer
    let continuation: CheckedContinuation<URL?, Never>

    init(dialog: OpaquePointer, continuation: CheckedContinuation<URL?, Never>) {
        self.dialog = dialog
        self.continuation = continuation
    }

    deinit {
        g_object_unref(UnsafeMutableRawPointer(dialog))
    }
}

private final class AlertDialogBox {
    let dialog: OpaquePointer
    let continuation: CheckedContinuation<Int, Never>

    init(dialog: OpaquePointer, continuation: CheckedContinuation<Int, Never>) {
        self.dialog = dialog
        self.continuation = continuation
    }

    deinit {
        g_object_unref(UnsafeMutableRawPointer(dialog))
    }
}

private func dialogURL(_ file: OpaquePointer?) -> URL? {
    guard let file else { return nil }
    defer { g_object_unref(UnsafeMutableRawPointer(file)) }
    if let path = g_file_get_path(file) {
        let value = String(cString: path)
        g_free(path)
        return URL(fileURLWithPath: value)
    }
    if let uri = g_file_get_uri(file) {
        let value = String(cString: uri)
        g_free(uri)
        return URL(string: value)
    }
    return nil
}

private func fileDialogCallback(_ source: UnsafeMutablePointer<GObject>?, _ result: OpaquePointer?, _ data: gpointer?) {
    guard let source, let result, let data else { return }
    let box = Unmanaged<FileDialogBox>.fromOpaque(data).takeRetainedValue()
    var error: UnsafeMutablePointer<GError>?
    let dialog = OpaquePointer(source)
    let file = gtk_file_dialog_open_finish(dialog, result, &error)
    if let error {
        g_error_free(error)
    }
    box.continuation.resume(returning: dialogURL(file))
}

private func folderDialogCallback(_ source: UnsafeMutablePointer<GObject>?, _ result: OpaquePointer?, _ data: gpointer?) {
    guard let data else { return }
    let box = Unmanaged<FileDialogBox>.fromOpaque(data).takeRetainedValue()
    let file = gtk_file_dialog_select_folder_finish(box.dialog, result, nil)
    box.continuation.resume(returning: dialogURL(file))
}

private func saveDialogCallback(_ source: UnsafeMutablePointer<GObject>?, _ result: OpaquePointer?, _ data: gpointer?) {
    guard let source, let result, let data else { return }
    let box = Unmanaged<FileDialogBox>.fromOpaque(data).takeRetainedValue()
    var error: UnsafeMutablePointer<GError>?
    let dialog = OpaquePointer(source)
    let file = gtk_file_dialog_save_finish(dialog, result, &error)
    if let error {
        g_error_free(error)
    }
    box.continuation.resume(returning: dialogURL(file))
}

private func alertDialogCallback(_ source: UnsafeMutablePointer<GObject>?, _ result: OpaquePointer?, _ data: gpointer?) {
    guard let source, let result, let data else { return }
    let box = Unmanaged<AlertDialogBox>.fromOpaque(data).takeRetainedValue()
    var error: UnsafeMutablePointer<GError>?
    let dialog = OpaquePointer(source)
    let response = gtk_alert_dialog_choose_finish(dialog, result, &error)
    if let error {
        g_error_free(error)
    }
    box.continuation.resume(returning: Int(response))
}

public enum Dialogs {
    @MainActor
    public static func openFile(filter: FileFilter? = nil, title: String? = nil) async -> URL? {
        let dialog = gtk_file_dialog_new()!
        gtk_file_dialog_set_modal(dialog, 1)
        if let title {
            gtk_file_dialog_set_title(dialog, title)
        }
        if let filter {
            let fileFilter = gtk_file_filter_new()!
            gtk_file_filter_set_name(fileFilter, filter.name)
            for pattern in filter.patterns {
                gtk_file_filter_add_pattern(fileFilter, pattern)
            }
            gtk_file_dialog_set_default_filter(dialog, fileFilter)
            g_object_unref(UnsafeMutableRawPointer(fileFilter))
        }
        return await withCheckedContinuation { continuation in
            let box = FileDialogBox(dialog: dialog, continuation: continuation)
            let callback: GAsyncReadyCallback = fileDialogCallback
            gtk_file_dialog_open(dialog, nil, nil, callback, Unmanaged.passRetained(box).toOpaque())
        }
    }

    @MainActor
    public static func openFolder(title: String? = nil) async -> URL? {
        let dialog = gtk_file_dialog_new()!
        gtk_file_dialog_set_modal(dialog, 1)
        if let title {
            gtk_file_dialog_set_title(dialog, title)
        }
        return await withCheckedContinuation { continuation in
            let box = FileDialogBox(dialog: dialog, continuation: continuation)
            let callback: GAsyncReadyCallback = folderDialogCallback
            gtk_file_dialog_select_folder(dialog, nil, nil, callback, Unmanaged.passRetained(box).toOpaque())
        }
    }

    @MainActor
    public static func saveFile(name: String, title: String? = nil) async -> URL? {
        let dialog = gtk_file_dialog_new()!
        gtk_file_dialog_set_modal(dialog, 1)
        if let title {
            gtk_file_dialog_set_title(dialog, title)
        }
        gtk_file_dialog_set_initial_name(dialog, name)
        return await withCheckedContinuation { continuation in
            let box = FileDialogBox(dialog: dialog, continuation: continuation)
            let callback: GAsyncReadyCallback = saveDialogCallback
            gtk_file_dialog_save(dialog, nil, nil, callback, Unmanaged.passRetained(box).toOpaque())
        }
    }

    @MainActor
    public static func alert(title: String, detail: String, buttons: [String]) async -> Int {
        let dialog = OpaquePointer(g_object_new_with_properties(gtk_alert_dialog_get_type(), 0, nil, nil))!
        gtk_alert_dialog_set_message(dialog, title)
        gtk_alert_dialog_set_detail(dialog, detail)
        inputCStrings(buttons) { strings in
            gtk_alert_dialog_set_buttons(dialog, strings)
        }
        return await withCheckedContinuation { continuation in
            let box = AlertDialogBox(dialog: dialog, continuation: continuation)
            let callback: GAsyncReadyCallback = alertDialogCallback
            gtk_alert_dialog_choose(dialog, nil, nil, callback, Unmanaged.passRetained(box).toOpaque())
        }
    }
}
