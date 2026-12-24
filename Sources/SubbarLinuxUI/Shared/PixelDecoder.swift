import CGtk
import Foundation

enum PixelDecoder {
    static func decode(_ data: Data) -> PixelIcon? {
        guard !data.isEmpty else { return nil }
        let bytes = data.withUnsafeBytes { raw in
            g_bytes_new(raw.baseAddress, UInt(data.count))
        }
        var error: UnsafeMutablePointer<GError>? = nil
        let texture = gdk_texture_new_from_bytes(bytes, &error)
        g_bytes_unref(bytes)
        if let error {
            g_error_free(error)
        }
        guard let texture else { return nil }
        defer { g_object_unref(UnsafeMutableRawPointer(texture)) }
        let width = Int(gdk_texture_get_width(texture))
        let height = Int(gdk_texture_get_height(texture))
        guard width > 0, height > 0 else { return nil }
        let stride = width * 4
        var pixels = Data(count: stride * height)
        let downloader = gdk_texture_downloader_new(texture)!
        defer { gdk_texture_downloader_free(downloader) }
        gdk_texture_downloader_set_format(downloader, GDK_MEMORY_R8G8B8A8)
        pixels.withUnsafeMutableBytes { raw in
            gdk_texture_downloader_download_into(downloader, raw.bindMemory(to: UInt8.self).baseAddress, UInt(stride))
        }
        return PixelIcon(width: width, height: height, rgba: pixels)
    }
}
