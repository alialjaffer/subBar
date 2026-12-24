ARG VERSION=45
FROM fedora:$VERSION
RUN dnf install -y dbus-daemon git gnome-keyring libsecret-devel make pkgconf swift-lang tzdata && dnf clean all
