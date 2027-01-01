#!/usr/bin/env python3
"""Lock and night light times, for hypridle and hyprsunset. They only read files, so this makes copies.

set idle FOLDER DIM LOCK OFF SLEEP   minutes. Copies hypridle.conf with these times, and restarts hypridle with it.
set night FOLDER KELVIN FROM TO      the same for hyprsunset.conf, such as 5000 18:00 7:30.
usual idle|night FOLDER ...          removes the copy and goes back to your own file.
start idle|night FOLDER              at login: becomes the program, with the copy if there is one.

Your own files are never changed. With CYBERACME_STATE set, nothing is restarted.
"""
import os, re, signal, subprocess, sys, time
from pathlib import Path

HYPR = Path.home() / ".config/hypr"
PROGRAM = {"idle": "hypridle", "night": "hyprsunset"}
COPY = {"idle": "hypridle.conf", "night": "night/hypr/hyprsunset.conf"}
NOTE = "# Written by the CyberAcme shell from {} (scripts/timers.py). Changes here are lost.\n"


def blocks(text, name, change):
    """Runs `change` on the inside of every `name { }`."""
    return re.sub(rf"(?ms)^(\s*{name}\s*\{{)(.*?)(^\}})", lambda m: m[1] + change(m[2]) + m[3], text)


def swap(body, key, value):
    return re.sub(rf"(?m)^(\s*{key}\s*=\s*)[^\s#]+", lambda m: m[1] + value, body, count=1)


def idle(text, dim, lock, off, sleep):
    dim, lock, off, sleep = (float(v) for v in (dim, lock, off, sleep))
    if not (0.5 <= dim < lock < sleep <= 600 and dim < off < sleep):
        sys.exit("Those times are not in order")
    seen = set()

    def change(body):
        does = re.search(r"(?m)^\s*on-timeout\s*=\s*(.*)$", body)
        does = does[1] if does else ""
        kind = next((k for k, sign in (("sleep", "suspend"), ("lock", "lock-session"), ("off", "dpms"), ("dim", "brightnessctl")) if sign in does), None)
        if kind is None:
            return body
        seen.add(kind)
        return swap(body, "timeout", str(round({"dim": dim, "lock": lock, "off": off, "sleep": sleep}[kind] * 60)))

    text = blocks(text, "listener", change)
    if "lock" not in seen:
        sys.exit("hypridle.conf has no part that locks")
    return text


def night(text, kelvin, start, end):
    if not 1000 <= float(kelvin) <= 10000 or not all(re.fullmatch(r"([01]?\d|2[0-3]):[0-5]\d", t) for t in (start, end)) or start == end:
        sys.exit("Those times cannot be used")
    seen = set()

    def change(body):
        warm = re.search(r"(?m)^\s*temperature\s*=", body) is not None
        seen.add(warm)
        body = swap(body, "time", start if warm else end)
        return swap(body, "temperature", str(round(float(kelvin)))) if warm else body

    text = blocks(text, "profile", change)
    if seen != {True, False}:
        sys.exit("hyprsunset.conf needs one warm part and one plain part")
    return text


def command(kind, copy):
    if not copy.exists():
        return [PROGRAM[kind]], os.environ.copy()
    if kind == "idle":
        return ["hypridle", "-c", str(copy)], os.environ.copy()
    # hyprsunset has no option for this, but looks in here first.
    return ["hyprsunset"], os.environ | {"XDG_CONFIG_HOME": str(copy.parent.parent)}


def running(kind):
    found = subprocess.run(["pgrep", "-x", "-u", str(os.getuid()), PROGRAM[kind]], capture_output=True, text=True)
    return [int(p) for p in found.stdout.split()]


def launch(kind, copy):
    run, env = command(kind, copy)
    child = subprocess.Popen(run, env=env, start_new_session=True, stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    time.sleep(0.6)
    return child.poll() is None


def restart(kind, copy):
    if os.environ.get("CYBERACME_STATE"):
        return
    for pid in running(kind):
        os.kill(pid, signal.SIGTERM)
    for _ in range(30):
        if not running(kind):
            break
        time.sleep(0.1)
    if launch(kind, copy):
        return
    # Never left without one: that would mean no automatic lock.
    copy.unlink(missing_ok=True)
    launch(kind, copy)
    sys.exit(f"{PROGRAM[kind]} did not accept it, so your own file is in use")


def main():
    what, kind, folder, *values = sys.argv[1:]
    copy = Path(folder).expanduser() / COPY[kind]
    if what == "start":
        run, env = command(kind, copy)
        os.execvpe(run[0], run, env)
    if what == "usual":
        copy.unlink(missing_ok=True)
    else:
        source = HYPR / f"{PROGRAM[kind]}.conf"
        text = NOTE.format(source) + {"idle": idle, "night": night}[kind](source.read_text(), *values)
        copy.parent.mkdir(parents=True, exist_ok=True)
        new = copy.with_suffix(".new")
        new.write_text(text)
        new.replace(copy)
    restart(kind, copy)


main()
