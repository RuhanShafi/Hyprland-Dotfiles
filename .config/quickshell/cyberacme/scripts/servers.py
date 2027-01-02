#!/usr/bin/env python3
"""Finds local servers and Docker containers for the shell, and says so in lines of JSON whenever something changes.

It reads /proc and Docker's own socket, and looks closely only while the submenu is open. Orders come in as lines of JSON:
  {"set": {"local": true, "docker": true, "units": ["tailscaled"], "ignore": [1234]}}
  {"open": true}                          also say how busy everything is
  {"log": "c:ID"} or {"log": null}        follow one log
  {"do": "start|stop|restart|kill", "id": "c:ID", "g:PROJECT" or "l:PID:START"}
It ends with the shell.
"""
import http.client, ipaddress, json, os, queue, re, select, signal, socket, struct, subprocess, sys, threading, time
from datetime import datetime
from pathlib import Path

HOME, UID = str(Path.home()), os.getuid()
DOCKER = os.environ.get("CYBERACME_DOCKER", "/var/run/docker.sock")
TICK, PAGE, CORES = os.sysconf("SC_CLK_TCK"), os.sysconf("SC_PAGE_SIZE"), os.cpu_count() or 1
BOOT = next(int(l.split()[1]) for l in open("/proc/stat") if l.startswith("btime"))
# Apps that use ports of their own, which are nobody's server.
APPS = re.compile(r"^(spotify|code(-.*)?|codium|cursor|electron\d*|claude(-.*)?|firefox(-bin)?|zen(-bin)?|chrom(e|ium).*|brave|kdeconnectd|discord|slack|steam.*|rustdesk|qs|quickshell|gopls|rust-analyzer|clangd|obsidian|telegram.*|signal.*|sshd?|ssh-agent|docker.*|containerd.*|syncthing|cups.*|Hyprland|X(wayland|org))$", re.I)
RUNS = re.compile(r"^(node|bun|deno|python[\d.]*|java|ruby|php[\d.]*|perl|go|dotnet|beam\.smp|uvicorn|gunicorn|hugo|caddy|nginx|ollama.*|postgres|redis-server|mongod|mysqld|mariadbd)$")
MARKS = ("package.json", "pyproject.toml", "requirements.txt", "Cargo.toml", "go.mod", "deno.json", "composer.json", "Gemfile", "pom.xml", "build.gradle", ".git")
KINDS = [("vite", "Vite"), ("next-server", "Next.js"), ("next", "Next.js"), ("astro", "Astro"), ("nuxt", "Nuxt"), ("webpack", "Webpack"), ("ng serve", "Angular"), ("remix", "Remix"), ("svelte", "Svelte"), ("storybook", "Storybook"),
         ("expo", "Expo"), ("wrangler", "Wrangler"), ("jupyter", "Jupyter"), ("uvicorn", "Python"), ("gunicorn", "Python"), ("flask", "Flask"), ("manage.py", "Django"), ("streamlit", "Streamlit"), ("http.server", "Python files")]
NAMES = {"node": "Node", "bun": "Bun", "deno": "Deno", "java": "Java", "ruby": "Ruby", "php": "PHP", "go": "Go", "postgres": "PostgreSQL", "redis-server": "Redis", "mongod": "MongoDB", "ollama": "Ollama"}
NOT_WEB = {21, 22, 25, 53, 1433, 1521, 3306, 5432, 5672, 6379, 9042, 9092, 9229, 11211, 27017}
BAD = re.compile(r"\b(error|exception|fatal|panic|traceback|refused|failed|critical)\b|\w(Error|Exception)\b", re.I)
ANSI = re.compile(r"\x1b(\[[0-?]*[ -/]*[@-~]|\][^\x07\x1b]*(\x07|\x1b\\)|.)|[\x00-\x08\x0b-\x1f]")

lock, out = threading.RLock(), threading.Lock()
wake = queue.Queue()
want = {"local": True, "docker": True, "units": [], "ignore": [], "count": False}
opened, checked = False, 0
last = {}


def say(kind, value, always=False):
    text = json.dumps({kind: value}, ensure_ascii=False)
    with out:
        if not always and last.get(kind) == text:
            return
        last[kind] = text
        print(text, flush=True)


