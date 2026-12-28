#!/usr/bin/env python3
"""Exercise the installed daemon in an isolated container."""
import json
import os
from pathlib import Path
import subprocess
import time
import urllib.error
import urllib.parse
import urllib.request

START_LAT, START_LON = 59.437117, 24.755252
END_LAT, END_LON = 58.36812, 26.74104
MIN_ROUTE_KM, MAX_ROUTE_KM = 100, 300
STARTUP_TIMEOUT, ROUTE_TIMEOUT = 120, 180

logs = Path("/logs")
state = Path("/tmp/valhalla-route-test")
config = state / "config" / "osmscout-server"
config.mkdir(parents=True, exist_ok=True)
(config / "osmscout-server.conf").write_text("""\
[maps]
root=/maps
map_selected=europe/estonia
development_disable_url_update=1
[server-general]
profile=0
logInfo=1
lastRunVersion=4
[valhalla]
use_valhalla=1
[http-listener]
host=127.0.0.1
port=8553
""")
env = dict(os.environ, XDG_CONFIG_HOME=str(state / "config"),
           XDG_CACHE_HOME=str(state / "cache"), HOME=str(state / "home"), LC_ALL="C")
request = {"locations": [
    {"lat": START_LAT, "lon": START_LON},
    {"lat": END_LAT, "lon": END_LON},
], "costing": "auto", "units": "kilometers"}
(logs / "route-request.json").write_text(json.dumps(request, indent=2) + "\n")
try:
    manifest = json.loads(Path("/maps/countries_requested.json").read_text())
    dataset = manifest["europe/estonia"].get("valhalla", {})
    timestamp = Path("/maps/valhalla/tiles/timestamp")
    (logs / "dataset.json").write_text(json.dumps({
        "source": os.environ["MAP_SOURCE"], "manifest": dataset,
        "tiles_timestamp": timestamp.read_text().strip() if timestamp.exists() else None,
        "builder_version": "unknown",
    }, indent=2) + "\n")
except (OSError, ValueError, KeyError) as error:
    print(f"Dataset metadata unavailable: {error}", flush=True)


def fail(message):
    print("FAIL:", message, flush=True)
    raise SystemExit(1)


(logs / "version.txt").write_text(subprocess.check_output(
    ["osmscout-server", "--version-libs"], env=env, text=True))

with (logs / "daemon.log").open("w") as log:
    process = subprocess.Popen(["osmscout-server"], env=env, stdout=log, stderr=subprocess.STDOUT)
    try:
        deadline = time.monotonic() + STARTUP_TIMEOUT
        while time.monotonic() < deadline:
            if process.poll() is not None:
                fail(f"daemon exited ({process.returncode}); see daemon.log")
            text = (logs / "daemon.log").read_text(errors="replace")
            if "Valhalla routing engine started" in text:
                break
            time.sleep(1)
        else:
            fail("Valhalla routing engine startup timed out; see daemon.log")
        print("PASS: Valhalla routing engine started", flush=True)

        url = "http://127.0.0.1:8553/v2/route?" + urllib.parse.urlencode({"json": json.dumps(request)})
        try:
            with urllib.request.urlopen(url, timeout=ROUTE_TIMEOUT) as response:
                body = response.read()
                status = response.status
        except urllib.error.HTTPError as error:
            (logs / "route-response.json").write_bytes(error.read())
            fail(f"route HTTP status {error.code}; see route-response.json")
        except (urllib.error.URLError, TimeoutError) as error:
            fail(f"route HTTP request failed: {error}")
        
        (logs / "route-response.json").write_bytes(body)
        try:
            trip = json.loads(body)["trip"]
            length = trip["summary"]["length"]
            legs = trip["legs"]
            if status != 200 or trip.get("status") != 0 or not legs or not \
                    MIN_ROUTE_KM < length < MAX_ROUTE_KM:
                fail(f"route response is empty or implausible: status={status}, length={length}")
            if not any(leg.get("shape") for leg in legs):
                fail("route has no shape")
        except (ValueError, KeyError, TypeError) as error:
            fail(f"invalid route response: {error}")
        print(f"PASS: Route found: {length} km", flush=True)

    finally:
        process.terminate()
        try:
            process.wait(timeout=10)
        except subprocess.TimeoutExpired:
            process.kill()
            process.wait()
