#!/usr/bin/env python3
"""Colours from matugen, in every style it has. Prints JSON, and writes nothing anywhere else.
palette.py image PATH INDEX CONTRAST | palette.py colour HEX CONTRAST
INDEX is which of the colours found in the picture to use, CONTRAST is from -1 to 1."""
import json, os, re, subprocess, sys
from concurrent.futures import ThreadPoolExecutor

STYLES = ["tonal-spot", "content", "expressive", "fidelity", "fruit-salad", "monochrome", "neutral", "rainbow", "vibrant", "smart"]
KEYS = {"primary": "primary", "tertiary": "tertiary", "surface": "surface", "surfaceContainer": "surface_container", "outline": "outline"}

def run(*args):
    done = subprocess.run(["matugen", *args, "--dry-run"], capture_output=True, text=True, timeout=20, stdin=subprocess.DEVNULL)
    if done.returncode != 0: raise RuntimeError((done.stderr or done.stdout).strip().split("\n")[0][:120] or "matugen failed")
    return done.stdout

def sources(path):
    # Reading a big picture takes a second, so what was found last time is kept.
    folder = os.path.join(os.environ.get("CYBERACME_STATE") or os.path.expanduser("~/.local/state/cyberacme"))
    store, stamp = os.path.join(folder, "palette-sources.json"), f"{path}:{os.stat(path).st_mtime_ns}"
    try: known = json.load(open(store))
    except (OSError, ValueError): known = {}
    if stamp not in known:
        found = re.findall(r"#[0-9a-fA-F]{6}", run("image", path, "--show-source-colors"))
        if not found: raise RuntimeError("matugen found no colour in this picture")
        known = dict(list(known.items())[-199:]); known[stamp] = list(dict.fromkeys(found))
        os.makedirs(folder, exist_ok=True)
        with open(store + ".new", "w") as out: json.dump(known, out)
        os.replace(store + ".new", store)
    return known[stamp]

def style(name, colour, contrast):
    c = json.loads(run("color", "hex", colour, "-q", "-j", "hex", "-t", "scheme-" + name, "--contrast", contrast))["colors"]
    return {k: c[v]["dark"]["color"] for k, v in KEYS.items()}

def main():
    kind, what = sys.argv[1:3]
    if kind == "image":
        found = sources(what); colour = found[min(int(sys.argv[3]), len(found) - 1)]
    else: found, colour = [], what
    contrast = str(float(sys.argv[-1]))
    with ThreadPoolExecutor(5) as pool: made = list(pool.map(lambda s: style(s, colour, contrast), STYLES))
    print(json.dumps({"from": kind, "what": what, "sources": found, "source": colour, "styles": dict(zip(STYLES, made))}))

try: main()
except FileNotFoundError as e: sys.exit("matugen is not installed" if e.filename == "matugen" else "the picture is gone")
except Exception as e: sys.exit(str(e))
