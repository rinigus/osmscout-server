# Valhalla maintenance for agents

This directory supports periodic checks of requested stable Valhalla releases.
Keep three results distinct:

1. **Configuration review:** compare upstream defaults and runtime reads with
   the configuration used by earlier supported releases. Identify critical
   changes and apply needed `data/valhalla.json-*` changes using the rules
   below.
2. **Build compatibility:** determine whether current OSM Scout Server source
   compiles and links against each release, independent of config and map
   data. Record this result even if the configuration or routing fails.
3. **Map-data compatibility:** after configuration changes, start the server
   and run the route test for each build-compatible release against the same
   current map dataset. Record build success even if routing fails.

Do not silently fix server source incompatibilities: record them in a temporary
report for later review or a user-created issue. Distinguish upstream
build/toolchain errors, test-environment blockers, config failures, and tile
format/routing failures. A compile failure is not automatically a source
incompatibility. Do not infer a tile-format break from a failed route. Ask
before changing source code to fix an incompatibility.

## Select releases and preserve evidence

Ask for the requested version range if it is not given. Enumerate all stable
three-component tags in that range and record peeled tag commits. Check remote
tags with `git ls-remote --tags https://github.com/valhalla/valhalla.git`.
Create a separate temporary Valhalla clone with tags and history for
inspection. Exclude prereleases.

Use the scripts one release at a time; the test image and container are
replaced each run. Logs are stored by release under
`scripts/valhalla/logs/VERSION/` and overwritten when the same release is
tested again. Do not run builds or tests concurrently.
Do not set `BUILD_JOBS` for release builds; let the script use all available
CPUs by default.

The test image removes Valhalla-named files from `/usr/local` of the published
Qt 5 devcontainer before installing the requested release. It uses build-only
standard-header workarounds for older upstream code.

```sh
bash scripts/valhalla/build-release.sh 3.4.0
bash scripts/valhalla/test-route.sh /absolute/path/to/Maps
```

The build produces `scripts/valhalla/logs/VERSION/{image,server,commit}.log`;
inspect failures and check the requested header/pkg-config versions and
`ldd` result. The route test clears `scripts/valhalla/logs/VERSION/run-test`
and mounts the complete supplied map root read-write.
Ask the user for the map root and permission before using their data.

Settings are stored in the container's temporary directory, networking is
disabled, and no D-Bus session is used. The test checks that the server's
embedded Valhalla routing engine starts, then requests a route.

D-Bus registration warnings are expected without a bus; investigate other
warnings.

## Review and create configuration templates

Before building the release range, generate upstream defaults and compare
them with the template used by an earlier supported release, if any. Examine
new or changed settings and their runtime reads. Existing templates can
contain missed upstream changes; do not assume they are complete.

A change is **critical** if the server's Valhalla routing engine cannot start
without it, or if it adds important functionality controlled by OSM Scout
Server settings. Inspect the release's source and server settings to decide;
an upstream default change alone is not evidence that a new template is
needed. Treat uncertain cases as unresolved and investigate with tests.
Keep the number of templates as small as the evidence permits, while
preserving all required server-controlled settings.

Choose a suitable temporary directory for the current environment. For
example, use `mktemp` and keep `TMP` for the following commands:

```sh
TMP=$(mktemp -d)
git clone https://github.com/valhalla/valhalla.git "$TMP/upstream"
python3 scripts/valhalla/config-history.py "$TMP/upstream" > "$TMP/comparison.md"
```

Generate a specific release's upstream defaults without changing its checkout:

```sh
git -C "$TMP/upstream" show TAG:scripts/valhalla_build_config \
  > "$TMP/valhalla_build_config"
python3 "$TMP/valhalla_build_config" > "$TMP/upstream-TAG.json"
```

Replace `TAG` with the exact release, run only trusted upstream scripts, and
record generator failures or version-specific dependencies. Check for an
upstream rename if the path does not exist.

When a critical change requires a new or revised template, start from that
release's generated defaults and apply the rules below. The server embeds
Valhalla's routing engine in its own process. It reads a template as text,
replaces the placeholders below in `server/src/valhallamaster.cpp`, parses the
resulting JSON, and constructs the engine. Apply these project settings to
upstream defaults:

- Name it `data/valhalla.json-MAJOR.MINOR.PATCH`, using the **earliest
  release needing it**. Selection uses the greatest numeric lower bound not
  exceeding the target `libvalhalla` pkg-config version. CMake selects the
  template at configure time and installs it as `data/valhalla.json`;
  `build-release.sh` checks the installed file. Do not add a file merely
  because upstream defaults changed; don't merge/remove files without testing
  the entire affected range.
- Replace `mjolnir.max_cache_size` with the unquoted numeric placeholder
  `MAXIMAL_CACHE_SIZE` and `mjolnir.tile_dir` with the quoted string
  `"VALHALLA_TILE_DIRECTORY"`. `generateConfig()` substitutes cache MiB
  converted to bytes and the map manager's tile directory.
- Set `service_limits` `max_distance` to unquoted
  `LIMIT_MAX_DISTANCE_AUTO` for auto, bus, motorcycle, taxi, transit and
  truck; `LIMIT_MAX_DISTANCE_BICYCLE` for bicycle, bikeshare and
  motor_scooter; and `LIMIT_MAX_DISTANCE_PEDESTRIAN` for pedestrian, when
  those keys exist. Also use the auto placeholder for
  `service_limits.max_timedep_distance` when present. These substitutions
  apply the user's configured route-distance limits, converting km to meters.
  Leave unrelated limits at upstream defaults unless explicitly specified.
- Set `max_matrix_location_pairs` to 50 for those costing types where that
  key exists, limiting matrix requests. Keep upstream defaults for other
  matrix and multimodal limits. Check release-specific semantics.
- Set each applicable logging `type` to `osmscout`, disable color, and set
  `long_request` to 3000 wherever present. In older Valhalla releases this was
  a threshold in milliseconds per work unit, not seconds; check whether the
  target release still reads it (3.4.0 does not).
  Logging moved between per-module and top-level in upstream history; inspect
  the target release. Keep upstream service endpoints syntactically valid;
  don't add custom IPC paths or the unused `TCPIP_ROUTE_PORT` placeholder.
- Keep upstream path defaults except `tile_dir` unless an enabled feature
  requires otherwise. Check `tile_extract` and traffic extract precedence:
  an existing extract can override the intended tiles. Record problems rather
  than assuming warnings or defaults are harmless.
- Numeric placeholders are intentionally unquoted, so templates are not JSON
  until substituted.

## Report

Keep a temporary per-release matrix with build, engine-startup and route
outcomes, date, dataset and logs, and a separate temporary report of concrete
failures and blockers. Present them to the user for review or issue creation;
do not add these reports to the repository.

Update the root `README.md` backend section with separate build-compatible
and current-data-route-tested release sets or contiguous spans. The user will
specify whether to extend the current list or replace it.
