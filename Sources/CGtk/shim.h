#include <gtk/gtk.h>
#include <gio/gio.h>
#include <glib-unix.h>
#include <cairo.h>

static inline gpointer gtkkit_closure_new(gpointer data, gpointer marshal) {
    GClosure *closure = g_closure_new_simple(sizeof(GClosure), data);
    g_closure_set_marshal(closure, (GClosureMarshal)marshal);
    return closure;
}

static inline gpointer gtkkit_closure_payload(gpointer closure) {
    return ((GClosure *)closure)->data;
}

static inline gulong gtkkit_connect_closure(gpointer instance, const gchar *signal, gpointer closure) {
    gulong id = g_signal_connect_closure((GObject *)instance, signal, (GClosure *)closure, FALSE);
    g_closure_unref((GClosure *)closure);
    return id;
}

static inline void gtkkit_closure_on_finalize(gpointer closure, gpointer data, gpointer notify) {
    g_closure_add_finalize_notifier((GClosure *)closure, data, (GClosureNotify)notify);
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

static inline void gtkkit_return_boolean(gpointer value, gboolean result) {
    g_value_set_boolean((GValue *)value, result);
}

#include <stdint.h>
#include <unistd.h>

extern void _dispatch_main_queue_callback_4CF(void *);

static inline gboolean gtkkit_dispatch_source(gint fd, GIOCondition condition, gpointer data) {
    (void)condition;
    (void)data;
    uint64_t value;
    (void)!read(fd, &value, sizeof value);
    _dispatch_main_queue_callback_4CF(NULL);
    return G_SOURCE_CONTINUE;
}

static inline guint gtkkit_watch_dispatch_fd(gint fd) {
    return g_unix_fd_add(fd, G_IO_IN, gtkkit_dispatch_source, NULL);
}
