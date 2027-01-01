#!/usr/bin/env python3
"""What the lock screen cannot work out itself. Prints JSON.

picture FOLDER MAX_MB SAVE [NOT_THIS]  a random picture, its colours, and how the time stands out on it.
                                       Also written to SAVE, so that the next lock starts with it at once.
git                                    contributions a day over the past year, once from gitfetch's
                                       saved data and again after asking for news.
"""
import json, os, random, sqlite3, subprocess, sys, tempfile
from contextlib import closing
from pathlib import Path

KINDS = {".png", ".jpg", ".jpeg", ".webp"}
SCREEN = (480, 270)  # small is plenty for judging colours
HOUR, MINUTE = (25, 14, 140, 84), (353, 171, 468, 241)  # where the digits are on it


def look(path):
    from PIL import Image, ImageOps, ImageStat

    Image.MAX_IMAGE_PIXELS = None  # some wallpapers are huge, and they are your own files
    with Image.open(path) as image:
        image.draft("RGB", (SCREEN[0] * 2, SCREEN[1] * 2))
        small = ImageOps.fit(image.convert("RGB"), SCREEN, Image.BILINEAR)
    grey = small.convert("L").point([int(i * 0.8) for i in range(256)])  # it is shown a little darker

    def digits(box):
        part = grey.crop(box)
        # How far each kind of digit is from a contrast of 4 to 1: 112 is the lightest grey light ones stand out on.
        light = ImageStat.Stat(part.point([0 if i <= 112 else int(255 * (1 - 112 / i)) for i in range(256)])).mean[0]
        dark = ImageStat.Stat(part.point([0 if i >= 114 else int(255 * (114 - i) / (230 - i)) for i in range(256)])).mean[0]
        return {"dark": light > dark + 12, "shade": round(min(1, 0.55 + min(light, dark) / 110), 2)}

    # The same for every part of the picture, since things can be moved.
    parts = (32, 18)
    light = grey.point([0 if i <= 112 else int(255 * (1 - 112 / i)) for i in range(256)]).resize(parts, Image.BOX)
    dark = grey.point([0 if i >= 114 else int(255 * (114 - i) / (230 - i)) for i in range(256)]).resize(parts, Image.BOX)
    grid = {"wide": parts[0], "light": list(light.tobytes()), "dark": list(dark.tobytes())}

    found = {"path": str(path), "hour": digits(HOUR), "minute": digits(MINUTE), "grid": grid}
    with tempfile.NamedTemporaryFile(suffix=".png") as copy:
        small.save(copy.name)
        try:
            done = subprocess.run(["matugen", "image", copy.name, "--json", "hex", "--dry-run", "--prefer", "saturation"],
                                  capture_output=True, text=True, timeout=15)
            colours = json.loads(done.stdout)["colors"]
            found |= {"accent": colours["primary"]["dark"]["color"], "music": colours["tertiary"]["dark"]["color"]}
        except (OSError, ValueError, KeyError, subprocess.TimeoutExpired):
            pass  # the shell's own colours do
    return found


def picture(folder, limit, save, last=""):
    files = [f for f in Path(folder).expanduser().rglob("*") if f.suffix.lower() in KINDS and f.is_file()
             and f.stat().st_size <= float(limit) * 1e6]
    random.shuffle(files)
    for file in files[:12]:
        if str(file) == last and len(files) > 1:
            continue
        try:
            found = json.dumps(look(file))
        except Exception:  # not really a picture
            continue
        new = Path(save).with_suffix(".new")
        new.parent.mkdir(parents=True, exist_ok=True)
        new.write_text(found)
        os.replace(new, save)
        print(found)
        return
    sys.exit(1)


def git():
    def saved():
        store = Path.home() / ".local/share/gitfetch/cache.db"
        try:
            with closing(sqlite3.connect(f"file:{store}?mode=ro", uri=True)) as db:
                stats = json.loads(db.execute("select stats_data from users order by cached_at desc").fetchone()[0])
            days = [day["contributionCount"] for week in stats["contribution_graph"] for day in week["contributionDays"]]
            print(json.dumps(days), flush=True)
        except (sqlite3.Error, TypeError, ValueError, KeyError):
            pass

    saved()
    try:
        subprocess.run(["gitfetch", "--graph-only"], stdin=subprocess.DEVNULL, capture_output=True, timeout=30)
    except (OSError, subprocess.TimeoutExpired):
        return
    saved()


if __name__ == "__main__":
    {"picture": picture, "git": git}[sys.argv[1]](*sys.argv[2:])
