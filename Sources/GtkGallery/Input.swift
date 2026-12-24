import GtkKit

@MainActor
func sectionInputs() -> Widget {
    buildInputGallery()
}

@MainActor
func buildInputGallery() -> Widget {
    let status = Label("Ready")
        .css("caption")
        .xalign(0)
    let dropdown = Dropdown(["Daily", "Weekly", "Monthly"], selected: 2) { index in
        status.setText("Dropdown: \(index)")
    }
    let menuContent = Box(.vertical, spacing: 6, children: [
        Label("Popover content").css("heading").xalign(0),
        Button("First") { status.setText("Menu: First") },
        Button("Second") { status.setText("Menu: Second") }
    ]).margin(12)
    let menu = MenuButton(label: "Menu", content: menuContent)
    let date = DateField { value in
        status.setText("Date changed")
        _ = value
    }
    let dragSource = Label("Drag me")
        .css("card")
        .margin(4)
        .draggable(text: "Dragged text")
    let dropLabel = Label("Drop text here")
        .css("card")
        .margin(4)
        .dropTarget { text in
            status.setText("Dropped: \(text)")
        } onHover: { hovering in
            status.setText(hovering ? "Hovering over drop target" : "Ready")
        }
    let fileDrop = Label("Drop files here")
        .css("card")
        .margin(4)
        .fileDropTarget { urls in
            status.setText("Files: \(urls.count)")
        } onHover: { hovering in
            if hovering {
                status.setText("Hovering over files")
            }
        }
    let dialogButtons = Box(.horizontal, spacing: 8, children: [
        Button("Open") {
            Task {
                let url = await Dialogs.openFile(filter: FileFilter(name: "CSV", patterns: ["*.csv"]))
                status.setText(url?.lastPathComponent ?? "Open cancelled")
            }
        },
        Button("Save") {
            Task {
                let url = await Dialogs.saveFile(name: "subscriptions.csv")
                status.setText(url?.lastPathComponent ?? "Save cancelled")
            }
        },
        Button("Alert") {
            Task {
                let choice = await Dialogs.alert(title: "Delete item?", detail: "This cannot be undone.", buttons: ["Cancel", "Delete"])
                status.setText("Alert choice: \(choice)")
            }
        }
    ])
    let datePicker = Box(.horizontal, spacing: 8, children: [
        Label("Date"),
        date
    ])
    let menuRow = Box(.horizontal, spacing: 8, children: [
        Label("Menu"),
        menu
    ])
    let dropdownRow = Box(.horizontal, spacing: 8, children: [
        Label("Repeat"),
        dropdown
    ])
    let dragRow = Box(.horizontal, spacing: 8, children: [
        dragSource,
        dropLabel,
        fileDrop
    ])
    return Box(.vertical, spacing: 12, children: [
        Label("Input").css("title").xalign(0),
        dropdownRow,
        menuRow,
        datePicker,
        dragRow,
        dialogButtons,
        status
    ]).margin(20)
}
