#include <gtk/gtk.h>
#include <gio/gio.h>
#include <glib-unix.h>
#include <cairo.h>

static inline gpointer gtkkit_closure_new(gpointer data, GClosureMarshal marshal) {
    GClosure *closure = g_closure_new_simple(sizeof(GClosure), data);
    g_closure_set_marshal(closure, marshal);
    return closure;
}

static inline gpointer gtkkit_closure_payload(gpointer closure) {
    return ((GClosure *)closure)->data;
}

static inline gulong gtkkit_connect_closure(gpointer instance, const gchar *signal, gpointer closure) {
    return g_signal_connect_closure((GObject *)instance, signal, (GClosure *)closure, FALSE);
}

static inline void gtkkit_closure_on_finalize(gpointer closure, gpointer data, GClosureNotify notify) {
    g_closure_add_finalize_notifier((GClosure *)closure, data, notify);
}

static inline void gtkkit_set_accessible_label(GtkWidget *widget, const gchar *label) {
    gtk_accessible_update_property(GTK_ACCESSIBLE(widget), GTK_ACCESSIBLE_PROPERTY_LABEL, label, -1);
}

static inline void gtkkit_unref_widget(gpointer widget) {
    g_object_unref(widget);
}

static inline gdouble gtkkit_param_double(gconstpointer params, guint index) {
    return g_value_get_double(&((const GValue *)params)[index]);
}

static inline guint gtkkit_param_uint(gconstpointer params, guint index) {
    return g_value_get_uint(&((const GValue *)params)[index]);
}

static inline guint gtkkit_param_flags(gconstpointer params, guint index) {
    return g_value_get_flags(&((const GValue *)params)[index]);
}

static inline void gtkkit_return_boolean(gpointer value, gboolean result) {
    g_value_set_boolean((GValue *)value, result);
}

#include <stdint.h>
#include <unistd.h>

extern void _dispatch_main_queue_callback_4CF(void *);

static inline gboolean gtkkit_dispatch_source(gint fd, GIOCondition condition, gpointer data) {
    (void)condition;
    (void)data;
    uint64_t value = 0;
    (void)!read(fd, &value, sizeof value);
    _dispatch_main_queue_callback_4CF(NULL);
    return G_SOURCE_CONTINUE;
}

static inline guint gtkkit_watch_dispatch_fd(gint fd) {
    return g_unix_fd_add(fd, G_IO_IN, gtkkit_dispatch_source, NULL);
}

static inline gchar *gtkkit_text_view_get_text(GtkTextView *view) {
    GtkTextBuffer *buffer = gtk_text_view_get_buffer(view);
    GtkTextIter start;
    GtkTextIter end;
    gtk_text_buffer_get_bounds(buffer, &start, &end);
    return gtk_text_buffer_get_text(buffer, &start, &end, FALSE);
}

static inline void gtkkit_text_view_set_text(GtkTextView *view, const gchar *text) {
    gtk_text_buffer_set_text(gtk_text_view_get_buffer(view), text, -1);
}

static inline gpointer gtkkit_param_object(gconstpointer params, guint index) {
    return g_value_get_object(&((const GValue *)params)[index]);
}

static inline void gtkkit_gesture_set_button(gpointer gesture, guint button) {
    gtk_gesture_single_set_button(GTK_GESTURE_SINGLE(gesture), button);
}

static inline void gtkkit_add_controller(GtkWidget *widget, gpointer controller) {
    gtk_widget_add_controller(widget, GTK_EVENT_CONTROLLER(controller));
}

static inline void gtkkit_set_data_full(gpointer object, const gchar *key, gpointer data, GDestroyNotify destroy) {
    g_object_set_data_full((GObject *)object, key, data, destroy);
}

static inline gpointer gtkkit_get_data(gpointer object, const gchar *key) {
    return g_object_get_data((GObject *)object, key);
}

static inline void gtkkit_noop(void *context) {
    (void)context;
}

