import QtQuick
import qs.theme
import qs.services

// Behind full-screen pages: the wallpaper as slow, dark data.
Item {
    Rectangle { anchors.fill: parent; color: Theme.ink }
    Picture {
        anchors.fill: parent
        source: "file://" + Session.wall
        raw: true; live: 0.08; cell: 6; enter: 1
        light: Theme.mix(Theme.tile, Theme.ink, 0.15); hot: Theme.mix(Theme.tile, Theme.bone, 0.06)
    }
}
