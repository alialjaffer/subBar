import CGtk
import Foundation

public enum PictureImport {
    public static let longestSide = 1600
    public static let jpegQuality = 75

    public static func jpeg(from file: URL) -> Data? {
        var error: UnsafeMutablePointer<GError>? = nil
        guard let source = gdk_pixbuf_new_from_file(file.path, &error) else {
            if let error { g_error_free(error) }
            return nil
        }
        defer { g_object_unref(UnsafeMutableRawPointer(source)) }
        let fitted = fit(source)
        defer {
            if fitted != source { g_object_unref(UnsafeMutableRawPointer(fitted)) }
        }
        return encode(fitted)
    }

    static func fitSize(width: Int, height: Int) -> (width: Int, height: Int) {
        let longest = max(width, height)
        guard longest > longestSide else { return (width, height) }
        let factor = Double(longestSide) / Double(longest)
        return (
            max(1, Int((Double(width) * factor).rounded())),
            max(1, Int((Double(height) * factor).rounded()))
        )
    }

    private static func fit(_ source: OpaquePointer) -> OpaquePointer {
        let size = fitSize(width: Int(gdk_pixbuf_get_width(source)), height: Int(gdk_pixbuf_get_height(source)))
        guard size.width != Int(gdk_pixbuf_get_width(source)) || size.height != Int(gdk_pixbuf_get_height(source))
        else { return source }
        return gdk_pixbuf_scale_simple(source, Int32(size.width), Int32(size.height), GDK_INTERP_BILINEAR) ?? source
    }

    private static func encode(_ pixbuf: OpaquePointer) -> Data? {
        var buffer: UnsafeMutablePointer<CChar>? = nil
        var size: Int = 0
        var keys: [UnsafeMutablePointer<CChar>?] = [strdup("quality"), nil]
        var values: [UnsafeMutablePointer<CChar>?] = [strdup(String(jpegQuality)), nil]
        defer {
            keys.forEach { $0.map { free($0) } }
            values.forEach { $0.map { free($0) } }
        }
        var error: UnsafeMutablePointer<GError>? = nil
        let saved = gdk_pixbuf_save_to_bufferv(pixbuf, &buffer, &size, "jpeg", &keys, &values, &error)
        if let error { g_error_free(error) }
        guard saved != 0, let buffer else { return nil }
        defer { g_free(buffer) }
        return Data(bytes: buffer, count: size)
    }
}
