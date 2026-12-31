#!/bin/sh
# Prepares pictures for the power screen, so that it opens at once however big they are.
# pictures.sh set OUT FOLDER SKIP   four different ones from FOLDER, never SKIP, as OUT/0.jpg to OUT/3.jpg
# pictures.sh one OUT FILE          a small copy of FILE
# pictures.sh shapes MB FOLDER      every one that is 16:9 and no bigger than MB: 1 if it is quick to load, or 0, then its path
small() { # from, to, size, crop
    timeout 15 vipsthumbnail "$1" --size "$3" --smartcrop "$4" --eprofile srgb -o "$2[Q=90,strip]" 2>/dev/null && [ -s "$2" ] && return
    timeout 15 magick -limit memory 1GiB -limit map 1GiB "$1" -resize "$3^" -gravity center -extent "$3" -quality 90 "$2" 2>/dev/null && [ -s "$2" ]
}
case "$1" in
shapes)
    find -L "$3" -type f \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \) ! -size +"${2}000000c" -print0 |
        nice xargs -0 -r -n 200 timeout 20 magick identify -ping -format '%w %h %i\n' 2>/dev/null |
        awk '$2 > 0 { r = $1 / $2; if (r >= 1.755 && r <= 1.795) { q = $1 * $2 < 9000000; sub(/^[0-9]+ [0-9]+ /, ""); print q "\t" $0 } }' ;;
one) mkdir -p "$(dirname "$2")"; small "$3" "$2.new.jpg" 640x360 centre && mv "$2.new.jpg" "$2" ;;
set)
    rm -rf "$2.new"; mkdir -p "$2.new"
    n=0
    find -L "$3" -type f \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \) | shuf -n 12 >"$2.new/list"
    while [ "$n" -lt 4 ] && IFS= read -r file; do
        [ "$file" = "$4" ] && continue
        small "$file" "$2.new/$n.jpg" 1200x1080 attention && n=$((n + 1))
    done <"$2.new/list"
    [ "$n" -gt 0 ] && rm -f "$2.new/list" && rm -rf "$2" && mv "$2.new" "$2" ;;
esac
