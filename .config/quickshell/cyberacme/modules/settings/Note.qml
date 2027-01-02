import QtQuick
import qs.components
import qs.services as S
import qs.modules.notifications

// What a notification looks like: the real card, with something from the system on it. It cannot be clicked.
Card {
    id: root
    property int index: 0
    readonly property var all: [
        { app: "system", name: "System", title: "14 updates are ready", body: "Restart when it suits you.", actions: [{ text: "Update" }, { text: "Later" }] },
        { app: "spectacle", name: "Screenshot", title: "Saved to Pictures", body: "Copied to the clipboard too.", image: S.Settings.shot(4, true) },
        { app: "calinator", name: "Calendar", title: "Dinner in 30 minutes", body: "18:30, at the harbour." },
        { app: "org.kde.dolphin", name: "Files", title: "212 files copied", body: "To the external drive." },
        { app: "system", name: "Storage", title: "34 GB left on this disk", body: "Empty the bin to get 6 GB back.", actions: [{ text: "Empty" }] }
    ]
    width: 420; enabled: false; popup: true; swipe: false
    entry: Object.assign({ title: "", body: "", image: "", actions: [], code: "", reply: false, critical: false, opens: false, low: false, hint: "", up: true, time: S.Settings.now }, all[index % all.length])
}