def read(path):
    try:
        with open(path, "rb") as f:
            return f.read()
    except OSError:
        return b""


# ---- What listens on this computer
def stat(pid):
    """parent, terminal, when it started, processor time and memory"""
    text = read(f"/proc/{pid}/stat").decode(errors="replace")
    if not text:
        return None
    f = text[text.rindex(")") + 2:].split()
    return {"parent": int(f[1]), "tty": int(f[4]), "start": int(f[19]), "cpu": int(f[11]) + int(f[12]), "mem": int(f[21]) * PAGE}


def reach(address):
    ip = ipaddress.ip_address(address)
    ip = getattr(ip, "ipv4_mapped", None) or ip
    if ip.is_loopback:
        return "here"
    if (ip.version == 4 and ip in ipaddress.ip_network("100.64.0.0/10")) or (ip.version == 6 and ip in ipaddress.ip_network("fd7a:115c:a1e0::/48")):
        return "tailscale"
    return "network"


def widest(whos):
    return next((w for w in ("network", "tailscale", "here") if w in whos), "here")


def listening():
    found = {}
    for file in ("/proc/net/tcp", "/proc/net/tcp6"):
        for line in read(file).decode().splitlines()[1:]:
            f = line.split()
            if f[3] != "0A" or int(f[7]) != UID:
                continue
            raw, port = f[1].split(":")
            packed = b"".join(struct.pack("<I", int(raw[i:i + 8], 16)) for i in range(0, len(raw), 8))
            found[f[9]] = (str(ipaddress.ip_address(packed)), int(port, 16))
    return found


owners, asked = {}, None


def holders(sockets):
    """Which process has each one. A server and its helpers can share one, and then it is the oldest."""
    global asked
    if set(sockets) == asked and all(os.path.exists(f"/proc/{p}") for p in owners.values()):
        return owners
    asked = set(sockets)
    owners.clear()
    for pid in sorted((int(p) for p in os.listdir("/proc") if p.isdigit()), key=lambda p: (stat(p) or {"start": 0})["start"]) if sockets else []:
        try:
            for fd in os.listdir(f"/proc/{pid}/fd"):
                link = os.readlink(f"/proc/{pid}/fd/{fd}")
                if link.startswith("socket:["):
                    owners.setdefault(link[8:-1], pid) if link[8:-1] in asked else None
        except OSError:
            continue
    return owners


about = {}


def describe(pid, now):
    key = (pid, now["start"])
    if key in about:
        return about[key]
    try:
        exe, folder = os.path.basename(os.readlink(f"/proc/{pid}/exe").removesuffix(" (deleted)")), os.readlink(f"/proc/{pid}/cwd")
    except OSError:
        return None
    parts = [p for p in read(f"/proc/{pid}/cmdline").decode(errors="replace").split("\0") if p]
    command = " ".join(parts)
    project, at = None, folder
    while at not in (HOME, "/", "") and at.startswith("/"):
        if any(os.path.exists(os.path.join(at, m)) for m in MARKS):
            project = at
            break
        at = os.path.dirname(at)
    good = not APPS.match(exe) and not any(s in command for s in ("/.vscode", "language-server", "--type=", "/extensions/")) and (now["tty"] != 0 or (RUNS.match(exe) and project))
    if not good:
        about[key] = None
        return None
    words = " ".join(os.path.basename(p) for p in parts[:6]).lower()
    kind = next((name for sign, name in KINDS if sign in words), None) or NAMES.get(exe) or ("Python" if exe.startswith("python") else "Rust" if "/target/" in command else exe)
    chain, up = [pid], now["parent"]
    while up > 1 and len(chain) < 20:
        chain.append(up)
        up = (stat(up) or {"parent": 0})["parent"]
    log = None
    try:
        target = os.readlink(f"/proc/{pid}/fd/1")
        log = target if os.path.isfile(target) else None
    except OSError:
        pass
    about[key] = {"id": f"l:{pid}:{now['start']}", "pid": pid, "name": os.path.basename(project or "") or (os.path.basename(folder) if folder not in (HOME, "/") else exe), "kind": kind, "command": command[:400],
                  "folder": "~" + folder[len(HOME):] if folder.startswith(HOME) else folder, "since": (BOOT + now["start"] / TICK) * 1000, "chain": chain, "log": log}
    return about[key]


