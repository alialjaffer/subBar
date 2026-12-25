ARG VERSION=noble
FROM swift:$VERSION
RUN apt-get update && apt-get install -y --no-install-recommends \
    dbus gnome-keyring libgtk-4-dev libsecret-1-dev make pkg-config procps python3-dbus python3-gi tzdata xauth xdotool xvfb && rm -rf /var/lib/apt/lists/*
