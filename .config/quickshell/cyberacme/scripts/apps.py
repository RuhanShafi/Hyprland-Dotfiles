#!/usr/bin/env python3
"""Gives GTK and Qt apps the shell's colours. apps.py on JSON | apps.py off
JSON: { colours: { role: "#rrggbb" }, positive, neutral, onAccent, code: { red … cyan }, font: "name" or "" }
Writes only when something differs. What was there before is kept in STATE/apps-before, and `off` puts it back."""
import json, os, re, shutil, subprocess, sys

HOME = os.path.expanduser("~")
CONFIG = os.environ.get("XDG_CONFIG_HOME") or HOME + "/.config"
DATA = os.environ.get("XDG_DATA_HOME") or HOME + "/.local/share"
BEFORE = os.path.join(os.environ.get("CYBERACME_STATE") or HOME + "/.local/state/cyberacme", "apps-before")
GNOME = "org.gnome.desktop.interface"
NAME = "CyberAcme"
THEMES = [NAME, NAME + "-again"]
NOTE = "Written by the CyberAcme shell (scripts/apps.py). Changes here are lost."
FILES = ["kdeglobals", "gtk-3.0/gtk.css", "gtk-3.0/settings.ini", "gtk-4.0/gtk.css", "gtk-4.0/settings.ini"]

def read(path):
    try:
        with open(path) as f: return f.read()
    except FileNotFoundError: return ""

def write(path, text):
    if read(path) == text and os.path.exists(path): return False
    path = os.path.realpath(path)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    mode = os.stat(path).st_mode & 0o777 if os.path.exists(path) else 0o644
    with open(path + ".cyberacme", "w") as f: f.write(text)
    os.chmod(path + ".cyberacme", mode); os.replace(path + ".cyberacme", path)
    return True

def run(*args):
    try: return subprocess.run(args, capture_output=True, text=True, timeout=10).stdout.strip()
    except (OSError, subprocess.TimeoutExpired): return ""

def setting(key, value):
    if run("gsettings", "get", GNOME, key).strip("'") != value: run("gsettings", "set", GNOME, key, value)

def ini(text, changes):
    """Changes keys in an ini file and leaves every other line alone. None removes a key."""
    changes = {s: dict(k) for s, k in changes.items()}; out = []; section = None
    def rest():
        left = [f"{k}={v}" for k, v in changes.pop(section, {}).items() if v is not None]
        at = len(out)
        while at and not out[at - 1].strip(): at -= 1
        out[at:at] = left
    for line in text.splitlines():
        head = re.match(r"\[(.+)\]\s*$", line)
        if head: rest(); section = head[1]; out.append(line); continue
        key = line.split("=", 1)[0].strip() if "=" in line else None
        if key in changes.get(section, {}):
            value = changes[section].pop(key)
            if value is not None: out.append(f"{key}={value}")
        else: out.append(line)
    rest()
    for section in list(changes):
        if any(v is not None for v in changes[section].values()): out += ["", f"[{section}]"]; rest()
    return "\n".join(out).strip("\n") + "\n"

def rgb(c): return [int(c[i:i + 2], 16) for i in (1, 3, 5)]
def mix(a, b, t): return "#" + "".join(f"{round(x + (y - x) * t):02x}" for x, y in zip(rgb(a), rgb(b)))
def comma(c): return ",".join(map(str, rgb(c)))

def kde(w):
    c = w["colours"]; view = mix(c["ink"], c["panel"], 0.5)
    def group(back, other, text=c["bone"], soft=c["quiet"], **more):
        g = dict(BackgroundNormal=back, BackgroundAlternate=other, DecorationFocus=c["acid"], DecorationHover=c["accent"], ForegroundNormal=text, ForegroundInactive=soft,
                 ForegroundActive=c["accent"], ForegroundLink=c["accent"], ForegroundVisited=c["music"], ForegroundNegative=c["signal"], ForegroundNeutral=w["neutral"], ForegroundPositive=w["positive"])
        return {k: comma(v) for k, v in {**g, **more}.items()}
    dark = w["onAccent"]
    chosen = group(c["accent"], mix(c["accent"], c["panel"], 0.3), dark, mix(dark, c["accent"], 0.25), **{"Foreground" + k: dark for k in ("Active", "Link", "Visited", "Negative", "Neutral", "Positive")})
    effect = {"Disabled": dict(Color=comma(c["panel"]), ColorAmount=0, ColorEffect=0, ContrastAmount=0.65, ContrastEffect=1, IntensityAmount=0, IntensityEffect=0),
              "Inactive": dict(ChangeSelectionColor="false", Color=comma(c["panel"]), ColorAmount=0, ColorEffect=0, ContrastAmount=0, ContrastEffect=0, Enable="false", IntensityAmount=0, IntensityEffect=0)}
    return {**{"ColorEffects:" + k: v for k, v in effect.items()},
            "Colors:Window": group(c["panel"], c["tile"]), "Colors:View": group(view, mix(view, c["tile"], 0.45)), "Colors:Button": group(c["tile"], mix(c["tile"], c["accent"], 0.25)),
            "Colors:Selection": chosen, "Colors:Tooltip": group(c["ink"], c["panel"]), "Colors:Complementary": group(c["ink"], c["panel"]),
            "Colors:Header": group(c["ink"], c["panel"]), "Colors:Header][Inactive": group(c["ink"], c["panel"]),
            "WM": {k: comma(v) for k, v in dict(activeBackground=c["ink"], activeBlend=c["bone"], activeForeground=c["bone"], inactiveBackground=c["ink"], inactiveBlend=c["quiet"], inactiveForeground=c["quiet"]).items()}}

