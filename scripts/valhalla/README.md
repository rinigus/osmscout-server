# Valhalla maintenance

This directory contains tools for checking Valhalla releases, reviewing
configuration changes, and testing routes with existing map data.

- [`AGENTS.md`](AGENTS.md): maintenance instructions for AI agents.
- `config-history.py`: compare upstream generated configurations and
  project templates.
- `build-release.sh`: build one release and install the server in a test image.
- `test-route.sh` and `route-test.py`: start that server and test a route.

The test image is reused, and logs are stored by release under `logs/`.
See `AGENTS.md` before running the tools.

When Valhalla support is enabled, CMake uses the target `libvalhalla`
pkg-config version to select the newest source template whose version does not
exceed it. It installs that template as `data/valhalla.json`; the server fills
in runtime settings when it reads the file. `build-release.sh` verifies the
installed template against the requested release.