def lan():
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    try:
        s.connect(("192.0.2.1", 9))  # sends nothing, only asks which address would be used
        return s.getsockname()[0]
    except OSError:
        return ""
    finally:
        s.close()


used = {}


def share(key, total, at):
    """Of the whole computer, since the last time."""
    before = used.get(key)
    used[key] = (total, at)
    return max(0, min(1, (total - before[0]) / (at - before[1]))) if before and at > before[1] else None


def local():
    sockets = listening()
    groups = {}
    for inode, pid in list(holders(sockets).items()):
        groups.setdefault(pid, set()).add(sockets[inode]) if inode in sockets else None
    found, network = [], None
    for pid, places in groups.items():
        now = stat(pid)
        one = describe(pid, now) if now else None
        places = [p for p in places if p[1] not in want["ignore"]]
        if not one or not places:
            continue
        ports = sorted({p[1] for p in places}, key=lambda p: (p in NOT_WEB, p))
        port, who = ports[0], widest({reach(a) for a, p in places if p == ports[0]})
        if who == "network" and network is None:
            network = lan()
        host = network if who == "network" and network else next((a for a, p in places if p == port and reach(a) == "tailscale"), "localhost") if who == "tailscale" else "localhost"
        host = f"[{host}]" if ":" in host else host
        one = one | {"port": port, "ports": ports, "who": who, "address": f"{host}:{port}", "url": f"http://{host if who == 'tailscale' else 'localhost'}:{port}", "web": port not in NOT_WEB}
        found.append(one)
    if opened and found:
        children, all_ = {}, {}
        for p in os.listdir("/proc"):
            if p.isdigit() and (s := stat(p)):
                all_[int(p)] = s
                children.setdefault(s["parent"], []).append(int(p))
        for one in found:
            todo, cpu, mem = [one["pid"]], 0, 0
            while todo:
                p = todo.pop()
                if p in all_:
                    cpu, mem = cpu + all_[p]["cpu"], mem + all_[p]["mem"]
                    todo += children.get(p, [])
            one["cpu"], one["mem"] = share(one["id"], cpu / TICK / CORES, time.monotonic()), mem
    found.sort(key=lambda o: -o["since"])
    return found


# ---- Docker, through its own socket
class Wire(http.client.HTTPConnection):
    def __init__(self, timeout=20):
        super().__init__("docker", timeout=timeout)

    def connect(self):
        self.sock = socket.socket(socket.AF_UNIX)
        self.sock.settimeout(self.timeout)
        self.sock.connect(DOCKER)


def call(method, path, timeout=20):
    wire = Wire(timeout)
    try:
        wire.request(method, path)
        answer = wire.getresponse()
        body = answer.read()
        if answer.status >= 400:
            try:
                raise RuntimeError(json.loads(body)["message"])
            except (ValueError, KeyError):
                raise RuntimeError(f"Docker said {answer.status}") from None
        return json.loads(body) if body.strip() else None
    finally:
        wire.close()


details, crashed, stopping, told, boxes = {}, {}, {}, {}, []


def when(text):
    try:
        return 0 if not text or text.startswith("0001") else datetime.fromisoformat(re.sub(r"\.\d+", "", text).replace("Z", "+00:00")).timestamp() * 1000
    except ValueError:
        return 0


