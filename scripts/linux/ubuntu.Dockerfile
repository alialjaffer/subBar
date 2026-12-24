ARG VERSION=noble
FROM swift:$VERSION
RUN apt-get update && apt-get install -y --no-install-recommends \
    dbus gnome-keyring libgtk-4-dev libsecret-1-dev make pkg-config tzdata && rm -rf /var/lib/apt/lists/*
