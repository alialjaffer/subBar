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

extern char _dispatch_main_q[];
static inline unsigned long long gtkkit_debug_main_handle_field(void) {
    unsigned long long value = 0;
    __builtin_memcpy(&value, _dispatch_main_q + 0x20, sizeof value);
    return value;
}
static inline int gtkkit_getpid(void) { return (int)getpid(); }
