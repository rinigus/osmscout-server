#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd "$(dirname "$0")/../.." && pwd)
VERSION=${1:?Usage: bash scripts/valhalla/build-release.sh VERSION}
ENGINE=${CONTAINER_ENGINE:-podman}
BASE_IMAGE=ghcr.io/rinigus/osmscout-server-devcontainer-qt5:latest
IMAGE=localhost/osmscout-valhalla-test:local
CONTAINER=osmscout-valhalla-test-build
JOBS=${BUILD_JOBS:-$(nproc)}
LOG_DIR="$ROOT/scripts/valhalla/logs/$VERSION"

mkdir -p "$LOG_DIR"
: >"$LOG_DIR/image.log"
: >"$LOG_DIR/server.log"
: >"$LOG_DIR/commit.log"
echo "Logs: $LOG_DIR"
"$ENGINE" rm -f "$CONTAINER" >/dev/null 2>&1 || true
if "$ENGINE" image exists "$IMAGE"; then
  "$ENGINE" rmi "$IMAGE"
fi
if ! "$ENGINE" build --build-arg "BASE_IMAGE=$BASE_IMAGE" \
    --build-arg "VALHALLA_VERSION=$VERSION" \
    -f "$ROOT/scripts/valhalla/Containerfile" -t "$IMAGE" "$ROOT" \
    >"$LOG_DIR/image.log" 2>&1; then
  echo "FAIL Valhalla image build; see $LOG_DIR/image.log" >&2
  exit 1
fi
if ! "$ENGINE" run --name "$CONTAINER" --userns=keep-id \
    -v "$ROOT:/source:ro" -e "REQUESTED_VERSION=$VERSION" -e "BUILD_JOBS=$JOBS" \
    "$IMAGE" bash -c '
      set -eu
      test "$(pkg-config --modversion libvalhalla)" = "$REQUESTED_VERSION"
      test "$(pkg-config --variable=prefix libvalhalla)" = /usr/local
      header_version=$(awk "/^#define VALHALLA_VERSION_(MAJOR|MINOR|PATCH) / {print \$3}" /usr/local/include/valhalla/valhalla.h | paste -sd.)
      echo "Valhalla header version: $header_version"
      test "$header_version" = "$REQUESTED_VERSION"
      pkg-config --cflags --libs libvalhalla
      cmake -S /source -B /tmp/osmscout-build -G Ninja -DFLAVOR=kirigami \
        -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr/local \
        -DWITH_MAPNIK=OFF -DWITH_VALHALLA=ON -DWITH_SYSTEMD=OFF \
        -DCMAKE_EXPORT_COMPILE_COMMANDS=ON
      cmake --build /tmp/osmscout-build --parallel "$BUILD_JOBS"
      cmake --install /tmp/osmscout-build
      expected_template=$(python3 -c "
import pathlib, re, sys
version = tuple(map(int, sys.argv[1].split(\".\")))
templates = []
for path in pathlib.Path(\"/source/data\").glob(\"valhalla.json-*\"):
    match = re.fullmatch(r\"valhalla[.]json-(0|[1-9][0-9]*)[.](0|[1-9][0-9]*)[.](0|[1-9][0-9]*)\", path.name)
    if match:
        candidate = tuple(map(int, match.groups()))
        if candidate <= version:
            templates.append((candidate, path))
if not templates:
    sys.exit(\"No template for \" + sys.argv[1])
print(max(templates)[1])
" "$REQUESTED_VERSION")
      echo "Expected Valhalla template: $expected_template"
      cmp "$expected_template" /usr/local/share/osmscout-server/data/valhalla.json
      ldd /usr/local/bin/osmscout-server | tee /tmp/osmscout-ldd
      grep -E "libvalhalla\\.so.*=> /usr/local/" /tmp/osmscout-ldd
      rm -rf /tmp/osmscout-build
    ' >"$LOG_DIR/server.log" 2>&1; then
  echo "FAIL server build or identification; see $LOG_DIR/server.log" >&2
  "$ENGINE" rm "$CONTAINER" >/dev/null
  exit 1
fi
"$ENGINE" commit "$CONTAINER" "$IMAGE" >"$LOG_DIR/commit.log"
"$ENGINE" rm "$CONTAINER" >/dev/null
echo "PASS build only: $IMAGE; logs $LOG_DIR"