def breeze(w):
    """The names Breeze's GTK themes use."""
    c = w["colours"]; view = mix(c["ink"], c["panel"], 0.5); off = lambda a, b: mix(a, b, 0.55)
    line = mix(c["panel"], c["bone"], 0.2); dark = w["onAccent"]
    base = dict(borders=line, content_view_bg=view, error_color=c["signal"], success_color=w["positive"], warning_color=w["neutral"], link_color=c["accent"], link_visited_color=c["music"],
        theme_base_color=view, theme_bg_color=c["panel"], theme_fg_color=c["bone"], theme_text_color=c["bone"], theme_titlebar_background=c["ink"], theme_titlebar_background_light=c["panel"], theme_titlebar_foreground=c["bone"],
        theme_header_background=c["ink"], theme_header_background_light=c["panel"], theme_header_foreground=c["bone"],
        theme_button_background_normal=c["tile"], theme_button_decoration_focus=c["acid"], theme_button_decoration_hover=c["accent"], theme_button_foreground_active=dark, theme_button_foreground_normal=c["bone"],
        theme_hovering_selected_bg_color=c["accent"], theme_selected_bg_color=c["accent"], theme_selected_fg_color=dark, theme_view_active_decoration_color=c["accent"], theme_view_hover_decoration_color=c["accent"],
        tooltip_background=c["ink"], tooltip_border=line, tooltip_text=c["bone"])
    out = {}
    for k, v in base.items():
        dull = off(v, c["panel"]) if any(x in k for x in ("_fg", "text", "foreground", "error", "success", "warning", "link", "focus", "hover")) else v
        out[k] = v; out[k + "_backdrop"] = v; out[k + "_insensitive"] = dull; out[k + "_backdrop_insensitive"] = out[k + "_insensitive_backdrop"] = dull
    fade = off(c["bone"], c["panel"])
    for state in ("", "unfocused_"):
        out |= {f"insensitive_{state}bg_color": c["panel"], f"insensitive_{state}fg_color": fade, f"insensitive_{state}selected_bg_color": c["tile"], f"insensitive_{state}selected_fg_color": fade}
    out |= dict(insensitive_base_color=view, insensitive_base_fg_color=fade, insensitive_borders=mix(c["panel"], c["bone"], 0.1), unfocused_borders=line, unfocused_insensitive_borders=mix(c["panel"], c["bone"], 0.1), tooltip_background=c["ink"],
        theme_unfocused_base_color=view, theme_unfocused_bg_color=c["panel"], theme_unfocused_fg_color=c["bone"], theme_unfocused_text_color=c["bone"], theme_unfocused_selected_bg_color=c["accent"], theme_unfocused_selected_bg_color_alt=c["accent"], theme_unfocused_selected_fg_color=dark, theme_unfocused_view_bg_color=view, theme_unfocused_view_text_color=c["bone"])
    for k in ("background", "foreground"):
        for state in ("_backdrop", "_insensitive", "_backdrop_insensitive"): out[f"theme_button_{k}{state}"] = out[f"theme_button_{k}_normal{state}"]
    out |= dict(print_paper_backdrop=view, unfocused_insensitive_color=fade)
    return f"/* {NOTE} */\n" + "".join(f"@define-color {k}_breeze {v};\n" for k, v in sorted(out.items()))

