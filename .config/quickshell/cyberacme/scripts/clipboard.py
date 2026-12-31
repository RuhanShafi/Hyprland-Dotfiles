#!/usr/bin/env python3
"""Clipboard history. Every command prints the whole history as one line of JSON.

clipboard.py RUN PINS KEEP COMMAND [ID] [AS]
  RUN   folder for everything, in memory, so it is gone when you log out
  PINS  folder for what is pinned, on disk
  KEEP  how many unpinned things to keep
Commands: add (used by wl-paste --watch), list, copy ID [AS], pin ID, remove ID, clear, save ID
AS is "image" for the picture itself, which every app takes, or "path" for where a file is.
Anything a password manager marks as private is never read or stored.
"""
import fcntl, hashlib, json, os, re, shlex, shutil, subprocess, sys, time
from urllib.parse import unquote, urlparse

RUN, PINS, KEEP, COMMAND = sys.argv[1], sys.argv[2], int(sys.argv[3]), sys.argv[4]
ID = sys.argv[5] if len(sys.argv) > 5 else ""
AS = sys.argv[6] if len(sys.argv) > 6 else ""
PRIVATE = "x-kde-passwordManagerHint"
IMAGES = {"image/png": "png", "image/jpeg": "jpg", "image/webp": "webp", "image/gif": "gif", "image/bmp": "bmp"}
SHOWN = (".png", ".jpg", ".jpeg", ".webp", ".gif", ".bmp", ".avif", ".heic", ".jxl")
MOST_TEXT, MOST_IMAGE, MOST_ALL = 4 << 20, 32 << 20, 128 << 20


def run(*command, timeout=5):
    try:
        return subprocess.run(command, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, stdin=subprocess.DEVNULL, timeout=timeout).stdout
    except (OSError, subprocess.TimeoutExpired):
        return b""


def read(folder):
    try:
        with open(folder + "/index.json") as file:
            return json.load(file)
    except (OSError, ValueError):
        return {"items": []}


def write(folder, data):
    with open(folder + "/index.new", "w") as file:
        json.dump(data, file)
    os.replace(folder + "/index.new", folder + "/index.json")


def path(item):
    return (PINS if item["pinned"] else RUN) + "/" + item["file"]


def drop(item):
    try:
        os.remove(path(item))
    except OSError:
        pass


def app():
    try:
        return json.loads(run("hyprctl", "activewindow", "-j")).get("class", "")
    except (ValueError, AttributeError):
        return ""


def size(file):
    """Width and height the right way up, or None if it is not a picture."""
    said = run("identify", "-ping", "-format", "%w %h %[orientation]\n", file).decode(errors="replace").split("\n")[0].split()
    if len(said) < 2 or not (said[0].isdigit() and said[1].isdigit()) or "0" in said[:2]:
        return None
    wide, high = int(said[0]), int(said[1])
    return (high, wide) if said[-1] in ("LeftTop", "RightTop", "RightBottom", "LeftBottom") else (wide, high)


def look(item):
    """If only pictures were copied as files, finds them, so that they can be shown."""
    paths = item["text"].split("\n") if item["characters"] <= 4000 else []
    item["pictures"], sizes = [], []
    if not paths or not all(p.lower().endswith(SHOWN) and os.path.isfile(p) for p in paths):
        return
    sizes = [size(p) for p in paths[:4]]
    if all(sizes):
        item["pictures"] = paths[:4]
        item["width"], item["height"] = sizes[0]


def add(items, own):
    """Returns True if what was copied is private."""
    types = run("wl-paste", "--list-types").decode(errors="replace").split("\n")
    if os.environ.get("CLIPBOARD_STATE") == "sensitive" or PRIVATE in types:
        return True
    image = next((t for t in IMAGES if t in types), None)
    text = any(t.startswith("text/plain") or t in ("UTF8_STRING", "STRING", "TEXT") for t in types)
    if image and text and "text/uri-list" not in types:
        # Some apps offer a picture along with its address.
        words = run("wl-paste", "--no-newline", "--type", "text")[:2000].decode(errors="replace").strip()
        text = not re.fullmatch(r"(https?|file)://\S+|/[^\n]+", words)
    if "text/uri-list" in types:
        kind, mime, ending = "files", "text/uri-list", "uris"
    elif text:
        kind, mime, ending = "text", "text", "txt"
    elif image:
        kind, mime, ending = "image", image, IMAGES[image]
    else:
        return False
    data = run("wl-paste", "--no-newline", "--type", mime)
    if not data or len(data) > (MOST_IMAGE if kind == "image" else MOST_TEXT) or (kind != "image" and not data.strip()):
        return False
    name = hashlib.sha256(kind.encode() + data).hexdigest()[:20]
    known = next((i for i in items if i["id"] == own.get(name, name)), None)
    if known:  # copied again, so it is the newest
        known["when"] = int(time.time() * 1000)
        return False
    item = {"id": name, "kind": kind, "type": mime, "file": name + "." + ending, "app": app(), "when": int(time.time() * 1000),
            "bytes": len(data), "width": 0, "height": 0, "text": "", "lines": 0, "characters": 0, "pinned": False}
    with open(RUN + "/" + item["file"], "wb") as file:
        file.write(data)
    if kind == "image":
        shape = size(RUN + "/" + item["file"])
        if not shape:
            drop(item)
            return False
        item["width"], item["height"] = shape
    else:
        words = data.decode(errors="replace").replace("\r\n", "\n")
        if kind == "files":
            words = "\n".join(unquote(urlparse(line).path) or line for line in words.split("\n") if line.strip() and not line.startswith("#"))
        item.update(text=words[:4000], lines=words.rstrip("\n").count("\n") + 1, characters=len(words))
    items.append(item)
    return False


