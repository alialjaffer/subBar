import CGtk

@MainActor private var applicationNameSet = false

extension Application {
    public func setDisplayName(_ name: String) {
        guard !applicationNameSet else { return }
        applicationNameSet = true
        name.withCString { g_set_application_name($0) }
    }

    public func notificationsAvailable() -> Bool {
        serviceAvailable("org.freedesktop.Notifications")
    }

    func serviceAvailable(_ name: String) -> Bool {
        name.withCString { gtkkit_dbus_name_available(appPointer, $0) != 0 }
    }

    @discardableResult
    public func notify(id: String, title: String, body: String, iconName: String? = nil) -> Bool {
        if g_application_get_is_registered(appPointer) == 0 {
            guard g_application_register(appPointer, nil, nil) != 0 else { return false }
        }
        guard notificationsAvailable() else { return false }
        let notification = title.withCString { g_notification_new($0) }!
        body.withCString { g_notification_set_body(notification, $0) }
        if let iconName {
            iconName.withCString { gtkkit_notification_set_icon(notification, $0) }
        }
        "app.open-panel".withCString { g_notification_set_default_action(notification, $0) }
        id.withCString { g_application_send_notification(appPointer, $0, notification) }
        g_object_unref(UnsafeMutableRawPointer(notification))
        return true
    }

    func installOpenPanelAction() {
        let action = "open-panel".withCString { g_simple_action_new($0, nil)! }
        connectClosure(UnsafeMutableRawPointer(action), "activate") { [weak self] _, _ in
            guard let self else { return }
            g_application_activate(self.appPointer)
        }
        gtkkit_add_action(UnsafeMutableRawPointer(pointer), UnsafeMutableRawPointer(action))
        g_object_unref(UnsafeMutableRawPointer(action))
    }
}
