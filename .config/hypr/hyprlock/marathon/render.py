#!/usr/bin/env python3
"""Live parts of the lock screen.

lock.sh runs this while the screen is locked. It redraws PNGs and text files in
~/.cache/hyprlock-marathon, and hyprlock reloads them when they change.
Try it without locking: render.py --once
"""
import fcntl
import hashlib
import html
import json
import os
import pty
import re
import struct
import subprocess
import sys
import termios
import threading
import time
from datetime import datetime
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont, ImageOps

# ---------------------------------------------------------------- settings
CITY = "Canberra"
INK, BONE, STEEL, LINE, ACID = "#0B0C0E", "#E6E8E3", "#8B959A", "#2A2E32", "#C8FF00"
LOW = "#FF4B1F"  # battery under 15%
FALLBACK_ACCENT = {"primary": "#FFB2BE", "tertiary": "#FFB595"}
CLOCK_SIZE = 390
CLOCK_TRACKING = -0.06
CLOCK_OUTLINE = 4  # black outline around the time, in px
# gitfetch's contribution colours, none to most (see [COLORS] 0-4 in gitfetch.conf)
GIT_LEVELS = ["#ebedf0", "#9be9a8", "#40c463", "#30a14e", "#216e39"]
GIT_SHADES = ["#23272B", "#6B7378", "#9CA3A4", "#C6CAC7", "#E6E8E3"]
# -------------------------------------------------------------------------

HERE = Path(__file__).resolve().parent
RUN = Path.home() / ".cache/hyprlock-marathon"
TXT = RUN / "txt"
WALLS = RUN / "wallpapers"
LEDS = Path("/sys/class/leds")
BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]
CLEAR = (0, 0, 0, 0)

Image.MAX_IMAGE_PIXELS = None  # some wallpapers are huge, and they are your own files
accent = dict(FALLBACK_ACCENT)
accent_changed = threading.Event()


def rgb(colour):
    return tuple(int(colour[i : i + 2], 16) for i in (1, 3, 5))


def threshold(x, y):
    return (BAYER[y % 4][x % 4] + 0.5) / 16


def replace(path, write):
    """Write through a temporary file so hyprlock never reads half a file."""
    tmp = path.with_name(f".{threading.get_ident()}-{path.name}")
    write(tmp)
    os.replace(tmp, path)


def save(image, name):
    replace(RUN / name, lambda p: image.save(p, "PNG", compress_level=1))


def text(name, value, limit=None):
    value = " ".join(str(value).split())
    if limit and len(value) > limit:
        value = value[: limit - 3].rstrip() + "..."
    value = html.escape(value)
    path = TXT / name
    if not path.exists() or path.read_text() != value:
        replace(path, lambda p: p.write_text(value))


def sh(*command, timeout=5):
    try:
        done = subprocess.run(command, capture_output=True, text=True, timeout=timeout)
        return done.stdout.strip() if done.returncode == 0 else ""
    except (OSError, subprocess.TimeoutExpired):
        return ""


