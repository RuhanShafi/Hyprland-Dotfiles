#!/usr/bin/env bash
# Lock the screen. The shell draws the lock screen (.config/quickshell/cyberacme/lock.qml).
# If that cannot start, or ever stops without the right password, hyprlock takes over.
#   lock.sh             the shell's lock screen
#   lock.sh --hyprlock  hyprlock straight away. Anything after it goes to hyprlock.
#
# The hyprlock layout is ~/.config/hypr/hyprlock.conf. This script adds what hyprlock cannot do
# itself: the bundled fonts, the live graphics, and a copy of the current wallpaper.

here=$(dirname -- "$(readlink -f -- "$0")")
run=$HOME/.cache/hyprlock-cyberacme

mkdir -p "$run" && chmod 700 "$run"

# One lock screen at a time.
exec 9>"$run/lock"
flock -n 9 || exit 0

is_locked() { [[ $(hyprctl locked 2>/dev/null) == *true* ]]; }

if [[ $1 == --hyprlock ]]; then
    shift
elif [[ -e ${CYBERACME_LOCK:=$HOME/.config/quickshell/cyberacme/lock.qml} ]] && command -v qs >/dev/null; then
    # On the way to sleep there is no time for the effect, and nothing should be left on show.
    [[ $(busctl get-property org.freedesktop.login1 /org/freedesktop/login1 \
        org.freedesktop.login1.Manager PreparingForSleep 2>/dev/null) == *true* ]] && export CYBERACME_LOCK_QUICK=1
    # No restarts of its own after a crash, and no reloading when its files are edited.
    QS_DISABLE_CRASH_HANDLER=1 QS_DISABLE_FILE_WATCHER=1 QS_NO_RELOAD_POPUP=1 qs -p "$CYBERACME_LOCK" 9>&- &
    shell=$!
    # It has 5 seconds to cover the screen.
    for _ in {1..50}; do
        is_locked && break
        kill -0 "$shell" 2>/dev/null || break
        sleep 0.1
    done
    is_locked || kill -9 "$shell" 2>/dev/null
    wait "$shell"
    # 10 means the password was right. Anything else means it failed, so the screen must stay locked.
    [[ $? == 10 ]] && exit 0
    # Hyprland keeps the screen locked, and only lets another lock screen take over when told to.
    hyprctl eval 'hl.config({ misc = { allow_session_lock_restore = true } })' >/dev/null
    trap "hyprctl eval 'hl.config({ misc = { allow_session_lock_restore = false } })' >/dev/null" EXIT
fi

# Draws the live parts. It gets a short head start, but never holds up locking.
rm -f "$run/ready" "$run/wallpaper.path"
"$here/render.py" 9>&- &
renderer=$!
trap 'kill "$renderer" 2>/dev/null; hyprctl eval "hl.config({ misc = { allow_session_lock_restore = false } })" >/dev/null' EXIT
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
