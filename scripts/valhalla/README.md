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
