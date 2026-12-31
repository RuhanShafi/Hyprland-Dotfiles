#!/usr/bin/env python3
"""Live parts of the lock screen.

lock.sh runs this while the screen is locked. It draws PNGs in ~/.cache/hyprlock-cyberacme,
and hyprlock reloads the ones that change. Nothing is written when nothing changed: every
reload, and every hyprlock label that runs a command, makes it redraw the whole screen.
Try it without locking: render.py --once
"""
import contextlib
import fcntl
import functools
import hashlib
import html
import io
import json
import os
import pty
import re
import sqlite3
import struct
import subprocess
import sys
import termios
import threading
import time
import unicodedata
from datetime import datetime
from pathlib import Path
from urllib.parse import unquote, urlsplit

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont, ImageOps, ImageStat

# ---------------------------------------------------------------- settings
CITY = "Canberra"
INK, BONE, STEEL, LINE, ACID = "#0B0C0E", "#E6E8E3", "#8B959A", "#2A2E32", "#C8FF00"
LOW = "#FF4B1F"  # battery under 15%
SCREEN = (1920, 1080)
KEEP_WALLPAPERS = 40  # how many prepared wallpapers to keep in the cache
FALLBACK_ACCENT = {"primary": "#FFB2BE", "tertiary": "#FFB595"}
# The licences do not allow sharing the first two, so they live outside this repo. When a file
# is missing, the bundled font after it is used.
MY_FONTS = Path.home() / ".local/share/fonts/cyberacme"
FONTS = {
    "clock": ("KHInterferenceTRIAL-Bold.otf", "AdwaitaSans-BlackDigits.ttf"),
    "text": ("PPFraktionMono-Regular.otf", "SpaceMono-Regular.ttf"),
    "text bold": ("PPFraktionMono-Bold.otf", "SpaceMono-Bold.ttf"),
}
TEXT_FAMILY = "PP Fraktion Mono"
CLOCK_SIZE = 400
CLOCK_DEPTH = 0.55  # strength of the shadow behind the time, 0 to 1
CLOCK_TRACKING = -8  # space between the two digits, in px
# Where hour.png and minute.png sit on the screen. Keep in step with hyprlock.conf.
HOUR_BOX, MINUTE_BOX = (48, 24, 1008, 424), (1000, 600, 1896, 1024)
# gitfetch's contribution colours, none to most (see [COLORS] 0-4 in gitfetch.conf)
GIT_LEVELS = ["#ebedf0", "#9be9a8", "#40c463", "#30a14e", "#216e39"]
GIT_SHADES = ["#23272B", "#6B7378", "#9CA3A4", "#C6CAC7", "#E6E8E3"]
# -------------------------------------------------------------------------

HERE = Path(__file__).resolve().parent
RUN = Path.home() / ".cache/hyprlock-cyberacme"
WALLS = RUN / "wallpapers"
LEDS = Path("/sys/class/leds")
BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]
CLEAR = (0, 0, 0, 0)

Image.MAX_IMAGE_PIXELS = None  # some wallpapers are huge, and they are your own files
accent = dict(FALLBACK_ACCENT)


def rgb(colour):
    return tuple(int(colour[i : i + 2], 16) for i in (1, 3, 5))


def threshold(x, y):
    return (BAYER[y % 4][x % 4] + 0.5) / 16


def replace(path, write):
    """Write through a temporary file so hyprlock never reads half a file."""
    tmp = path.with_name(f".{threading.get_ident()}-{path.name}")
    write(tmp)
    os.replace(tmp, path)


saved = {}


def save(image, name):
    data = io.BytesIO()
    image.save(data, "PNG", compress_level=1)
    data, path = data.getvalue(), RUN / name
    if name not in saved and path.exists():
        saved[name] = path.read_bytes()
    if saved.get(name) != data:
        replace(path, lambda p: p.write_bytes(data))
        saved[name] = data


@functools.cache
def font_for(role, size):
    mine, bundled = FONTS[role]
    try:
        return ImageFont.truetype(str(MY_FONTS / mine), size)
    except OSError:
        return ImageFont.truetype(str(HERE / "fonts" / bundled), size)