def look():
    """Every container, as the shell shows it."""
    global boxes
    found = []
    for c in call("GET", "/containers/json?all=1"):
        key = (c["Id"], c["State"], c["Status"] if "health" in c["Status"] else "", crashed.get(c["Id"]))
        if key not in details:
            try:
                i = call("GET", f"/containers/{c['Id']}/json")
            except RuntimeError:
                continue
            for old in [k for k in details if k[0] == c["Id"]]:
                del details[old]
            s = i["State"]
            details[key] = {"code": s.get("ExitCode", 0), "since": when(s.get("StartedAt")), "ended": when(s.get("FinishedAt")), "health": (s.get("Health") or {}).get("Status", ""), "tty": i["Config"].get("Tty", False), "stdin": i["Config"].get("OpenStdin", False)}
        d, labels = details[key], c.get("Labels") or {}
        ports = {}
        for p in c.get("Ports") or []:
            if p.get("PublicPort") and p.get("Type") == "tcp":
                one = ports.setdefault(p["PublicPort"], {"port": p["PublicPort"], "who": set(), "web": p["PrivatePort"] not in NOT_WEB})
                one["who"].add(reach(p.get("IP") or "0.0.0.0"))
        name = c["Names"][0].lstrip("/") if c.get("Names") else c["Id"][:12]
        state = "broken" if c["State"] in ("restarting", "dead") or c["Id"] in crashed or d["health"] == "unhealthy" else "starting" if d["health"] == "starting" else "on" if c["State"] == "running" else "paused" if c["State"] == "paused" else "off"
        found.append({"id": "c:" + c["Id"], "name": name, "title": labels.get("com.docker.compose.service") or name, "project": labels.get("com.docker.compose.project", ""), "needs": [n.split(":")[0] for n in labels.get("com.docker.compose.depends_on", "").split(",") if n],
                      "image": "" if c["Image"].startswith("sha256:") or re.fullmatch(r"[0-9a-f]{12,64}", c["Image"]) else c["Image"], "state": state, "runs": c["State"] in ("running", "restarting", "paused"), "unwell": d["health"] == "unhealthy", "loops": c["State"] == "restarting",
                      "ports": [p | {"who": widest(p["who"])} for p in sorted(ports.values(), key=lambda p: (not p["web"], p["port"]))]} | {k: d[k] for k in ("code", "since", "ended", "tty")})
    here = {b["id"][2:] for b in found}
    for gone in [i for i in crashed if i not in here]:
        del crashed[gone]
    boxes = found
    return found


def grouped(found):
    groups, unused = {}, []
    week = time.time() * 1000 - 7 * 86400000
    for b in found:
        if not b["project"] and not b["runs"] and b["state"] != "broken" and b["ended"] < week:
            unused.append(b)
            continue
        key = b["project"] or b["name"]
        groups.setdefault(key, {"id": "g:" + key, "name": key, "parts": []})["parts"].append(b)
    for g in groups.values():
        g["parts"].sort(key=lambda b: b["title"])
    # What runs or broke comes first.
    return {"there": True, "groups": sorted(groups.values(), key=lambda g: (not any(b["runs"] or b["state"] == "broken" for b in g["parts"]), g["name"])), "unused": unused}


def busy():
    """How busy each running container is."""
    now = {}
    for b in [b for b in boxes if b["runs"]]:
        try:
            s = call("GET", f"/containers/{b['id'][2:]}/stats?stream=false&one-shot=true", 5)
            cpu, mem = s["cpu_stats"], s.get("memory_stats") or {}
            now[b["id"]] = {"cpu": share(b["id"], cpu["cpu_usage"]["total_usage"], cpu.get("system_cpu_usage") or 0), "mem": max(0, mem.get("usage", 0) - (mem.get("stats") or {}).get("inactive_file", 0))}
        except (OSError, RuntimeError, KeyError, ValueError, http.client.HTTPException):
            continue
    return now


def heard(e):
    act, who = e.get("Action", ""), (e.get("Actor") or {})
    cid, extra = who.get("ID", ""), who.get("Attributes") or {}
    with lock:
        if act == "kill":
            stopping[cid] = time.monotonic()
        elif act in ("start", "destroy"):
            crashed.pop(cid, None)
        elif act == "die" and extra.get("exitCode", "0") != "0" and time.monotonic() - stopping.get(cid, -99) > 30:
            try:
                made = call("GET", f"/containers/{cid}/json")
            except (OSError, RuntimeError):
                made = None
            # One you were typing in ends with whatever your last command did.
            if made and not (made["Config"].get("Tty") and made["Config"].get("OpenStdin")):
                crashed[cid] = time.time() * 1000
                if time.monotonic() - told.get(cid, -9999) > 600:
                    told[cid] = time.monotonic()
                    threading.Timer(1.5, tell, [cid, extra]).start()


