#!/bin/sh
# zone.sh CITY : its time zone and how far that is from UTC, such as "Europe/London +0100". Nothing for an unknown place.
case $1 in "" | *[!A-Za-z\ _/-]*) exit ;; esac
cd /usr/share/zoneinfo || exit
want=$(printf %s "${1##*/}" | tr ' ' '_')
file=$(find . \( -path ./posix -o -path ./right \) -prune -o \( -type f -o -type l \) -iname "$want" -print | sort | head -n 1)
[ -n "$file" ] && echo "${file#./} $(TZ=${file#./} date +%z)"