def write(image, xy, value, size, colour=BONE, bold=False, anchor="ls"):
    """Text on an image. xy is the baseline; anchor is ls (left), ms (middle) or rs (right)."""
    value = str(value)
    if all(ord(char) < 256 or char in "\u2013\u2014\u2018\u2019\u201c\u201d\u2026" for char in value):
        ImageDraw.Draw(image).text(xy, value, colour, font_for("text bold" if bold else "text", size), anchor=anchor)
        return
    # The text font has no Japanese, Cyrillic and so on: let Pango find a font that does.
    svg = (f'<svg xmlns="http://www.w3.org/2000/svg" width="{image.width}" height="{image.height}">'
           f'<text x="{xy[0]}" y="{xy[1]}" fill="{colour}" font-family="{TEXT_FAMILY}" font-size="{size}" '
           f'font-weight="{700 if bold else 400}">{html.escape(value)}</text></svg>')
    env = {**os.environ, "FONTCONFIG_FILE": str(HERE / "fonts/fonts.conf")}
    done = subprocess.run(["rsvg-convert"], input=svg.encode(), capture_output=True, env=env, timeout=5)
    if done.returncode == 0:
        image.alpha_composite(Image.open(io.BytesIO(done.stdout)).convert("RGBA"))


def shorten(value, limit):
    """Cut to a width in columns, counting wide characters (Japanese etc.) as two."""
    value, width = " ".join(value.split()), 0
    for i, char in enumerate(value):
        width += 2 if unicodedata.east_asian_width(char) in "WF" else 1
        if width > limit:
            return value[: max(1, i - 3)].rstrip() + "..."
    return value


def sh(*command, timeout=5):
    try:
        done = subprocess.run(command, capture_output=True, text=True, timeout=timeout)
        return done.stdout.strip() if done.returncode == 0 else ""
    except (OSError, subprocess.TimeoutExpired):
        return ""


# ------------------------------------------------------------------- clock
@functools.cache
def frame_window():
    """White where the wallpaper shows through the frame, so shading stays off the frame."""
    with Image.open(HERE / "micro/frame.png") as frame:
        return ImageOps.invert(frame.convert("RGBA").getchannel("A").resize(SCREEN))


