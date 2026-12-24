import GtkKit

@MainActor
func buildWindow() -> Window {
    let column = Box(.vertical, spacing: 12, children: [
        Label("GtkKit gallery").css("title").xalign(0),
        Label("Labels wrap, ellipsize and keep their alignment when the window is narrow. This line is long enough to wrap.")
            .wrap().xalign(0),
        sectionControls(),
        sectionEntries(),
        sectionLayout(),
        buildInputGallery(),
        drawingGallery(),
    ]).margin(20)
    return Window(title: "GtkGallery")
        .defaultSize(width: 880, height: 900)
        .content(ScrollArea(column))
}

@MainActor
func main() {
    let app = Application(id: "com.subbar.gtkgallery")
    var window: Window?
    app.onActivate {
        if window == nil {
            window = buildWindow()
        }
        window?.present()
    }
    app.hold()
    _ = app.run()
}

main()
