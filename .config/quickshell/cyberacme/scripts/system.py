#!/usr/bin/env python3
"""Prints one line of JSON about the system every two seconds. Used by services/SystemDetails.qml
while the system popout is open. Reads only; sends nothing anywhere."""
import glob, json, os, signal, sys, time

signal.signal(signal.SIGPIPE, signal.SIG_DFL)
PAGE = os.sysconf("SC_PAGE_SIZE")
RUNTIMES = ("python", "node", "bash", "sh", "zsh", "java", "perl", "ruby", "gjs")

def read(path):
    try:
        with open(path) as f: return f.read()
    except (OSError, UnicodeDecodeError): return ""

def number(path):
    try: return int(read(path))
    except ValueError: return None

def sensors():
    return {read(d + "/name").strip(): d for d in glob.glob("/sys/class/hwmon/hwmon*")}

names = {}
def name_of(pid, comm, started):
    """The program a process belongs to, so helpers count towards their app."""
    key = (pid, started)
    if key not in names:
        try: exe = os.path.basename(os.readlink(f"/proc/{pid}/exe").removesuffix(" (deleted)"))
        except OSError: exe = ""
        if exe.startswith("electron"):
            args = [a for a in read(f"/proc/{pid}/cmdline").split("\0")[1:] if a.startswith("/")]
            exe = next((os.path.basename(a if not a.endswith(("app.asar", "resources")) else os.path.dirname(a)) for a in args), exe)
        names[key] = comm if not exe or exe.startswith(RUNTIMES) else exe
    return names[key]

def processes():
    out = {}
    for pid in filter(str.isdigit, os.listdir("/proc")):
        stat, statm = read(f"/proc/{pid}/stat"), read(f"/proc/{pid}/statm").split()
        if not stat or len(statm) < 3: continue
        comm, rest = stat[stat.index("(") + 1:stat.rindex(")")], stat[stat.rindex(")") + 2:].split()
        if rest[1] == "2" or pid == "2": continue          # part of the kernel
        out[int(pid)] = (name_of(pid, comm, rest[19]), int(rest[11]) + int(rest[12]), max(0, int(statm[1]) - int(statm[2])) * PAGE, rest[19])
    return out

def threads():
    rows = [l.split() for l in read("/proc/stat").split("\n") if l.startswith("cpu")]
    return [(sum(map(int, r[1:9])), int(r[4]) + int(r[5])) for r in rows]

model = next((l.split(":")[1].strip() for l in read("/proc/cpuinfo").split("\n") if l.startswith("model name")), "")
for word in ("AMD ", "Intel(R) ", "Core(TM) ", " Processor", " with Radeon Graphics", " CPU"): model = model.replace(word, "")
last_threads, last = threads(), processes()
time.sleep(0.4)
while True:
    now_threads, now = threads(), processes()
    names = {k: v for k, v in names.items() if int(k[0]) in now}
    busy = [max(0, 1 - (b[1] - a[1]) / (b[0] - a[0])) if b[0] > a[0] else 0 for a, b in zip(last_threads, now_threads)]
    span = max(1, now_threads[0][0] - last_threads[0][0])
    apps = {}
    for pid, (name, ticks, memory, started) in now.items():
        old = last.get(pid)
        app = apps.setdefault(name, {"name": name, "cpu": 0, "memory": 0, "pids": []})
        app["cpu"] += max(0, ticks - old[1]) / span if old and old[3] == started else 0
        app["memory"] += memory; app["pids"].append(pid)
    by = lambda key: sorted(apps.values(), key=lambda a: -a[key])[:6]
    top = {a["name"]: a for a in by("cpu") + by("memory")}
    info = {l.split(":")[0]: int(l.split()[1]) * 1024 for l in read("/proc/meminfo").split("\n") if l}
    speeds = [n for n in map(number, glob.glob("/sys/devices/system/cpu/cpu[0-9]*/cpufreq/scaling_cur_freq")) if n]
    hw, disk = sensors(), os.statvfs("/")
    find = lambda names, file: next((v for n in names if n in hw and (v := number(f"{hw[n]}/{file}")) is not None), None)
    print(json.dumps({
        "model": model, "cpu": busy[0], "threads": busy[1:], "speed": max(speeds, default=0) / 1e6,
        "total": info["MemTotal"], "used": info["MemTotal"] - info["MemAvailable"], "free": info["MemFree"],
        "swapTotal": info["SwapTotal"], "swapUsed": info["SwapTotal"] - info["SwapFree"],
        "cpuHeat": find(["k10temp", "zenpower", "coretemp"], "temp1_input"), "gpuHeat": find(["amdgpu"], "temp1_input"),
        "ssdHeat": find(["nvme"], "temp1_input"), "fan": find(["asus", "thinkpad", "dell_smm"], "fan1_input"),
        "gpuBusy": next((n for n in map(number, glob.glob("/sys/class/drm/card*/device/gpu_busy_percent")) if n is not None), None),
        "diskTotal": disk.f_blocks * disk.f_frsize, "diskFree": disk.f_bavail * disk.f_frsize,
        "apps": list(top.values())}), flush=True)
    last_threads, last = now_threads, now
    time.sleep(2)