def adwaita(w):
    c = w["colours"]; view = mix(c["ink"], c["panel"], 0.5); dark = w["onAccent"]; bone = c["bone"]
    names = dict(accent_bg_color=c["accent"], accent_fg_color=dark, accent_color=c["accent"], destructive_bg_color=c["signal"], destructive_fg_color=c["ink"], destructive_color=c["signal"],
        error_bg_color=c["signal"], error_fg_color=c["ink"], error_color=c["signal"], success_bg_color=w["positive"], success_fg_color=c["ink"], success_color=w["positive"], warning_bg_color=w["neutral"], warning_fg_color=c["ink"], warning_color=w["neutral"],
        window_bg_color=c["panel"], window_fg_color=bone, view_bg_color=view, view_fg_color=bone, headerbar_bg_color=c["ink"], headerbar_fg_color=bone, headerbar_backdrop_color=c["ink"], headerbar_border_color=c["line"],
        sidebar_bg_color=c["ink"], sidebar_fg_color=bone, sidebar_backdrop_color=c["ink"], sidebar_border_color=c["line"], secondary_sidebar_bg_color=c["panel"], secondary_sidebar_fg_color=bone, secondary_sidebar_backdrop_color=c["panel"], secondary_sidebar_border_color=c["line"],
        card_bg_color=c["tile"], card_fg_color=bone, popover_bg_color=c["tile"], popover_fg_color=bone, dialog_bg_color=c["panel"], dialog_fg_color=bone, thumbnail_bg_color=c["tile"], thumbnail_fg_color=bone, overview_bg_color=c["ink"], overview_fg_color=bone)
    return "".join(f"@define-color {k} {v};\n" for k, v in names.items()) + ":root {\n" + "".join(f"  --{k.replace('_', '-')}: {v};\n" for k, v in names.items()) + "}\n"

# Breeze writes light text on the accent when the pointer is over a chosen row, and hides the marks under a slider.
REPAIR = """.view:hover:selected, treeview:hover:selected, iconview:hover:selected, textview text:hover:selected, textview text selection:hover, .view text selection:hover, flowbox flowboxchild:hover:selected { color: @theme_selected_fg_color_breeze; }
scale.horizontal > marks, scale.vertical > marks { color: alpha(@theme_fg_color_breeze, 0.6); }
"""
# Hyprland cuts the corners of windows, so these must not round them first.
WINDOW = ":root { --window-radius: 0px; }\nwindow.csd, window { border-radius: 0; }\n"

def editor(w):
    """Colours for code in Kate and KWrite. They pick the theme whose background is the same as that of other apps."""
    c = w["colours"]; view = mix(c["ink"], c["panel"], 0.5); bone, soft, t = c["bone"], c["quiet"], w["code"]
    def text(colour, **more): return {"text-color": colour, "selected-text-color": w["onAccent"], "bold": False, "italic": False, "underline": False, "strike-through": False, **more}
    kinds = {"Normal": bone, "Keyword": t["magenta"], "Function": t["blue"], "Variable": t["cyan"], "ControlFlow": t["magenta"], "Operator": bone, "BuiltIn": t["cyan"], "Extension": c["accent"], "Preprocessor": t["yellow"], "Attribute": t["blue"], "Char": t["green"], "SpecialChar": t["cyan"],
        "String": t["green"], "VerbatimString": t["green"], "SpecialString": t["green"], "Import": t["yellow"], "DataType": t["blue"], "DecVal": t["yellow"], "BaseN": t["yellow"], "Float": t["yellow"], "Constant": t["yellow"], "Comment": soft, "Documentation": soft, "Annotation": t["cyan"], "CommentVar": soft,
        "RegionMarker": c["accent"], "Information": t["yellow"], "Warning": t["yellow"], "Alert": c["signal"], "Others": t["cyan"], "Error": t["red"]}
    more = {"Keyword": {"bold": True}, "ControlFlow": {"bold": True}, "Comment": {"italic": True}, "Error": {"underline": True}, "Alert": {"bold": True}}
    row = mix(view, bone, 0.06)
    parts = dict(BackgroundColor=view, CodeFolding=mix(view, c["accent"], 0.25), BracketMatching=mix(view, c["accent"], 0.4), CurrentLine=row, IconBorder=view, IndentationLine=mix(view, bone, 0.15), LineNumbers=mix(view, soft, 0.7), CurrentLineNumber=bone, MarkBookmark=c["accent"], MarkBreakpointActive=c["signal"], MarkBreakpointReached=t["yellow"], MarkBreakpointDisabled=c["music"],
        MarkExecution=soft, MarkWarning=t["yellow"], MarkError=c["signal"], ModifiedLines=t["yellow"], ReplaceHighlight=mix(view, t["green"], 0.4), SavedLines=t["green"], SearchHighlight=mix(view, t["yellow"], 0.4), TextSelection=c["accent"], Separator=c["line"], SpellChecking=c["signal"], TabMarker=mix(view, bone, 0.2),
        TemplateBackground=c["tile"], TemplatePlaceholder=mix(view, c["accent"], 0.3), TemplateFocusedPlaceholder=mix(view, c["accent"], 0.45), TemplateReadOnlyPlaceholder=c["tile"], WordWrapMarker=mix(view, bone, 0.15))
    write(f"{DATA}/org.kde.syntax-highlighting/themes/cyberacme.theme", json.dumps({"_note": NOTE, "metadata": {"name": NAME, "revision": 1}, "text-styles": {k: text(v, **more.get(k, {})) for k, v in kinds.items()}, "editor-colors": parts}, indent=4) + "\n")