def grey_quarter(path):
    """The scaled wallpaper in grey at a quarter of the size. JPEG decodes that very fast."""
    with Image.open(path) as image:
        image.draft("L", (SCREEN[0] // 4, SCREEN[1] // 4))
        return image.convert("L").resize((SCREEN[0] // 4, SCREEN[1] // 4), Image.BOX)


def number(value, box, x, baseline, wall):
    """Two digits on a transparent image that covers `box` of the screen.

    They are light or dark, whichever suits the wallpaper behind them. A soft shadow always
    lifts them off it, and gets stronger in spots that are too close in brightness.
    x is the left edge of the digits, or their right edge if negative.
    """
    size = (box[2] - box[0], box[3] - box[1])
    font = font_for("clock", CLOCK_SIZE)
    line = Image.new("L", (1400, size[1]))
    pen = 100
    for char in value:
        ImageDraw.Draw(line).text((pen, baseline - box[1]), char, 255, font, anchor="ls")
        pen += font.getlength(char) + CLOCK_TRACKING
    left, _, right, _ = line.getbbox()
    line = line.crop((left, 0, right, size[1]))
    mask = Image.new("L", size)
    mask.paste(line, (x - box[0] if x > 0 else -x - box[0] - line.width, 0))

    # The shade is soft, so a quarter of the size is plenty and much faster.
    small = (size[0] // 4, size[1] // 4)
    near = mask.resize(small, Image.BOX).filter(ImageFilter.GaussianBlur(4))
    near = near.point([min(255, int(i * 4)) for i in range(256)])
    grey = wall.crop([edge // 4 for edge in box])
    # Shade needed for 4:1 contrast. 112 is the lightest grey that bone digits stand out on,
    # and 114 the darkest that ink digits do.
    darken = grey.point([0 if i <= 112 else int(255 * (1 - 112 / i)) for i in range(256)])
    lighten = grey.point([0 if i >= 114 else int(255 * (114 - i) / (230 - i)) for i in range(256)])
    light_face = ImageStat.Stat(darken, near).mean[0] <= ImageStat.Stat(lighten, near).mean[0] + 12
    face, shade, need = (BONE, INK, darken) if light_face else (INK, BONE, lighten)

    # The constant shadow falls slightly below the digits. A dark one cannot show on a black
    # wallpaper, so light digits get a faint glow there. Behind dark digits it stops before
    # it would cost them their contrast.
    fall = ImageChops.offset(mask.resize(small, Image.BOX).filter(ImageFilter.GaussianBlur(6)), 0, 3)
    fall = fall.point([min(255, int(i * 1.6)) for i in range(256)])
    if light_face:
        shadow = Image.new("L", small, int(255 * CLOCK_DEPTH))
        glow = grey.point([int(255 * 0.4 * CLOCK_DEPTH * max(0, 1 - i / 50)) for i in range(256)])
    else:
        shadow = grey.point([int(255 * min(CLOCK_DEPTH, max(0, 1 - 114 / max(i, 1)))) for i in range(256)])
        glow = None
    need = need.filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(1.5))

    out = Image.new("RGBA", size, CLEAR)
    for colour, strength, shape in ((INK, shadow, fall), (BONE, glow, fall), (shade, need, near)):
        if strength:
            soft = ImageChops.multiply(strength, shape).resize(size, Image.BICUBIC)
            layer = Image.new("RGBA", size, (*rgb(colour), 0))
            layer.putalpha(ImageChops.multiply(soft, frame_window().crop(box)))
            out.alpha_composite(layer)
    top = Image.new("RGBA", size, (*rgb(face), 0))
    top.putalpha(mask)
    out.alpha_composite(top)
    return out


def ruler(minute):
    step, image = 10, Image.new("RGBA", (606, 32), CLEAR)
    draw = ImageDraw.Draw(image)
    for i in range(61):
        length = 30 if i % 15 == 0 else 21 if i % 5 == 0 else 13
        x = 1 + i * step
        alpha = 255 if i <= minute else 90
        draw.rectangle((x - 1, 0, x + 4, length + 1), (*rgb(INK), alpha))
        draw.rectangle((x, 0, x + 3, length), (*rgb(ACID if i == minute else BONE), alpha))
    return image


clock_wall = None  # the wallpaper behind the clock, from grey_quarter()
clock_lock = threading.Lock()


def draw_clock(now):
    with clock_lock:
        wall = clock_wall or Image.new("L", (SCREEN[0] // 4, SCREEN[1] // 4), 12)
        save(number(now.strftime("%H"), HOUR_BOX, 100, 336, wall), "hour.png")
        save(number(now.strftime("%M"), MINUTE_BOX, -1872, 964, wall), "minute.png")
        save(ruler(now.minute), "ruler.png")


# --------------------------------------------------------------- wallpaper
def wallpaper_path():
    source = next((p for p in (RUN / "wallpaper.conf", RUN / "background.conf") if p.exists()), None)
    match = source and re.search(r"^\s*path\s*=\s*(.+?)\s*$", source.read_text(), re.M)
    return Path(match[1]).expanduser() if match else None


def dissolve(cells):
    """Left edge of the wallpaper breaking up into bone and ink squares."""
    cell, cols, rows, left, top = 12, 20, 44, 4, 30
    grey = ImageOps.autocontrast(cells.convert("L").crop((left, top, left + cols, top + rows)), cutoff=2)
    out = Image.new("RGBA", (cols, rows), CLEAR)
    for y in range(rows):
        for x in range(cols):
            if (1 - x / cols) ** 1.3 * 1.05 > threshold(x, y):
                light = grey.getpixel((x, y)) / 255 > threshold(x + 1, y + 2) * 0.9 + 0.05
                out.putpixel((x, y), (*rgb(BONE if light else INK), 255))
    return out.resize((cols * cell, rows * cell), Image.NEAREST)


def rail(cells):
    """Pixelated slice of the wallpaper for the left rail."""
    cols, rows, cell = 8, 40, 6
    small = cells.crop((75, 0, 90, 90)).resize((cols, rows), Image.BOX)
    grey = ImageOps.autocontrast(small.convert("L"))
    out = Image.new("RGBA", (cols, rows), CLEAR)
    for y in range(rows):
        for x in range(cols):
            if min(y, rows - 1 - y) / (rows / 2) * 1.6 > threshold(x, y):
                light = grey.getpixel((x, y)) / 255 > threshold(x, y + 2) * 0.8 + 0.3
                out.putpixel((x, y), (*(rgb(BONE) if light else small.getpixel((x, y))), 255))
    return out.resize((cols * cell, rows * cell), Image.NEAREST)


def matugen(image, key):
    thumb = WALLS / f"{key}-thumb.png"
    image.resize((320, 180), Image.LANCZOS).save(thumb)
    raw = sh("matugen", "image", str(thumb), "--json", "hex", "--dry-run", "--prefer", "saturation", timeout=15)
    thumb.unlink(missing_ok=True)
    try:
        colours = json.loads(raw)["colors"]
        return {name: colours[name]["dark"]["color"] for name in FALLBACK_ACCENT}
    except (ValueError, KeyError):
        return None


notifications = "0"


def draw_bell():
    tab = Image.new("RGBA", (96, 108), CLEAR)
    ImageDraw.Draw(tab).polygon([(0, 20), (20, 0), (96, 0), (96, 108), (0, 108)], accent["primary"])
    write(tab, (76, 68), notifications, 32, INK, bold=True, anchor="ms")
    save(tab, "bell-tab.png")


def open_clock(now):
    """The first clock, on the wallpaper lock.sh starts with if the current one is not ready."""
    global clock_wall
    if copies := sorted(WALLS.glob("*.jpg"), key=lambda p: p.stat().st_mtime):
        clock_wall = grey_quarter(copies[-1])
    draw_clock(now)


def show_wallpaper(path):
    replace(RUN / "wallpaper.path", lambda p: p.write_text(str(path)))


def update_wallpaper(path, first):
    """Scale the wallpaper to the screen, and take colours and textures from it.

    hyprlock stretches a new image to the shape of the old one while it fades between them,
    so every wallpaper has to be the same size. Results are cached per file.
    """
    global clock_wall
    WALLS.mkdir(exist_ok=True)
    key = hashlib.sha1(f"{path}{path.stat().st_mtime_ns}".encode()).hexdigest()[:16]
    scaled, cache = WALLS / f"{key}.jpg", WALLS / f"{key}.json"
    if scaled.exists():
        full = None
        os.utime(scaled)
    else:
        with Image.open(path) as image:
            image.draft("RGB", SCREEN)
            full = ImageOps.fit(image.convert("RGB"), SCREEN, Image.BICUBIC)
        replace(scaled, lambda p: full.save(p, "JPEG", quality=93, subsampling=0))
    clock_wall = grey_quarter(scaled)
    if first:
        draw_clock(datetime.now())
        show_wallpaper(scaled)  # locking should not wait for the colours

    if not cache.exists():
        full = full or Image.open(scaled)
        cells = full.resize((160, 90), Image.BOX)
        dissolve(cells).save(WALLS / f"{key}-dissolve.png")
        rail(cells).save(WALLS / f"{key}-rail.png")
        if colours := matugen(full, key):
            replace(cache, lambda p: p.write_text(json.dumps(colours)))
    if not first:
        show_wallpaper(scaled)
        time.sleep(0.6)  # change the rest about halfway through the fade
    draw_clock(datetime.now())
    for part in ("dissolve", "rail"):
        with Image.open(WALLS / f"{key}-{part}.png") as texture:
            save(texture, f"{part}.png")
    accent.update(json.loads(cache.read_text()) if cache.exists() else FALLBACK_ACCENT)
    draw_bell()
    save(Image.new("RGBA", (10, 128), accent["primary"]), "date-edge.png")

    for old in sorted(WALLS.glob("*.jpg"), key=lambda p: p.stat().st_mtime)[:-KEEP_WALLPAPERS]:
        for file in WALLS.glob(f"{old.stem}*"):
            file.unlink(missing_ok=True)


wallpaper_shown = None


def follow_wallpaper():
    """slideshow.sh keeps changing the wallpaper while the screen is locked."""
    global wallpaper_shown
    path = wallpaper_path()
    if path and path != wallpaper_shown and path.is_file():
        first, wallpaper_shown = wallpaper_shown is None, path
        update_wallpaper(path, first)


# --------------------------------------------------------------------- git
def gitfetch():
    """gitfetch only prints colours to a terminal, so give it one."""
    ours, theirs = pty.openpty()
    fcntl.ioctl(theirs, termios.TIOCSWINSZ, struct.pack("HHHH", 40, 240, 0, 0))
    child = subprocess.Popen(
        ["gitfetch", "--graph-only", "--no-date"],
        stdin=subprocess.DEVNULL, stdout=theirs, stderr=subprocess.DEVNULL,
        env={**os.environ, "COLUMNS": "240", "LINES": "40"},
    )
    os.close(theirs)
    killer = threading.Timer(30, child.kill)
    killer.start()
    out = b""
    try:
        while chunk := os.read(ours, 65536):
            out += chunk
    except OSError:
        pass  # the terminal closes when gitfetch exits
    os.close(ours)
    child.wait()
    killer.cancel()
    return out.decode(errors="replace")


def contributions():
    """Contributions per day over the past year, from the data gitfetch just saved."""
    store = Path.home() / ".local/share/gitfetch/cache.db"
    try:
        with contextlib.closing(sqlite3.connect(f"file:{store}?mode=ro", uri=True)) as db:
            stats = json.loads(db.execute("select stats_data from users order by cached_at desc").fetchone()[0])
        return [day["contributionCount"] for week in stats["contribution_graph"] for day in week["contributionDays"]]
    except (sqlite3.Error, TypeError, ValueError, KeyError):
        return []


def update_git():
    lookup = {";".join(map(str, rgb(c))): level for level, c in enumerate(GIT_LEVELS)}
    rows = []
    for line in gitfetch().splitlines():
        levels = [lookup[c] for c in re.findall(r"\x1b\[38;2;(\d+;\d+;\d+)m", line) if c in lookup]
        if levels:
            rows.append(levels)
    if len(rows) != 7:
        return  # offline or gitfetch changed: keep the last good graph

    weeks = max(map(len, rows))
    today = (datetime.now().weekday() + 1) % 7  # rows run Sunday to Saturday
    pitch_x, pitch_y, w, h = 552 / weeks, 14, 8, 10
    top = 28
    image = Image.new("RGBA", (552, 126), CLEAR)
    draw = ImageDraw.Draw(image)
    active = 0
    for y, levels in enumerate(rows):
        for x, level in enumerate(levels):
            last = x == weeks - 1
            if last and y > today:
                continue
            active += level > 0
            left = round(x * pitch_x)
            draw.rectangle(
                (left, top + y * pitch_y, left + w - 1, top + y * pitch_y + h - 1),
                ACID if last and y == today else GIT_SHADES[level],
            )
    label = f"{active} active days"
    if days := contributions():
        label = f"{sum(days):,} contributions, {sum(count > 0 for count in days)} active days"
    write(image, (552, 15), label, 16, STEEL, anchor="rs")
    save(image, "git.png")


# ------------------------------------------------------------------ status
def update_battery():
    battery = next(Path("/sys/class/power_supply").glob("BAT*"), None)
    image = Image.new("RGBA", (308, 24), CLEAR)
    if battery:
        level = int((battery / "capacity").read_text())
        charging = (battery / "status").read_text().strip() == "Charging"
        write(image, (0, 18), "Charging" if charging else "Battery", 14.67, STEEL)
        write(image, (308, 18), f"{level}%", 17.33, anchor="rs")
        draw = ImageDraw.Draw(image)
        for i in range(14):
            on = i < round(level * 14 / 100)
            colour = (LOW if level < 15 else BONE) if on else LINE
            draw.rectangle((86 + i * 12, 3, 94 + i * 12, 20), colour)
    save(image, "battery.png")


def clock_time(seconds):
    return f"{int(seconds) // 60}:{int(seconds) % 60:02d}"


COVER = 44  # px
COVER_LIMIT = 10_000_000  # bytes
cover_url, cover_image = None, None


def fetch_cover(url):
    """The cover for `url` as a small square, or None. Players give a local file or a web address."""
    parts = urlsplit(url)
    if parts.scheme == "file":
        with open(unquote(parts.path), "rb") as file:
            data = file.read(COVER_LIMIT)
    elif parts.scheme == "https":
        # curl, because Python waits a long time on networks where IPv6 does not work.
        data = subprocess.run(["curl", "-fsSL", "--proto", "=https", "-m", "8", "--max-filesize", str(COVER_LIMIT),
                               "--", url], capture_output=True, check=True).stdout
    else:
        return None
    with Image.open(io.BytesIO(data)) as image:
        image.draft("RGB", (COVER * 4, COVER * 4))
        return ImageOps.fit(image.convert("RGB"), (COVER * 2, COVER * 2), Image.LANCZOS)


def load_cover(url):
    """Runs on its own thread, so a slow download never holds up the progress bar."""
    global cover_image
    for wait in (0, 2, 6):  # the network may still be waking up
        time.sleep(wait)
        if url != cover_url:
            return
        try:
            image = fetch_cover(url)
        except Exception as error:
            print(f"cover: {error!r}", file=sys.stderr)
            continue
        if url == cover_url:
            cover_image = image
        return


def draw_cover(url, playing):
    """The cover, dimmed while paused. Shows micro/media.png when there is none."""
    global cover_url, cover_image
    if url != cover_url:
        cover_url, cover_image = url, None
        if url:
            loader = threading.Thread(target=load_cover, args=(url,), daemon=True)
            loader.start()
            loader.join(0.3)  # local files are ready at once: skip the flash of the icon
    size = COVER * 2
    out, art = Image.new("RGBA", (size, size), CLEAR), cover_image
    if art:
        cut = 16
        mask = Image.new("L", (size, size))
        ImageDraw.Draw(mask).polygon([(0, 0), (size - cut, 0), (size, cut), (size, size), (0, size)], 255)
        out.paste(art if playing else Image.blend(Image.new("RGB", art.size, INK), art, 0.45), (0, 0), mask)
    else:
        with Image.open(HERE / "micro/media.png") as icon:
            icon = icon.convert("RGBA").resize((40, 40), Image.LANCZOS)
        out.alpha_composite(icon, ((size - 40) // 2, (size - 40) // 2))
    save(out, "cover.png")


def update_media():
    form = "{{status}}\t{{title}}\t{{artist}}\t{{position}}\t{{mpris:length}}\t{{mpris:artUrl}}"
    # The player the bar shows, or playerctl's own choice without the shell.
    player = sh("qs", "-c", "cyberacme", "ipc", "call", "media", "player")
    fields = (sh("playerctl", *(["-p", player] if player else []), "metadata", "--format", form) + "\t" * 5).split("\t")[:6]
    status, title, artist, position, length, art = fields
    guard(lambda: draw_cover(art if title else "", status == "Playing"))
    draw_track(shorten(title, 36) or "Nothing playing",
               shorten(artist or "Unknown artist", 28) + (" (paused)" if status == "Paused" else "") if title else "")
    bar = Image.new("RGBA", (176, 44), CLEAR)
    if title:
        position, length = (int(float(v)) / 1e6 if v else 0 for v in (position, length))
        write(bar, (176, 39), f"{clock_time(position)} / {clock_time(length)}" if length else clock_time(position),
              13.33, STEEL, anchor="rs")
        draw = ImageDraw.Draw(bar)
        draw.rectangle((0, 10, 175, 13), LINE)
        if length:
            draw.rectangle((0, 10, round(175 * min(1, position / length)), 13), accent["tertiary"])
    save(bar, "progress.png")


@functools.lru_cache(maxsize=1)
def draw_track(title, artist):
    image = Image.new("RGBA", (340, 44), CLEAR)
    write(image, (0, 18), title, 14.67, bold=True)
    write(image, (0, 39), artist, 13.33, STEEL)
    save(image, "track.png")


rail_values = {"volume": "", "network": "", "bluetooth": ""}


def draw_rail_values(**values):
    rail_values.update(values)
    image = Image.new("RGBA", (48, 122), CLEAR)
    for y, value in zip((13, 65, 117), rail_values.values()):
        write(image, (24, y), value, 12, STEEL, anchor="ms")
    save(image, "rail-values.png")


def update_volume():
    volume = sh("wpctl", "get-volume", "@DEFAULT_AUDIO_SINK@")
    level = re.search(r"[\d.]+", volume)
    draw_rail_values(volume="off" if "MUTED" in volume or not level else round(float(level[0]) * 100))


def update_links():
    global notifications
    wifi = re.search(r"^\*:(\d+)", sh("nmcli", "-t", "-f", "IN-USE,SIGNAL", "dev", "wifi", "list", "--rescan", "no"), re.M)
    wired = re.search(r"^ethernet:connected", sh("nmcli", "-t", "-f", "TYPE,STATE", "dev"), re.M)
    powered = "Powered: yes" in sh("bluetoothctl", "show")
    draw_rail_values(
        network="lan" if wired else wifi[1] if wifi else "off",
        bluetooth=len(sh("bluetoothctl", "devices", "Connected").splitlines()) if powered else "off",
    )
    # The shell counts notifications. swaync does when Waybar is used instead.
    count = sh("qs", "-c", "cyberacme", "ipc", "call", "notifications", "count") or sh("swaync-client", "-c")
    notifications = "9+" if count.isdigit() and int(count) > 9 else count or "0"
    draw_bell()


caps_shown = None


def update_caps():
    """Show micro/caps.png while Caps Lock is on, and an empty image otherwise."""
    global caps_shown
    caps = any(p.read_text().strip() != "0" for p in LEDS.glob("*capslock/brightness"))
    if caps != caps_shown:
        with Image.open(HERE / "micro/caps.png") as badge:
            save(badge.convert("RGBA") if caps else Image.new("RGBA", badge.size, CLEAR), "caps.png")
        caps_shown = caps


def update_weather():
    try:
        data = json.loads(sh("wttrbar", "--location", CITY, timeout=30))
    except ValueError:
        return  # offline: keep the last reading
    degrees = re.search(r"-?\d+", data.get("text", ""))
    if degrees:
        line = f"{CITY} {degrees[0]}°"
        sky = data.get("class", "").replace("_", " ")
        image = Image.new("RGBA", (320, 24), CLEAR)
        write(image, (320, 18), f"{line} {sky}" if sky and len(line) + len(sky) < 30 else line, 17.33, anchor="rs")
        save(image, "weather.png")


# -------------------------------------------------------------------- loop
def guard(job):
    """One broken source must never stop the clock."""
    try:
        job()
    except Exception as error:
        print(f"{job.__name__}: {error!r}", file=sys.stderr)


def repeat(job, seconds):
    def loop():
        while True:
            guard(job)
            time.sleep(seconds)

    threading.Thread(target=loop, daemon=True).start()


def main():
    RUN.mkdir(parents=True, exist_ok=True)
    if "--once" in sys.argv:
        for job in (follow_wallpaper, lambda: draw_clock(datetime.now()), update_battery, update_volume, update_caps,
                    update_media, update_links, update_git, update_weather):
            guard(job)
        time.sleep(2)  # a cover may still be downloading
        guard(update_media)
        return

    os.nice(5)  # typing the password comes first
    started, parent, last = time.time(), os.getppid(), datetime.now()
    guard(lambda: open_clock(last))
    guard(update_caps)
    repeat(follow_wallpaper, 1)
    # Most wallpapers are ready in a moment. lock.sh starts with the original if this one is not.
    while not (RUN / "wallpaper.path").exists() and time.time() - started < 0.4:
        time.sleep(0.01)
    (RUN / "ready").touch()

    for job, seconds in ((update_battery, 10), (update_volume, 2), (update_caps, 0.25), (update_media, 1),
                         (update_links, 10), (update_git, 900), (update_weather, 1800)):
        repeat(job, seconds)

    # hyprlock misses files that change while it is starting, so touch those again afterwards.
    nudged = False

    # Ends with lock.sh, even if it was killed.
    while os.getppid() == parent:
        if not nudged and time.time() - started > 4:
            nudged = True
            for image in RUN.glob("[!.]*.png"):
                if image.stat().st_mtime > started:
                    image.touch()
        now = datetime.now()
        if now.minute != last.minute:
            last = now
            guard(lambda: draw_clock(now))
        time.sleep(1 - time.time() % 1)


if __name__ == "__main__":
    main()
