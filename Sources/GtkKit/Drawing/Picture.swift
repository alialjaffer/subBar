import CGtk
import Foundation

@MainActor
public final class Picture: Widget {
    public init(_ texture: Texture) {
        let picture = gtk_picture_new_for_paintable(texture.pointer)!
        super.init(picture)
        keep(texture)
        configure(picture)
    }

    public convenience init?(data: Data) {
        guard let texture = Texture(data: data) else { return nil }
        self.init(texture)
    }

    public convenience init?(rgba: Data, width: Int, height: Int) {
        guard let texture = Texture(rgba: rgba, width: width, height: height) else { return nil }
        self.init(texture)
    }

    public func setTexture(_ texture: Texture) {
        gtk_picture_set_paintable(OpaquePointer(pointer), texture.pointer)
        keep(texture)
    }

    private func configure(_ widget: UnsafeMutablePointer<GtkWidget>) {
        let picture = OpaquePointer(widget)
        gtk_picture_set_content_fit(picture, GTK_CONTENT_FIT_CONTAIN)
        gtk_picture_set_can_shrink(picture, 1)
    }
}