def keep():
    """What was there, once: the files, and the GNOME settings GTK reads."""
    if os.path.exists(BEFORE + "/settings.json"): return
    for name in FILES:
        if os.path.exists(f"{CONFIG}/{name}"): os.makedirs(os.path.dirname(f"{BEFORE}/{name}"), exist_ok=True); shutil.copy2(f"{CONFIG}/{name}", f"{BEFORE}/{name}")
    os.makedirs(BEFORE, exist_ok=True)
    write(BEFORE + "/settings.json", json.dumps({k: run("gsettings", "get", GNOME, k).strip("'") for k in ("gtk-theme", "font-name")}))

def tell():
    """To open Qt apps: 2 is the widget style, 0 the colours. Fonts have a signal of their own."""
    for kind in (2, 0): run("dbus-send", "--session", "--type=signal", "/KGlobalSettings", "org.kde.KGlobalSettings.notifyChange", f"int32:{kind}", "int32:0")
    run("dbus-send", "--session", "--type=signal", "/KDEPlatformTheme", "org.kde.KDEPlatformTheme.refreshFonts")

def on(w):
    keep(); editor(w); colours = kde(w)
    write(f"{DATA}/color-schemes/{NAME}.colors", ini("", {"General": {"Name": NAME, "ColorScheme": NAME}, **colours}))
    old = read(CONFIG + "/kdeglobals"); font = f"{w['font']},10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1" if w["font"] else None
    extra = {"General": {"ColorScheme": NAME, "ColorSchemeHash": None, "font": font, "menuFont": font, "toolBarFont": font}, "KDE": {"widgetStyle": "Breeze", "frameContrast": 0.2}}
    if write(CONFIG + "/kdeglobals", ini(old, {**colours, **extra})): tell()
    # Breeze in the shell's colours. GTK reads a theme again only when its name changes, so it has two, used in turn.
    names = breeze(w); new = False
    font = w["font"] + " 10" if w["font"] else json.loads(read(BEFORE + "/settings.json")).get("font-name") or "Sans 10"
    for kit in ("gtk-3.0", "gtk-4.0"):
        sheet = f'/* {NOTE} */\n@import url("file:///usr/share/themes/Breeze/{kit}/gtk.css");\n' + names + REPAIR
        for theme in THEMES:
            for name in ("gtk.css", "gtk-dark.css"): new |= write(f"{DATA}/themes/{theme}/{kit}/{name}", sheet)   # GTK 4 asks for the dark one only
        here = f"{CONFIG}/{kit}"
        # Imports have to come first. Anything of your own stays. colors.css is KDE's, and would win over the theme.
        own = re.sub(r"@import\s+(url\()?['\"]?(dank-colors|colors|cyberacme)\.css['\"]?\)?\s*;\s*", "", read(f"{here}/gtk.css"))
        if "Generated with Matugen" in own: own = ""   # left over from an earlier setup
        if kit == "gtk-4.0":
            write(f"{here}/cyberacme.css", f"/* {NOTE} */\n" + adwaita(w) + WINDOW)
            own = "@import 'cyberacme.css';\n" + own
        write(f"{here}/gtk.css", own)
        write(f"{here}/settings.ini", ini(read(f"{here}/settings.ini"), {"Settings": {"gtk-theme-name": NAME, "gtk-application-prefer-dark-theme": "true", "gtk-font-name": font}}))
    now = run("gsettings", "get", GNOME, "gtk-theme").strip("'")
    if new or now not in THEMES: run("gsettings", "set", GNOME, "gtk-theme", THEMES[1] if now == THEMES[0] else THEMES[0])
    setting("color-scheme", "prefer-dark")
    setting("font-name", font)

def off():
    if not os.path.exists(BEFORE + "/settings.json"): return
    for name in FILES:
        if os.path.exists(f"{BEFORE}/{name}"): write(f"{CONFIG}/{name}", read(f"{BEFORE}/{name}"))
    for k, v in json.loads(read(BEFORE + "/settings.json")).items():
        if v: setting(k, v)
    shutil.rmtree(BEFORE); tell()

if __name__ == "__main__":
    # A test copy of the shell leaves your apps alone, unless it has a config folder of its own.
    if os.environ.get("CYBERACME_STATE") and not os.environ.get("XDG_CONFIG_HOME"): sys.exit()
    on(json.loads(sys.argv[2])) if sys.argv[1] == "on" else off()
