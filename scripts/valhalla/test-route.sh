#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd "$(dirname "$0")/../.." && pwd)
MAPS=$(realpath "${1:-$ROOT/tmp}")
IMAGE=localhost/osmscout-valhalla-test:local
ENGINE=${CONTAINER_ENGINE:-podman}
VERSION=$("$ENGINE" run --rm --entrypoint pkg-config "$IMAGE" --modversion libvalhalla)
LOG_DIR="$ROOT/scripts/valhalla/logs/$VERSION/run-test"

rm -rf "$LOG_DIR"
mkdir -p "$LOG_DIR"
echo "Map storage (read-write): $MAPS"
echo "Logs: $LOG_DIR"
"$ENGINE" run --rm --userns=keep-id --user "$(id -u):$(id -g)" --network=none \
  -v "$MAPS:/maps:rw" -v "$LOG_DIR:/logs:rw" \
  -v "$ROOT/scripts/valhalla/route-test.py:/route-test.py:ro" \
  -e "MAP_SOURCE=$MAPS" \
  --entrypoint python3 "$IMAGE" /route-test.py | tee "$LOG_DIR/stdout.log"
