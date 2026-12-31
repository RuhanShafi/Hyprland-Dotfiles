#!/bin/sh
# start: run the shell, or Waybar if the shell cannot run.
# swap:  switch between the shell and Waybar (Ctrl Alt W).
case "$1" in
start) qs -c cyberacme || exec waybar ;;
swap)
    if pgrep -x waybar >/dev/null; then
        killall waybar
        exec "$0" start
    fi
    qs -c cyberacme kill
    pgrep -x waybar >/dev/null || exec waybar ;;
esac
