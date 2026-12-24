import GtkKit

@MainActor
func buildWindow() -> Window {
    let left = Box(.vertical, spacing: 12, children: [
        Label("GtkKit gallery").css("title").xalign(0),
        Label("Labels wrap, ellipsize and keep their alignment when the window is narrow. This line is long enough to wrap.")
            .wrap().xalign(0),
        sectionControls(),
        sectionEntries(),
        sectionLayout(),
    ]).margin(20)
    let right = Box(.vertical, spacing: 12, children: [
        drawingGallery(),
        buildInputGallery(),
    ]).margin(20)
    let columns = Box(.horizontal, spacing: 12, children: [left, right])
    return Window(title: "GtkGallery")
        .defaultSize(width: 1240, height: 940)
        .content(ScrollArea(columns))
}

@MainActor
func main() {
    let app = Application(id: "com.subbar.gtkgallery")
    var window: Window?
    app.onActivate {
        if window == nil {
            let created = buildWindow()
            app.add(created)
            window = created
        }
        window?.present()
    }
    app.hold()
    _ = app.run()
}

main()
