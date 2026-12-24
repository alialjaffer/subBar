import GtkKit

@MainActor
func sectionControls() -> Widget {
    let toggle = Toggle(isOn: true)
    let slider = Slider(value: 0.4, min: 0, max: 1, step: 0.05).sizeRequest(width: 240)
    let spinner = Spinner().spinning()
    let button = Button("Button with a child", onClick: {})
    let icon = Icon("document-open-symbolic", pixelSize: 24)
    let row = Box(.horizontal, spacing: 12, children: [icon, button, toggle, slider, spinner])
        .align(vertical: .center)
    return Box(.vertical, spacing: 8, children: [
        Label("Controls").css("heading").xalign(0),
        row,
        Button(child: Label("Child label"), onClick: {}).tooltip("A button with a label child"),
    ])
}

@MainActor
func sectionEntries() -> Widget {
    let entry = Entry("Editable text", placeholder: "Name")
    let secure = SecureEntry("secret", placeholder: "Password")
    let area = TextArea("Multi line\ntext area").sizeRequest(height: 90)
    return Box(.vertical, spacing: 8, children: [
        Label("Text input").css("heading").xalign(0),
        entry,
        secure,
        area,
    ])
}

@MainActor
func sectionLayout() -> Widget {
    let grid = Grid(columnSpacing: 8, rowSpacing: 8)
        .attach(Label("Row one").css("card"), column: 0, row: 0)
        .attach(Label("Row two").css("card"), column: 1, row: 0)
        .attach(Label("Row three").css("card"), column: 0, row: 1, width: 2)
    let flow = FlowBox(children: (1...6).map { Label("Chip \($0)").css("card") }, rowSpacing: 6, columnSpacing: 6)
    let overlay = Overlay(child: Label("Overlay base").css("card").sizeRequest(width: 300, height: 80))
        .addOverlay(Label("Badge").css("badge").align(horizontal: .end, vertical: .start))
    return Box(.vertical, spacing: 8, children: [
        Label("Layout").css("heading").xalign(0),
        grid,
        flow,
        overlay,
    ])
}