def tell(cid, extra):
    # Some are removed as soon as they end.
    if cid in crashed:
        say("crashed", {"id": "c:" + cid, "name": extra.get("com.docker.compose.service") or extra.get("name", ""), "project": extra.get("com.docker.compose.project", ""), "code": extra.get("exitCode", "")}, True)


def events():
    """Docker says when something happens, so nothing has to be asked over and over."""
    while True:
        if want["docker"] and os.path.exists(DOCKER):
            wire = Wire(None)
            try:
                wire.request("GET", "/events?filters=%7B%22type%22%3A%5B%22container%22%5D%7D")
                answer = wire.getresponse()
                if answer.status == 200:
                    wake.put("docker")
                    while line := answer.readline():
                        if not want["docker"]:
                            break
                        if line.strip():
                            e = json.loads(line)
                            if not e.get("Action", "").startswith(("exec_", "top", "attach", "resize")):
                                heard(e)
                                wake.put("docker")
            except (OSError, ValueError, http.client.HTTPException):
                pass
            finally:
                wire.close()
        wake.put("lost")
        time.sleep(15 if not opened else 4)


# ---- Logs
following = {"id": None, "turn": 0, "wire": None}


def line_of(text):
    stamp, _, rest = text.partition(" ")
    try:
        clock = datetime.fromisoformat(re.sub(r"\.\d+", "", stamp).replace("Z", "+00:00")).astimezone().strftime("%H:%M:%S")
    except ValueError:
        clock, rest = "", text
    rest = ANSI.sub("", rest.split("\r")[-1] if "\r" in rest.rstrip("\r\n") else rest).rstrip()[:600]
    return [clock, rest, bool(BAD.search(rest))]


def follow(key):
    with lock:
        following["turn"] += 1
        turn, following["id"] = following["turn"], key
        if following["wire"] and following["wire"].sock:
            try:
                following["wire"].sock.shutdown(socket.SHUT_RDWR)
            except OSError:
                pass
        following["wire"] = None
    if key:
        threading.Thread(target=pour, args=(key, turn), daemon=True).start()


def pour(key, turn):
    lines, fresh = queue.Queue(), True

    def fetch():
        wire = None
        try:
            if key.startswith("c:"):
                tty = next((b["tty"] for b in boxes if b["id"] == key), False)
                wire = Wire(None)
                with lock:
                    if following["turn"] != turn:
                        return
                    following["wire"] = wire
                wire.request("GET", f"/containers/{key[2:]}/logs?stdout=1&stderr=1&follow=1&timestamps=1&tail=200")
                answer = wire.getresponse()
                if answer.status != 200:
                    return
                if tty:
                    while line := answer.readline():
                        lines.put(line.decode(errors="replace"))
                else:
                    half = {}
                    while len(head := answer.read(8)) == 8:
                        kind, size = head[0], struct.unpack(">I", head[4:])[0]
                        text = half.pop(kind, b"") + answer.read(size)
                        *whole, rest = text.split(b"\n")
                        if rest:
                            half[kind] = rest
                        for line in whole:
                            lines.put(line.decode(errors="replace"))
            else:
                one = next((o for o in about.values() if o and o["id"] == key), None)
                if not one or not one["log"]:
                    return
                with open(one["log"], "rb") as f:
                    f.seek(max(0, os.path.getsize(one["log"]) - 30000))
                    while following["turn"] == turn:
                        if line := f.readline():
                            lines.put(line.decode(errors="replace"))
                        else:
                            time.sleep(0.7)
        except (OSError, ValueError, AttributeError, http.client.HTTPException):
            pass
        finally:
            if wire:
                wire.close()
            lines.put(None)

    threading.Thread(target=fetch, daemon=True).start()
    done = False
    while following["turn"] == turn and not done:
        batch, until = [], time.monotonic() + 0.2
        while len(batch) < 200 and (left := until - time.monotonic()) > 0:
            try:
                line = lines.get(timeout=left)
            except queue.Empty:
                break
            if line is None:
                done = True
                break
            batch.append(line_of(line))
        if (batch or fresh) and following["turn"] == turn:
            say("log", {"id": key, "fresh": fresh, "lines": batch}, True)
            fresh = False