# ------------------------------------------------------------------- clock
def digits(value, dither=None):
    """Two digits in bone with a black outline, cropped to the ink."""
    font = ImageFont.truetype(str(HERE / "fonts/Archivo-ExpandedBlack.ttf"), CLOCK_SIZE)
    pad, height = 20, 320
    fill = Image.new("L", (900, height), 0)
    edge = Image.new("L", (900, height), 0)
    x = pad
    for char in value:
        ImageDraw.Draw(fill).text((x, 296), char, 255, font, anchor="ls")
        ImageDraw.Draw(edge).text((x, 296), char, 255, font, anchor="ls", stroke_width=CLOCK_OUTLINE)
        x += font.getlength(char) + CLOCK_SIZE * CLOCK_TRACKING
    left, _, right, _ = edge.getbbox()
    box = (left, 0, right, height)
    fill, edge = fill.crop(box), edge.crop(box)

    face = Image.new("RGB", fill.size, rgb(BONE))
    if dither:
        cell, colour = 12, rgb(dither)
        draw = ImageDraw.Draw(face)
        for cy in range(height // cell + 1):
            for cx in range(face.width // cell + 1):
                if (cy * cell / height - 0.42) * 1.5 > threshold(cx, cy):
                    draw.rectangle((cx * cell, cy * cell, (cx + 1) * cell - 1, (cy + 1) * cell - 1), colour)
    out = Image.new("RGBA", fill.size, (0, 0, 0, 0))
    out.paste(Image.new("RGBA", fill.size, (0, 0, 0, 255)), mask=edge)
    out.paste(face, mask=fill)
    # Partly covered edge pixels need the outline's alpha, not the fill's.
    out.putalpha(edge)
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


def draw_clock(now):
    save(digits(now.strftime("%H")), "hour.png")
    save(digits(now.strftime("%M"), accent["primary"]), "minute.png")
    save(ruler(now.minute), "ruler.png")
    text("date", now.strftime("%A %-d %B"))
    text("day", f"Day {now.timetuple().tm_yday} of {366 if is_leap(now.year) else 365}")


def is_leap(year):
    return year % 4 == 0 and (year % 100 != 0 or year % 400 == 0)


# --------------------------------------------------------------- wallpaper
def wallpaper_path():
    match = re.search(r"^\s*path\s*=\s*(.+?)\s*$", (RUN / "background.conf").read_text(), re.M)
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


def draw_accents():
    tab = Image.new("RGBA", (96, 108), CLEAR)
    ImageDraw.Draw(tab).polygon([(0, 20), (20, 0), (96, 0), (96, 108), (0, 108)], accent["primary"])
    save(tab, "bell-tab.png")
    save(Image.new("RGBA", (10, 128), accent["primary"]), "date-edge.png")


def update_wallpaper():
    """Colours and textures taken from the current wallpaper, cached per file."""
    path = wallpaper_path()
    if path and path.is_file():
        WALLS.mkdir(exist_ok=True)
        key = hashlib.sha1(f"{path}{path.stat().st_mtime_ns}".encode()).hexdigest()[:16]
        cache = WALLS / f"{key}.json"
        if not cache.exists():
            with Image.open(path) as image:
                image.draft("RGB", (1920, 1080))
                full = ImageOps.fit(image.convert("RGB"), (640, 360), Image.BILINEAR)
            cells = full.resize((160, 90), Image.BOX)
            dissolve(cells).save(WALLS / f"{key}-dissolve.png")
            rail(cells).save(WALLS / f"{key}-rail.png")
            colours = matugen(full, key)
            if colours:
                replace(cache, lambda p: p.write_text(json.dumps(colours)))
        for part in ("dissolve", "rail"):
            data = (WALLS / f"{key}-{part}.png").read_bytes()
            replace(RUN / f"{part}.png", lambda p: p.write_bytes(data))
        if cache.exists():
            accent.update(json.loads(cache.read_text()))
    draw_accents()
    accent_changed.set()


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
    image = Image.new("RGBA", (552, 98), CLEAR)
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
                (left, y * pitch_y, left + w - 1, y * pitch_y + h - 1),
                ACID if last and y == today else GIT_SHADES[level],
            )
    save(image, "git.png")
    text("git", f"{active} active days")


# ------------------------------------------------------------------ status
def update_battery():
    battery = next(Path("/sys/class/power_supply").glob("BAT*"), None)
    if not battery:
        text("battery", ""), text("battery-label", "")
        return
    level = int((battery / "capacity").read_text())
    status = (battery / "status").read_text().strip()
    text("battery", f"{level}%")
    text("battery-label", "Charging" if status == "Charging" else "Battery")
    image = Image.new("RGBA", (165, 18), CLEAR)
    draw = ImageDraw.Draw(image)
    for i in range(14):
        on = i < round(level * 14 / 100)
        colour = (LOW if level < 15 else BONE) if on else LINE
        draw.rectangle((i * 12, 0, i * 12 + 8, 17), colour)
    save(image, "battery.png")


def clock_time(seconds):
    return f"{int(seconds) // 60}:{int(seconds) % 60:02d}"


def update_media():
    form = "{{status}}\t{{title}}\t{{artist}}\t{{position}}\t{{mpris:length}}"
    status, title, artist, position, length = (sh("playerctl", "metadata", "--format", form) + "\t" * 4).split("\t")[:5]
    bar = Image.new("RGBA", (176, 4), CLEAR)
    if not title:
        text("title", "Nothing playing"), text("artist", ""), text("media-time", "")
    else:
        text("title", title, 36)
        text("artist", f"{artist or 'Unknown artist'}{' (paused)' if status == 'Paused' else ''}", 38)
        position, length = (int(float(v)) / 1e6 if v else 0 for v in (position, length))
        text("media-time", f"{clock_time(position)} / {clock_time(length)}" if length else clock_time(position))
        draw = ImageDraw.Draw(bar)
        draw.rectangle((0, 0, 175, 3), LINE)
        if length:
            draw.rectangle((0, 0, round(175 * min(1, position / length)), 3), accent["tertiary"])
    save(bar, "progress.png")


def update_rail():
    volume = sh("wpctl", "get-volume", "@DEFAULT_AUDIO_SINK@")
    level = re.search(r"[\d.]+", volume)
    text("volume", "off" if "MUTED" in volume or not level else round(float(level[0]) * 100))


def update_links():
    wifi = re.search(r"^\*:(\d+)", sh("nmcli", "-t", "-f", "IN-USE,SIGNAL", "dev", "wifi", "list", "--rescan", "no"), re.M)
    wired = re.search(r"^ethernet:connected", sh("nmcli", "-t", "-f", "TYPE,STATE", "dev"), re.M)
    text("network", "lan" if wired else wifi[1] if wifi else "off")
    powered = "Powered: yes" in sh("bluetoothctl", "show")
    text("bluetooth", len(sh("bluetoothctl", "devices", "Connected").splitlines()) if powered else "off")
    count = sh("swaync-client", "-c")
    text("notifications", "9+" if count.isdigit() and int(count) > 9 else count or "0")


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
        text("weather", f"{line} {sky}" if sky and len(line) + len(sky) < 30 else line)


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
    TXT.mkdir(parents=True, exist_ok=True)
    text("system", f"Arch Linux {os.uname().release.split('-')[0]}")
    fast = (update_battery, update_rail, update_caps, update_media)

    if "--once" in sys.argv:
        for job in (update_wallpaper, lambda: draw_clock(datetime.now()), *fast, update_links, update_git, update_weather):
            guard(job)
        return

    parent = os.getppid()
    last = datetime.now()
    guard(lambda: draw_clock(last))
    guard(update_caps)
    (RUN / "ready").touch()

    threading.Thread(target=guard, args=(update_wallpaper,), daemon=True).start()
    for job, seconds in ((update_battery, 10), (update_rail, 2), (update_caps, 0.25), (update_media, 1),
                         (update_links, 10), (update_git, 900), (update_weather, 1800)):
        repeat(job, seconds)

    # hyprlock misses files that change while it is starting, so nudge it afterwards.
    nudges = [time.monotonic() + delay for delay in (3, 8)]

    # Ends with lock.sh, even if it was killed.
    while os.getppid() == parent:
        if nudges and time.monotonic() > nudges[0]:
            nudges.pop(0)
            for image in RUN.glob("[!.]*.png"):
                image.touch()
        now = datetime.now()
        if (now.hour, now.minute, now.date()) != (last.hour, last.minute, last.date()) or accent_changed.is_set():
            accent_changed.clear()
            last = now
            guard(lambda: draw_clock(now))
        time.sleep(1 - time.time() % 1)


if __name__ == "__main__":
    main()
