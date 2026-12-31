#!/usr/bin/env bash
# Lock the screen with the CyberAcme layout.
#
# The layout is ~/.config/hypr/hyprlock.conf. This script adds what hyprlock cannot do
# itself: the bundled fonts, the live graphics, and a copy of the current wallpaper.

here=$(dirname -- "$(readlink -f -- "$0")")
run=$HOME/.cache/hyprlock-cyberacme

mkdir -p "$run" && chmod 700 "$run"

# One lock screen at a time.
exec 9>"$run/lock"
flock -n 9 || exit 0

# Draws the live parts. It gets a short head start, but never holds up locking.
rm -f "$run/ready" "$run/wallpaper.path"
"$here/render.py" 9>&- &
renderer=$!
trap 'kill "$renderer" 2>/dev/null' EXIT
for _ in {1..20}; do
    [[ -e $run/ready ]] && break
    sleep 0.025
done

# Start on the wallpaper slideshow.sh picked last, then follow it while locked. render.py
# puts a copy that fits the screen in wallpaper.path. If a big one is not ready yet, start on
# the last copy made: fading from the original would stretch it.
if [[ -s $run/wallpaper.conf ]]; then
    start=$(cat "$run/wallpaper.path" 2>/dev/null || ls -t "$run"/wallpapers/*.jpg 2>/dev/null | head -n 1)
    awk -v path="$start" -v live="$run/wallpaper.path" '
        /^ *path *=/ && path {print "    path = " path; next}
        /^}/ {print "    reload_time = 1\n    reload_cmd = cat " live " 2>/dev/null"}
        {print}' "$run/wallpaper.conf" >"$run/background.conf"
elif [[ ! -s $run/background.conf ]]; then
    printf 'background {\n    monitor =\n    color = rgb(0B0C0E)\n}\n' >"$run/background.conf"
fi

started=$SECONDS
FONTCONFIG_FILE=$here/fonts/fonts.conf hyprlock "$@" 9>&-
status=$?

# If the theme could not start, still lock with a plain one. A later failure is
# not retried, so a crash while unlocking never locks the screen again.
if ((status != 0 && SECONDS - started < 3)); then
    hyprlock -c "$here/fallback.conf" 9>&-
fi