extern void dispatch_async_f(void *queue, void *context, void (*work)(void *));
extern char _dispatch_main_q[];

static inline void gtkkit_touch_main_queue(void) {
    dispatch_async_f(_dispatch_main_q, NULL, gtkkit_noop);
}

static inline void gtkkit_emit(gpointer instance, const gchar *signal) {
    g_signal_emit_by_name((GObject *)instance, signal);
}

static inline gpointer gtkkit_find_drop_target(GtkWidget *widget) {
    GListModel *controllers = gtk_widget_observe_controllers(widget);
    if (!controllers) {
        return NULL;
    }
    gpointer found = NULL;
    for (guint index = 0; index < g_list_model_get_n_items(controllers); index++) {
        gpointer item = g_list_model_get_item(controllers, index);
        if (GTK_IS_DROP_TARGET(item)) {
            found = item;
            break;
        }
        g_object_unref(item);
    }
    g_object_unref(controllers);
    return found;
}

static inline gboolean gtkkit_emit_drop(gpointer target, GValue *value) {
    gboolean result = FALSE;
    g_signal_emit_by_name((GObject *)target, "drop", value, 0.0, 0.0, &result);
    return result;
}

static inline gboolean gtkkit_motion_contains_pointer(gpointer motion) {
    return gtk_event_controller_motion_contains_pointer(GTK_EVENT_CONTROLLER_MOTION(motion));
}

static inline void gtkkit_add_action(gpointer application, gpointer action) {
    g_action_map_add_action(G_ACTION_MAP(application), G_ACTION(action));
}

static inline void gtkkit_notification_set_icon(GNotification *notification, const gchar *name) {
    GIcon *icon = g_themed_icon_new(name);
    g_notification_set_icon(notification, icon);
    g_object_unref(icon);
}

static inline gboolean gtkkit_dbus_name_available(GApplication *application, const gchar *name) {
    gboolean owns_connection = FALSE;
    GDBusConnection *connection = NULL;
    if (g_application_get_is_registered(application)) {
        connection = g_application_get_dbus_connection(application);
    }
    if (!connection) {
        connection = g_bus_get_sync(G_BUS_TYPE_SESSION, NULL, NULL);
        owns_connection = connection != NULL;
    }
    if (!connection) {
        return FALSE;
    }
    gboolean available = FALSE;
    GVariant *has_owner = g_dbus_connection_call_sync(
        connection,
        "org.freedesktop.DBus",
        "/org/freedesktop/DBus",
        "org.freedesktop.DBus",
        "NameHasOwner",
        g_variant_new("(s)", name),
        G_VARIANT_TYPE("(b)"),
        G_DBUS_CALL_FLAGS_NONE,
        1000,
        NULL,
        NULL);
    if (has_owner) {
        gboolean owned = FALSE;
        g_variant_get(has_owner, "(b)", &owned);
        g_variant_unref(has_owner);
        if (owned) {
            available = TRUE;
        }
    }
    if (!available) {
        GVariant *activatable = g_dbus_connection_call_sync(
            connection,
            "org.freedesktop.DBus",
            "/org/freedesktop/DBus",
            "org.freedesktop.DBus",
            "ListActivatableNames",
            NULL,
            G_VARIANT_TYPE("(as)"),
            G_DBUS_CALL_FLAGS_NONE,
            1000,
            NULL,
            NULL);
        if (activatable) {
            GVariant *list = g_variant_get_child_value(activatable, 0);
            gsize count = 0;
            const gchar **names = g_variant_get_strv(list, &count);
            for (gsize index = 0; index < count; index++) {
                if (g_strcmp0(names[index], name) == 0) {
                    available = TRUE;
                    break;
                }
            }
            g_free(names);
            g_variant_unref(list);
            g_variant_unref(activatable);
        }
    }
    if (owns_connection) {
        g_object_unref(connection);
    }
    return available;
}
