# Dev Containers

The development environments are intended for Podman or Docker and VS Code Dev
Containers.

Open this repository in VS Code and select **Dev Containers: Reopen in
Container**, then choose the Debian Qt 5 or Fedora Qt 6 configuration.
Containers are pulled from Github.

Cleanly reconfigure when switching Qt versions; the install directory can
also retain files from an earlier install.

## Local images

To build local container images, you can use the files in `.devcontainer`.
From the repository root, build the Debian image locally with:

```sh
set -a
. .devcontainer/versions.env
set +a
podman build --target devcontainer \
  --build-arg LIBPOSTAL_VERSION \
  --build-arg VALHALLA_VERSION \
  -f .devcontainer/debian-qt5/Containerfile \
  -t localhost/osmscout-server-qt5:local .
```

Build the Fedora image with:

```sh
set -a
. .devcontainer/versions.env
set +a
podman build --target devcontainer \
  --build-arg LIBPOSTAL_VERSION \
  --build-arg VALHALLA_VERSION \
  -f .devcontainer/fedora-qt6/Containerfile \
  -t localhost/osmscout-server-qt6:local .
```

To use a local image, temporarily change the corresponding devcontainer
configuration's `image` to the local tag, then reopen the container. Restore
the published image reference when finished.

## Mounts and persistent state

The Dev Containers setup uses `--userns=keep-id`, `remoteUser`, and
`updateRemoteUserUID`; it does not require changing host ownership. The source
checkout is mounted as `/workspace`. Persistent container state is under
`.devcontainer/state/` and is ignored by Git:

* `state/config` is shared and mounted as `/home/dev/.config`.
* `state/<container>/local` is mounted as `/home/dev/.local`.
* `state/<container>/cache` is mounted as `/home/dev/.cache`.

The desktop mounts are intended for Linux hosts and provide X11, Wayland,
session and system D-Bus sockets, PulseAudio, and GPU devices. They depend on
the corresponding host paths and services being available. The configurations
default `QT_QPA_PLATFORM` to `wayland`; use `QT_QPA_PLATFORM=xcb` to force
X11/Xwayland when needed.

## Editor configuration

The VS Code configuration installs Qt, CMake, and C++ extensions and enables
CMake presets. Both environments configure the pinned `clang-format` and the
repository's `.clang-format`; Fedora also configures the Qt QML extension to
use its installed `qmlls`. Closing the editor stops the container but keeps
the image and persistent state.

## Runtime notes

The devcontainer publishes host `127.0.0.1:8553` to the daemon's port 8553.
Set `http-listener/host=0.0.0.0` in the daemon's settings file under
`.devcontainer/state/config/osmscout-server/` and reopen the container before
starting the daemon.

When switching between Qt flavors, stale QML disk cache entries can refer to
the other flavor's components. If this happens, close the GUI and clear
`.devcontainer/state/*/cache/osmscout-server/osmscout-server/qmlcache/`.
