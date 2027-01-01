pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.theme

// Runs matugen whenever the wallpaper, the chosen colour or the contrast changes. It only asks for colours: matugen's
// own templates and skwd are left alone. The lock screen reads the same file, so this runs in the bars' shell only.
Singleton {
    id: root
    readonly property bool used: Theme.from !== "scheme" && !Theme.skwd
    property bool open: false          // the Colours page is, and shows every style
    readonly property string picture: decodeURIComponent(String(Theme.wallpaper).replace("file://", ""))
    readonly property var wanted: Theme.from === "scheme" || !(used || open) ? [] : Theme.from === "colour" ? ["colour", Schemes.valid(Config.colours.colour) ? Config.colours.colour : Config.initial("colours.colour"), tone] : picture === "" ? [] : ["image", picture, String(Math.max(0, Config.colours.source)), tone]
    readonly property string tone: String(Math.max(-100, Math.min(100, Config.colours.tone)) / 100)
    property var latest: null          // the last answer
    property string problem: ""
    readonly property bool busy: make.running

    onWantedChanged: soon.restart()
    Component.onCompleted: soon.restart()
    Timer { id: soon; interval: 60; onTriggered: { if (root.wanted.length === 0) return; if (make.running) { make.again = true; return; } make.again = false; make.command = [Quickshell.shellPath("scripts/palette.py"), ...root.wanted]; make.running = true; } }
    Process {
        id: make
        property bool again: false
        stdout: StdioCollector { id: answer }
        stderr: StdioCollector { id: complaint }
        onExited: code => {
            if (again) return soon.restart();
            root.problem = code === 0 ? "" : complaint.text.trim().split("\n")[0] || "matugen did not work";
            if (code !== 0) return;
            try { root.latest = JSON.parse(answer.text); } catch (error) { return; }
            if (file.text().trim() !== answer.text.trim()) file.setText(answer.text);
        }
    }
    FileView { id: file; path: Config.folder + "/palette.json"; blockLoading: true; printErrors: false; onSaved: Theme.matugen.reload() }
}
