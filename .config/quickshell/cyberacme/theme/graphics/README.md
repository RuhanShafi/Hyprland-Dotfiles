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

## App symbols

The `app-*` files stand for apps on the workspaces, for example `app-web.svg` for any browser. Which app uses which is set in `services/Apps.qml`. An app without a symbol shows its own icon in grey.

`workspace-empty.svg` is shown on a workspace with no windows. It is 32 by 24, not square. The shell keeps breaking it up into squares and back.

### Movement

Add numbered files to make a symbol move while its workspace is selected: `app-web.1.svg`, `app-web.2.svg` and so on. They play in order after `app-web.svg`, then it rests. Frames are only taken from the same folder as the symbol, so your own symbol without frames stays still. Timings are in `components/Mosh.qml`.