# ---- Orders
def ordered(parts):
    """What others need comes first."""
    left, result = list(parts), []
    while left:
        names = {b["title"] for b in left}
        ready = [b for b in left if not names & (set(b["needs"]) - {b["title"]})] or left[:1]
        result += ready
        left = [b for b in left if b not in ready]
    return result


def act(what, key):
    try:
        if key.startswith("l:"):
            _, pid, start = key.split(":")
            now = stat(int(pid))
            # The number may belong to something else by now.
            if now and now["start"] == int(start):
                os.kill(int(pid), signal.SIGKILL if what == "kill" else signal.SIGTERM)
                for _ in range(40):
                    time.sleep(0.1)
                    if (stat(int(pid)) or {"start": 0})["start"] != int(start):
                        break
                else:
                    raise RuntimeError("It is still running")
        else:
            parts = [b for b in boxes if b["id"] == key or (key.startswith("g:") and key[2:] == (b["project"] or b["name"]))]
            parts = ordered(parts)
            for b in reversed(parts) if what == "stop" else parts:
                if what == "start" and b["state"] == "on" or what == "stop" and not b["runs"]:
                    continue
                with lock:
                    stopping[b["id"][2:]] = time.monotonic()
                call("POST", f"/containers/{b['id'][2:]}/{what}", 60)
        say("done", {"id": key, "text": ""}, True)
    except (OSError, RuntimeError, http.client.HTTPException) as error:
        say("done", {"id": key, "text": "You cannot stop that one" if isinstance(error, PermissionError) else str(error)[:160]}, True)
    if what in ("start", "restart") and following["id"] == key:
        follow(key)
    wake.put("docker")


def orders():
    global opened, checked
    for line in sys.stdin:
        try:
            o = json.loads(line)
        except ValueError:
            continue
        if "set" in o:
            want.update(o["set"])
            checked = 0
            wake.put("docker")
        if "open" in o:
            opened = o["open"]
            used.clear()
            if not opened:
                follow(None)
            wake.put("docker")
        if "log" in o:
            follow(o["log"])
        if "do" in o:
            threading.Thread(target=act, args=(o["do"], o["id"]), daemon=True).start()
    os._exit(0)


def units():
    if not want["units"]:
        return []
    text = subprocess.run(["systemctl", "show", "-p", "Id,LoadState,ActiveState,UnitFileState,Description", "--"] + want["units"], capture_output=True, text=True, timeout=5).stdout
    found = []
    for block in text.split("\n\n"):
        f = dict(l.split("=", 1) for l in block.splitlines() if "=" in l)
        if f.get("LoadState") == "loaded":
            found.append({"id": "s:" + f["Id"], "name": f["Id"].removesuffix(".service"), "about": f["Description"], "on": f["ActiveState"] in ("active", "activating"), "boot": f.get("UnitFileState") == "enabled", "broken": f["ActiveState"] == "failed"})
    return found


def main():
    global checked
    threading.Thread(target=orders, daemon=True).start()
    threading.Thread(target=events, daemon=True).start()
    first = True
    while True:
        ask = set()
        try:
            ask.add(wake.get(timeout=0.1 if first else 2 if opened else 4))
            time.sleep(0.15)  # several come together
            while True:
                ask.add(wake.get_nowait())
        except queue.Empty:
            pass
        first = False
        say("local", local() if want["local"] else [])
        try:
            if not want["docker"] or "lost" in ask and "docker" not in ask:
                boxes.clear()
                say("docker", {"there": False, "groups": [], "unused": []})
            elif "docker" in ask:
                with lock:
                    say("docker", grouped(look()))
        except (OSError, RuntimeError, ValueError, http.client.HTTPException):
            boxes.clear()
            say("docker", {"there": False, "groups": [], "unused": []})
        # Closed, only when they count, and then a look now and then is enough.
        if opened or want["count"] and time.monotonic() - checked > 20:
            checked = time.monotonic()
            try:
                say("services", units())
            except (OSError, subprocess.SubprocessError):
                pass
        if opened:
            say("busy", busy(), True)


main()
