import GtkKit

@MainActor
func buildWindow() -> Window {
    let label = Label("GtkKit")
        .css("title")
        .margin(24)
    return Window(title: "GtkGallery")
        .defaultSize(width: 800, height: 600)
        .content(Box(.vertical, spacing: 8, children: [label]))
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
