import QtQuick
import qs.theme
import qs.components
import qs.services as S

// What is on a blade: the heading, what the page is for, and the page. Frame.qml has two, for the one that is open
// and the one coming or going. It builds up out of blocks behind the crossing blade, and breaks up in front of it.
Item {
    id: root
    property var ring                  // Ring.qml, which knows where the crossing blade is
    property int place: 0              // which page, counted like ring.at
    property real goal: 0              // the page it is on its way to
    property real amount: 1            // how much there is of everything
    readonly property int page: ring.name(place)
    readonly property var about: S.Settings.pages[page]
    readonly property bool coming: place > ring.base   // on the far side of the crossing blade
    readonly property bool here: ring.still ? !coming : true
    // A page is read once it is where you are going, and kept until it is out of sight.
    property int have: -99999
    readonly property bool wanted: place === Math.round(goal)
    onWantedChanged: if (wanted) have = place
    onPlaceChanged: if (wanted) have = place
    Component.onCompleted: if (wanted) have = place
    readonly property bool loaded: have === place && (here || wanted)

    readonly property real before: ring.side + ring.lean + 22
    readonly property real span: width - 2 * before
    // As wide as there is room for. What does not fit below is reached by scrolling.
    readonly property real k: Math.min(1, span / 1460)
    readonly property real high: height - 126 - 62
    // The blade carries its page along; the one it covers gives way a little.
    readonly property real slide: coming ? (1 - ring.t) * ring.travel : -ring.t * 90
    readonly property real share: ring.still ? 1 : coming ? Math.min(1, 0.08 + ring.t * 1.05) : Math.max(0, 1 - ring.t * 1.12)
    readonly property real shown: Math.min(share, amount)
    visible: here && amount > 0
    enabled: ring.still && !coming
    // Nothing of it shows past the blade.
    readonly property real from: coming ? ring.across + ring.wide[1] / 2 : 0
    readonly property real to: coming || ring.still ? width : ring.across + ring.wide[1] / 2
    Item {
        x: root.from; width: Math.max(0, root.to - root.from); height: parent.height; clip: !ring.still
        Item {
            x: root.slide - root.from; width: root.width; height: root.height
            // Sideways between blades, and from below when the whole menu comes and goes.
            component Piece: Build { still: true; cell: 9; from: root.ring.still ? Qt.vector2d(0, 1) : Qt.vector2d(-1, 0); amount: root.shown }
            Piece { x: root.before; y: 12; width: name.implicitWidth; height: name.implicitHeight; seed: 0.3; amount: Math.min(1, root.shown * 1.2); Title { id: name; font.pixelSize: 88; text: root.about.name; color: Theme.acid } }
            Piece {
                x: root.before + name.implicitWidth + 40; y: 50; width: root.width - root.before - x; height: 72; seed: 0.5
                Small { width: parent.width; wrapMode: Text.Wrap; maximumLineCount: 3; elide: Text.ElideRight; lineHeight: 1.3; horizontalAlignment: Text.AlignRight; font.pixelSize: 15; color: S.Settings.trouble ? Theme.signal : Theme.bone; text: S.Settings.trouble || root.about.about }
            }
            Piece {
                // A little wider than the page, for the squares and outlines that stick out.
                x: (root.width - width) / 2; y: 126; width: 1516 * root.k; height: root.high; seed: 0.21
                Scroller { id: scroller; anchors.fill: parent; k: root.k; open: root.enabled; page: loader; Loader { id: loader; x: 28; active: root.loaded; width: 1460; height: Math.max(936, item?.tall ?? 0); source: root.loaded ? Qt.resolvedUrl("pages/" + root.about.file + ".qml") : ""; onLoaded: { const from = item.start ?? 0; scroller.begin(0); if (from > 0) Qt.callLater(scroller.begin, from); } } }
            }
        }
    }
}
