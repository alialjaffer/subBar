import CGtk
import GtkKit

@MainActor
func editorChip(_ label: String, isSelected: Bool, action: @escaping @MainActor () -> Void) -> Button {
    let chip = Button(label, onClick: action)
        .css("chip", "text-11-5-medium")
        .accessibleLabel(label)
    EditorCSS.set("selected", on: chip, isSelected)
    return chip
}

@MainActor
func editorChipFlow(_ chips: [Widget]) -> Widget {
    let flow = FlowBox(children: chips, homogeneous: false, rowSpacing: 6, columnSpacing: 6)
    gtk_flow_box_set_selection_mode(OpaquePointer(flow.pointer), GTK_SELECTION_NONE)
    return flow
}
