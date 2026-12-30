#!/usr/bin/env bash
# Lock the screen with the Marathon layout.
#
# The layout is ~/.config/hypr/hyprlock.conf. This script adds what hyprlock cannot do
# itself: the bundled fonts, the live graphics, and a copy of the current wallpaper.

here=$(dirname -- "$(readlink -f -- "$0")")
run=$HOME/.cache/hyprlock-marathon

mkdir -p "$run/txt" && chmod 700 "$run"

# One lock screen at a time.
exec 9>"$run/lock"
flock -n 9 || exit 0

# Use the wallpaper slideshow.sh picked last. It stays the same for the whole lock.
if [[ -s $run/wallpaper.conf ]]; then
    cp "$run/wallpaper.conf" "$run/background.conf"
elif [[ ! -s $run/background.conf ]]; then
    printf 'background {\n    monitor =\n    color = rgb(0B0C0E)\n}\n' >"$run/background.conf"
fi

# Draws the live parts. It gets a short head start, but never holds up locking.
rm -f "$run/ready"
"$here/render.py" 9>&- &
renderer=$!
trap 'kill "$renderer" 2>/dev/null' EXIT
for _ in {1..20}; do
    [[ -e $run/ready ]] && break
    sleep 0.025
done

started=$SECONDS
FONTCONFIG_FILE=$here/fonts/fonts.conf hyprlock "$@" 9>&-
status=$?

# If the theme could not start, still lock with a plain one. A later failure is
# not retried, so a crash while unlocking never locks the screen again.
if ((status != 0 && SECONDS - started < 3)); then
    hyprlock -c "$here/fallback.conf" 9>&-
fi
