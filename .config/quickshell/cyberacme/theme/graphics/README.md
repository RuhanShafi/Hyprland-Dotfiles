# Graphics

Everything in `placeholder/` is a stand-in. To replace one, put your file in **this** folder
with the same name. It appears straight away, with no restart. Delete it to get the placeholder back.

| You want | Name it |
| --- | --- |
| Tinted by the shell, like the placeholders | `volume.svg` |
| Its own colours kept | `volume.color.png` |

- SVG, PNG, WebP and JPG work. Use a transparent background for anything tinted, because only
  the shape is used.
- Any size works. It is scaled to fit its slot and never moves the layout. For PNG, use at least
  twice the size shown.
- To see every graphic and which are still placeholders, run
  `qs -c cyberacme ipc call gallery toggle`.
