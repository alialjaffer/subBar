ARG VERSION=45
FROM fedora:$VERSION
RUN dnf install -y dbus-daemon git gnome-keyring gtk4-devel libsecret-devel make pkgconf procps-ng python3-dbus python3-gobject swift-lang tzdata xdotool xorg-x11-server-Xvfb && dnf clean all
