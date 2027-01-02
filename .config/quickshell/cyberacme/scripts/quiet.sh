#!/bin/sh
# Ends well when nothing can be heard. Some apps keep a stream open without a sound in it, so this listens for a moment.
# quiet.sh playing: a media player says it plays, so a pause in it is no silence.
export LC_ALL=C
pactl list sink-inputs | awk '
    /^Sink Input/ { found += open; open = 0 }
    /^\tCorked: no/ { open = 1 }
    /^\tMute: yes/ { open = 0 }
    /application.name = "speech-dispatcher-dummy"/ { open = 0 } # always there, and never makes a sound
    END { exit !(found + open) }' || exit 0
[ "$1" = playing ] && exit 1
# A tenth of a second of what goes to the speakers. It is only measured.
timeout 1 parec -d @DEFAULT_MONITOR@ --raw --format=s16le --rate=8000 --channels=1 --latency-msec=20 2>/dev/null | head -c 1600 | od -An -v -td2 -w2 |
    awk '{ v = $1 < 0 ? -$1 : $1; if (v > most) most = v } END { exit NR == 0 || most > 30 }'
