import QtQuick
import qs.theme
import qs.config
import qs.components
import qs.modules.bar
import qs.services as S

// Any bars in small, over one of your pictures: those of a screen, or of a preset that is not in use.
// bar: what is on them, like Config.bar. looks: which look each widget has, where it is not the first.
Item {
    id: root
    property var bar: Config.bar
    property var looks: ({})
    property var screen: null
    property string topAt: "top"
    property string railAt: "left"
    property int picture: 0
    property real zoom: 0.62           // how big they are, as the real ones would be too small to read
    readonly property bool low: topAt === "bottom"
    readonly property bool far: railAt === "right"
    readonly property real beside: railAt === "off" ? 0 : 48 * zoom
    readonly property real along: topAt === "off" ? 0 : 30 * zoom
    property real inset: 0             // how far in from the side the vertical bar starts, with the bar's colour beside it
    readonly property int fine: Math.ceil(Math.max(width, height * 16 / 9))
    clip: true
    Rectangle { anchors.fill: parent; color: Theme.panel }
    Image { anchors.fill: parent; source: root.fine > 900 ? S.Settings.photo(root.picture) : S.Settings.shot(root.picture, true); fillMode: Image.PreserveAspectCrop; asynchronous: true; mipmap: true; sourceSize.width: Math.max(900, root.fine) }

    // The widgets in groups side by side, and a folded group as its symbol.
    function flat(list) { return [...new Set([].concat(...Registry.usable(list ?? []).map(n => Registry.kind(n) === "group" && bar.extras?.[n]?.style !== "folded" ? Registry.usable(bar.extras?.[n]?.items ?? []) : [n])))]; }
    function fills(name) { return name === "wallpaper" || (Registry.kind(name) === "gap" && (bar.extras?.[name]?.size ?? "fill") === "fill"); }

    component Strip: Item {
        id: strip
        property bool tall: false
        property var names: []
        property var longs: ({})
        readonly property real room: (tall ? height : width) / root.zoom
        function say(name, long) { if (longs[name] !== long) longs = Object.assign({}, longs, { [name]: long }); }
        readonly property var lie: {
            const all = names.map(n => root.fills(n) ? -1 : longs[n] ?? 0), used = all.reduce((a, l) => a + Math.max(0, l), 0), fit = Math.min(1, room / Math.max(1, used)), out = { fit: fit };
            let at = 0;
            S.Bars.share(room, all.map(l => l > 0 ? l * fit : l)).forEach((l, i) => { out[names[i]] = [at, l]; at += l; });
            out.end = at;
            return out;
        }
        Repeater {
            model: strip.names
            Rectangle {
                id: one
                required property string modelData
                readonly property var spot: strip.lie[modelData] ?? [0, 0]
                readonly property bool made: S.Bars.made(modelData)
                x: strip.tall ? 0 : spot[0] * root.zoom; y: strip.tall ? spot[0] * root.zoom : 0
                width: strip.tall ? strip.width : Math.ceil(spot[1] * root.zoom); height: strip.tall ? Math.ceil(spot[1] * root.zoom) : strip.height
                color: modelData === "wallpaper" ? "transparent" : Theme.ink; clip: true
                Loader {
                    active: !one.made && one.modelData !== "wallpaper"; anchors.centerIn: parent
                    sourceComponent: Preview {
                        readonly property real real: empty ? 0 : long
                        onRealChanged: strip.say(one.modelData, real)
                        Component.onCompleted: strip.say(one.modelData, real)
                        visible: !empty; name: one.modelData; tall: strip.tall; screen: root.screen; scale: root.zoom * strip.lie.fit
                        look: root.looks[one.modelData] ?? S.Widgets.def(one.modelData, "look")?.def ?? ""
                    }
                }
                Loader {
                    readonly property string kind: Registry.kind(one.modelData)
                    active: one.made; anchors.centerIn: parent
                    Component.onCompleted: if (one.made && !root.fills(one.modelData)) strip.say(one.modelData, kind === "group" ? 42 : kind === "line" ? 12 : 30)
                    sourceComponent: kind === "group" ? sign : kind === "line" ? line : null
                }
                Component { id: sign; Glyph { width: 13; height: 13; name: "group" } }
                Component { id: line; Rectangle { width: strip.tall ? 12 : 1; height: strip.tall ? 1 : 10; color: Theme.quiet } }
            }
        }
        // The rest, when nothing fills it.
        Rectangle {
            readonly property real from: strip.lie.end * root.zoom
            color: Theme.ink; x: strip.tall ? 0 : from; y: strip.tall ? from : 0
            width: strip.tall ? strip.width : Math.max(0, strip.width - from); height: strip.tall ? Math.max(0, strip.height - from) : strip.height
        }
    }
    Strip { visible: root.railAt !== "off"; tall: true; names: visible ? root.flat(root.bar.rail) : []; x: root.far ? root.width - width - root.inset : root.inset; width: 48 * root.zoom; height: root.height }
    Rectangle { visible: root.inset > 0 && root.railAt !== "off"; x: root.far ? root.width - width : 0; width: root.inset; height: root.height; color: Theme.ink }
    Strip { visible: root.topAt !== "off"; names: visible ? root.flat(root.bar.top) : []; x: root.far ? 0 : root.beside + (root.railAt === "off" ? 0 : root.inset); y: root.low ? root.height - height : 0; width: root.width - root.beside - (root.railAt === "off" ? 0 : root.inset); height: 30 * root.zoom }
}
