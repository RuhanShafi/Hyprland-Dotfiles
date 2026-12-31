#!/usr/bin/env python3
"""What a new terminal opens with: fastfetch and gitfetch, arranged to fit the window without scrolling.

The roomiest arrangement that fits is used: both in full, then closer together, side by side, without the
logo, and last with fewer lines. What each shows is still set in config.jsonc and gitfetch.conf."""
import fcntl, os, pty, re, select, struct, subprocess, sys, termios, time, unicodedata

PROMPT = 4  # rows to leave for the prompt
LEAST = ["GPU Driver", "GitHub", "Packages", "Display", "Terminal", "PC", "Kernel", "Music", "User", "GPU", "WM"]  # first to go
ESCAPE = re.compile(r"\x1b\[[0-9;?]*[a-zA-Z]")


def width(text):
    return sum(0 if unicodedata.combining(c) or c in "\ufe0f\u200d" else 2 if unicodedata.east_asian_width(c) in "WF" else 1 for c in ESCAPE.sub("", text))


def cut(line, room):
    """The line in at most `room` columns, with its colours."""
    if width(line) <= room:
        return line
    out, used = "", 0
    for part in re.findall(r"\x1b\[[0-9;?]*[a-zA-Z]|.", line):
        if part[0] != "\x1b":
            if used + width(part) > room - 1:
                return out + "\u2026\x1b[0m"
            used += width(part)
        out += part
    return out


def blank(line):
    return not ESCAPE.sub("", line).strip()


def trim(lines):
    while lines and blank(lines[0]):
        lines = lines[1:]
    while lines and blank(lines[-1]):
        lines = lines[:-1]
    return lines


def beside(left, right, gap=2):
    size = max(map(width, left), default=0)
    rows = max(len(left), len(right))
    left, right = left + [""] * (rows - len(left)), right + [""] * (rows - len(right))
    return [a + "\x1b[0m" + " " * (size - width(a) + gap) + b for a, b in zip(left, right)]


def widest(lines):
    return max(map(width, lines), default=0)


def main():
    columns, rows = os.get_terminal_size()
    room = rows - PROMPT

    # Each runs in a terminal of its own, of the size it should think it has, so that it keeps its colours.
    def start(columns, *command):
        ours, theirs = pty.openpty()
        fcntl.ioctl(theirs, termios.TIOCSWINSZ, struct.pack("HHHH", rows, columns, 0, 0))
        size = {"COLUMNS": str(columns), "LINES": str(rows)}
        try:
            process = subprocess.Popen(command, stdin=subprocess.DEVNULL, stdout=theirs, stderr=subprocess.DEVNULL, env={**os.environ, **size})
        except OSError:
            process = None
        os.close(theirs)
        return process, ours

    def read(running, seconds):
        process, ours = running
        out, end = b"", time.monotonic() + seconds
        while process:
            if not select.select([ours], [], [], max(0, end - time.monotonic()))[0]:
                process.kill()
                out = b""
                break
            try:
                part = os.read(ours, 65536)
            except OSError:  # it has finished
                break
            if not part:
                break
            out += part
        os.close(ours)
        if process:
            process.wait()
        return trim(out.decode(errors="replace").replace("\r", "").rstrip("\n").split("\n"))

    fast = ("fastfetch", "--pipe", "false")
    full, git = start(columns, *fast), start(columns, "gitfetch")
    full, git = read(full, 3), read(git, 5)  # gitfetch may have to ask GitHub
    if len(full) + 1 + len(git) <= room or any("\x1b_G" in line for line in full):  # a picture as the logo cannot be moved about
        print("\n".join(cut(line, columns) if "\x1b_G" not in line else line for line in full + [""] + git + [""]))
        return
    plain, logo = start(columns, *fast, "--logo", "none"), start(columns, *fast, "--structure", "break")
    small = start(min(columns, 100), "gitfetch") if git else None
    tiny = start(50, "gitfetch", "--graph-only") if git else None
    plain, logo = read(plain, 3), read(logo, 3)
    small, tiny = (read(small, 3), read(tiny, 3)) if git else ([], [])
    info = [line for line in plain if " : " in ESCAPE.sub("", line)] or plain
    logo = [line.rstrip() for line in logo]
    left = max(0, columns - widest(tiny) - 3)  # beside the graph

    def fewer(count):
        lines = list(info)
        for name in LEAST:
            if len(lines) <= count:
                break
            found = next((line for line in lines if re.search(rf"\b{name}\b *:", ESCAPE.sub("", line))), None)
            if found:
                lines.remove(found)
        return lines[:count]

    def options():
        yield full + [""] + small
        if left >= widest(logo) + 40:
            yield beside([cut(line, left) for line in full], tiny)
        if columns >= widest(logo) + 40:
            tight = beside(logo, info)
            yield tight + [""] + small
            if left >= widest(logo) + 40:
                yield beside([cut(line, left) for line in tight], tiny)
        if left >= 40:
            yield beside([cut(line, left) for line in info], tiny)
        yield info + [""] + tiny
        if left >= 40:
            yield beside([cut(line, left) for line in fewer(max(len(tiny), room))], tiny)
        yield fewer(max(3, room - len(tiny) - 1)) + [""] + tiny
        yield fewer(max(0, room))

    for lines in options():
        if len(lines) <= room:
            break
    # Too long to fit across is cut, never wrapped.
    print("\n".join(cut(line, columns) + "\x1b[0m" for line in lines + [""]))


if __name__ == "__main__":
    try:
        if sys.stdout.isatty():
            main()
    except KeyboardInterrupt:
        pass
