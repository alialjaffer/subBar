ARG VERSION=noble
FROM swift:$VERSION
RUN apt-get update && apt-get install -y --no-install-recommends \
    dbus gnome-keyring libsecret-1-dev make pkg-config tzdata && rm -rf /var/lib/apt/lists/*
