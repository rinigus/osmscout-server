#!/usr/bin/env python3
"""Compare tagged upstream generators and selected project templates read-only."""
import hashlib
import json
import re
import subprocess
import sys
import tempfile
from pathlib import Path

root = Path(__file__).resolve().parents[2]
repo = Path(sys.argv[1]).resolve() if len(sys.argv) > 1 else root / "valhalla"


def git(*args):
    return subprocess.check_output(["git", "-C", str(repo), *args])


def leaves(obj, prefix=""):
    if isinstance(obj, dict):
        result = {}
        for key, value in obj.items():
            result.update(leaves(value, prefix + "." + key if prefix else key))
        return result
    return {prefix: obj}


def changes(old, new):
    a, b = leaves(old), leaves(new)
    return [f"{key}: {json.dumps(a.get(key, '<absent>'), sort_keys=True)} -> "
            f"{json.dumps(b.get(key, '<absent>'), sort_keys=True)}"
            for key in sorted(a.keys() | b.keys()) if key not in a or key not in b or a[key] != b[key]]


tags = git("tag", "-l").decode().splitlines()
tags = sorted((t for t in tags if re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+", t)
               and tuple(map(int, t.split("."))) >= (3, 0, 0)),
              key=lambda t: tuple(map(int, t.split("."))))
templates = sorted((tuple(map(int, p.name.rsplit("-", 1)[1].split("."))), p)
                   for p in (root / "data").glob("valhalla.json-*")
                   if re.fullmatch(r"valhalla\.json-\d+\.\d+\.\d+", p.name))
previous = None
with tempfile.TemporaryDirectory(prefix="valhalla-config-") as tmp:
    for tag in tags:
        commit = git("rev-parse", tag + "^{commit}").decode().strip()
        print(f"\n## {tag} — {commit}")
        try:
            script = git("show", f"{tag}:scripts/valhalla_build_config")
            path = Path(tmp) / "valhalla_build_config"
            path.write_bytes(script)
            run = subprocess.run([sys.executable, str(path)], cwd=tmp, capture_output=True, text=True)
            if run.returncode:
                raise RuntimeError(f"exit {run.returncode}: {run.stderr.strip()}")
            generated = json.loads(run.stdout)
            print("Generator SHA-256:", hashlib.sha256(script).hexdigest())
            print("Changes since previous release:")
            print("\n".join("- " + s for s in changes(previous, generated)) if previous is not None else "- baseline")
            previous = generated
            eligible = [p for v, p in templates if v <= tuple(map(int, tag.split(".")))]
            if eligible:
                template = eligible[-1]
                text = re.sub(r'\b(MAXIMAL_CACHE_SIZE|LIMIT_MAX_DISTANCE_AUTO|LIMIT_MAX_DISTANCE_BICYCLE|LIMIT_MAX_DISTANCE_PEDESTRIAN)\b', r'"\1"', template.read_text())
                print("Selected template:", template.name)
                print("Template differences from upstream:")
                print("\n".join("- " + s for s in changes(generated, json.loads(text))) or "- none")
        except (subprocess.CalledProcessError, ValueError, RuntimeError) as error:
            print("UNRESOLVED:", error)
            previous = None
