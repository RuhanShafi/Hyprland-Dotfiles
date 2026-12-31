# CyberAcme lock screen (hyprlock)

The main lock screen is drawn by the shell: `.config/quickshell/cyberacme/lock.qml`. This one takes
over if that cannot start or stops unexpectedly. To use it directly: `lock.sh --hyprlock`.

| File | What it does |
| --- | --- |
| `lock.sh` | Locks the screen. Super+L and hypridle both run this. |
| `../../hyprlock.conf` | The layout: positions, colours, static text. |
| `fallback.conf` | Plain lock screen, used only if the main one cannot start. |
| `render.py` | Draws the live parts and their text while locked. City, colours and clock size are at the top. |
| `micro/` | Static graphics, one PNG each. |
| `build_micro.py` | Draws the placeholder graphics. Skips files that already exist. |

Built for 1920x1080 at scale 1. `slideshow.sh` picks the wallpaper and writes it to
`~/.cache/hyprlock-cyberacme/wallpaper.conf`; the lock screen follows it, so the wallpaper keeps
changing while locked.

## Swapping a graphic

Replace the PNG in `micro/` and lock again. Any resolution works if the shape stays the
same. For a different shape, change `size` (the shorter side, in pixels) and `position`
for that image in `hyprlock.conf`.

| PNG | Shown at | Notes |
| --- | --- | --- |
| `frame` | 1920x1080 | Laid over the wallpaper. Transparent where the wallpaper shows. |
| `password` | 616x84 | Plate, lock tile and corner brackets. The typing area starts 76px in. |
| `caps` | 160x32 | Badge above the password field, shown while Caps Lock is on |
| `logo` | 48x48 | Top left corner |
| `barcode` | 120x16 | Bottom left |
| `cross` | 22x22 | Under the date panel |
| `volume`, `network`, `bluetooth`, `bell` | 20x20 | Icons |
| `media` | 20x20 | Shown when the song has no cover |

To restore a placeholder, delete the PNG and run `build_micro.py`.

`render.py --once` redraws the live images in `~/.cache/hyprlock-cyberacme` without locking.

## Fonts

| Font | Used for |
| --- | --- |
| KH Interference | Clock, date, day of the year |
| PP Fraktion Mono | Everything else |

Their licences do not allow sharing the files, so they are not in this repo. Put them in
`~/.local/share/fonts/cyberacme/`. Without them the lock screen uses the fonts in `fonts/`.
File names are at the top of `render.py`.
