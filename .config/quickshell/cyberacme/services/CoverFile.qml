import QtQuick
import Quickshell
import Quickshell.Io

// An album cover as a local file. Qt never finishes downloading some of them, so curl does it.
// Fetched only while `wanted`. The last cover stays until the next one is ready; two files take turns.
Scope {
    id: root
    required property string name
    property bool wanted: false
    property string art: ""
    property string source: ""
    readonly property bool busy: get.running
    property int turn: 0
    onArtChanged: load()
    onWantedChanged: load()
    Component.onCompleted: load()
    function load() {
        if (!wanted) return;
        if (!/^https?:/.test(art)) { source = art; return; }
        if (get.running) { if (get.from !== art) get.running = false; return; } // onExited starts the next
        if (get.from === art && source !== "") return;
        turn = 1 - turn;
        get.file = Quickshell.env("XDG_RUNTIME_DIR") + "/cyberacme-" + name + "-" + turn; get.from = art;
        get.running = true;
    }
    Process {
        id: get
        property string file
        property string from
        command: ["curl", "-fsSL", "--proto", "=http,https", "--max-filesize", "10M", "-m", "15", "-o", file, "--", from]
        onExited: code => {
            if (from !== root.art) Qt.callLater(root.load);
            else root.source = code === 0 ? "file://" + file : "";
        }
    }
}
