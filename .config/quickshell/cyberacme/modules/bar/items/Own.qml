import QtQuick
import qs.modules.bar
import qs.services

// A widget you made. Looks.qml puts it together, and its second line comes out while you point at it.
BarItem {
    extra: hovered && !preview ? Own.of(moduleId).more : ""
}