def copy(item, own):
    mime = "text/plain;charset=utf-8" if item["type"] == "text" else item["type"]
    if AS == "path" and item["kind"] == "files":
        kind, mime = "text", "text/plain;charset=utf-8"
        with open(path(item), "rb") as file:
            lines = file.read().decode(errors="replace").splitlines()
        data = " ".join(shlex.quote(unquote(urlparse(line).path)) for line in lines if line.strip() and not line.startswith("#")).encode()
    elif AS == "image" and (item.get("pictures") or item["type"] not in ("image/png", "text", "text/uri-list")):
        # Browsers only take PNG.
        kind, mime, source = "image", "image/png", item["pictures"][0] if item.get("pictures") else path(item)
        if source.lower().endswith(".png"):
            with open(source, "rb") as file:
                data = file.read()
        else:
            data = run("magick", source + "[0]", "-auto-orient", "png:-", timeout=15)
        if not data:
            raise OSError(0, "That picture could not be opened")
    else:
        with open(path(item), "rb") as file:
            kind, data = item["kind"], file.read()
    # So that this is known as the same thing when it comes back.
    own[hashlib.sha256(kind.encode() + data).hexdigest()[:20]] = item["id"]
    subprocess.run(["wl-copy", "--type", mime], input=data, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=5, check=True)


def save(item):
    folder = os.environ.get("CYBERACME_STATE") or run("xdg-user-dir", "PICTURES").decode().strip() or os.path.expanduser("~")
    name = folder + "/Copied " + time.strftime("%Y-%m-%d %H.%M.%S", time.localtime(item["when"] / 1000))
    out, n = name + "." + item["file"].split(".")[-1], 1
    while os.path.exists(out):
        n += 1
        out = f"{name} ({n})." + item["file"].split(".")[-1]
    shutil.copyfile(path(item), out)


def trim(items):
    """The newest KEEP, and no more than MOST_ALL of memory."""
    kept, total = 0, 0
    for item in sorted((i for i in items if not i["pinned"]), key=lambda i: -i["when"]):
        kept, total = kept + 1, total + item["bytes"]
        if kept > KEEP or (total > MOST_ALL and kept > 1):
            drop(item)
            items.remove(item)


os.umask(0o077)
for place in (RUN, PINS):
    os.makedirs(place, mode=0o700, exist_ok=True)
problem = ""
with open(RUN + "/lock", "w") as lock:
    fcntl.flock(lock, fcntl.LOCK_EX)
    kept = read(RUN)
    turn = kept.get("turn", 0)  # counts changes, so that a late answer is never taken for the newest
    items, private = kept["items"] + read(PINS)["items"], kept.get("private", False)
    own = dict(list(kept.get("own", {}).items())[-20:])
    item = next((i for i in items if i["id"] == ID), None)
    try:
        if COMMAND == "add":
            private = add(items, own)
            trim(items)
        elif COMMAND == "clear":
            for old in [i for i in items if not i["pinned"]]:
                drop(old)
                items.remove(old)
        elif COMMAND == "copy" and item:
            copy(item, own)
        elif COMMAND == "save" and item:
            save(item)
        elif COMMAND == "remove" and item:
            drop(item)
            items.remove(item)
        elif COMMAND == "pin" and item:
            old = path(item)
            item["pinned"] = not item["pinned"]
            shutil.copyfile(old, path(item))
            os.remove(old)
        elif COMMAND != "list":
            problem = "That is no longer in the history"
    except (OSError, subprocess.SubprocessError) as error:
        problem = getattr(error, "strerror", None) or "That did not work"
    unseen = [i for i in items if i["kind"] == "files" and "pictures" not in i]
    for one in unseen:
        look(one)
    if COMMAND not in ("list", "save") or unseen:
        turn += 1
        write(PINS, {"items": [i for i in items if i["pinned"]]})
        write(RUN, {"items": [i for i in items if not i["pinned"]], "private": private, "turn": turn, "own": own})
for one in items:  # a file may have gone since
    if not all(os.path.isfile(p) for p in one.get("pictures", [])):
        one["pictures"] = []
print(json.dumps({"items": sorted(items, key=lambda i: -i["when"]), "private": private, "problem": problem, "turn": turn}), flush=True)
sys.exit(1 if problem else 0)
