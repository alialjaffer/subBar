package enum CloseAction: Equatable {
    case hide, quit

    package static func afterClose(trayShown: Bool) -> CloseAction {
        trayShown ? .hide : .quit
    }
}
