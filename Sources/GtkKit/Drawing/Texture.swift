import CGtk
import Foundation

@MainActor
public final class Texture {
    nonisolated(unsafe) public let pointer: OpaquePointer

    init(pointer: OpaquePointer) {
        self.pointer = pointer
    }

    public convenience init?(data: Data) {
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
        self.init(pointer: texture)
    }

    public convenience init?(rgba: Data, width: Int, height: Int) {
        guard width > 0, height > 0, rgba.count == width * height * 4 else { return nil }
        let bytes = rgba.withUnsafeBytes { raw in
            g_bytes_new(raw.baseAddress, UInt(rgba.count))
        }
        let texture = gdk_memory_texture_new(
            Int32(width),
            Int32(height),
            GDK_MEMORY_R8G8B8A8,
            bytes,
            UInt(width * 4)
        )
        g_bytes_unref(bytes)
        guard let texture else { return nil }
        self.init(pointer: texture)
    }

    public var width: Int {
        Int(gdk_texture_get_width(pointer))
    }

    public var height: Int {
        Int(gdk_texture_get_height(pointer))
    }

    public func rgba() -> Data {
        let pixelWidth = width
        let pixelHeight = height
        guard pixelWidth > 0, pixelHeight > 0 else { return Data() }
        let stride = pixelWidth * 4
        var data = Data(count: stride * pixelHeight)
        let downloader = gdk_texture_downloader_new(pointer)!
        defer { gdk_texture_downloader_free(downloader) }
        gdk_texture_downloader_set_format(downloader, GDK_MEMORY_R8G8B8A8)
        data.withUnsafeMutableBytes { raw in
            gdk_texture_downloader_download_into(downloader, raw.bindMemory(to: UInt8.self).baseAddress, UInt(stride))
        }
        return data
    }

    public func scaled(width newWidth: Int, height newHeight: Int) -> Texture? {
        guard newWidth > 0, newHeight > 0 else { return nil }
        let pixels = rgba()
        guard !pixels.isEmpty else { return nil }
        let bytes = pixels.withUnsafeBytes { raw in
            g_bytes_new(raw.baseAddress, UInt(pixels.count))
        }
        let source = gdk_pixbuf_new_from_bytes(
            bytes,
            GDK_COLORSPACE_RGB,
            1,
            8,
            Int32(width),
            Int32(height),
            Int32(width * 4)
        )
        g_bytes_unref(bytes)
        guard let source else { return nil }
        defer { g_object_unref(UnsafeMutableRawPointer(source)) }
        let resized = gdk_pixbuf_scale_simple(
            source,
            Int32(newWidth),
            Int32(newHeight),
            GDK_INTERP_BILINEAR
        )
        guard let resized else { return nil }
        defer { g_object_unref(UnsafeMutableRawPointer(resized)) }
        let stride = Int(gdk_pixbuf_get_rowstride(resized))
        guard stride == newWidth * 4, let pixels = gdk_pixbuf_get_pixels(resized) else { return nil }
        let scaledPixels = Data(bytes: pixels, count: stride * newHeight)
        return Texture(rgba: scaledPixels, width: newWidth, height: newHeight)
    }

    deinit {
        g_object_unref(UnsafeMutableRawPointer(pointer))
    }
}
