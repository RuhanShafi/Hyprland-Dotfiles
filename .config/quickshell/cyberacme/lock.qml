//@ pragma UseQApplication
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services
import qs.modules.lock

// The lock screen, on its own so that nothing that happens to the bars can affect it.
// Start it with .config/hypr/hyprlock/cyberacme/lock.sh, which falls back to hyprlock if this fails.
ShellRoot {
    id: root
    readonly property bool stills: Lock.effects && (Config.lock.fall || Config.lock.rise)
    property bool ready: false         // every still is taken, or it took too long
    function lock() { if (ready) return; ready = true; lock.locked = true; }

    Binding { target: Config; property: "locking"; value: true }

    // What each screen shows just before it locks, for the effect. Never saved to disk.
    Variants {
        id: cameras
        model: root.ready || !root.stills ? [] : Quickshell.screens
        PanelWindow {
            id: camera
            required property var modelData
            screen: modelData
            WlrLayershell.namespace: "cyberacme:lock"
            WlrLayershell.layer: WlrLayer.Overlay
            exclusionMode: ExclusionMode.Ignore
            anchors { top: true; left: true; right: true; bottom: true }
            color: "transparent"
            mask: Region {}
            property bool taken: false
            ScreencopyView {
                id: view
                anchors.fill: parent
                captureSource: camera.modelData
                onHasContentChanged: if (hasContent) camera.take()
            }
            function take() {
                if (taken) return;
                taken = true;
                const name = modelData.name;
                view.grabToImage(result => {
                    Lock.stills = Object.assign({}, Lock.stills, { [name]: result });
                    if (Object.keys(Lock.stills).length >= Quickshell.screens.length) root.lock();
                }, Qt.size(Math.round(modelData.width * modelData.devicePixelRatio), Math.round(modelData.height * modelData.devicePixelRatio)));
            }
        }
    }
    // Locking never waits longer than this for the pictures.
    Timer { interval: 500; running: true; onTriggered: root.lock() }
    Component.onCompleted: if (!stills) root.lock()

    WlSessionLock {
        id: lock
        surface: Component { Surface {} }
        onSecureChanged: if (secure) Lock.begin()
    }
    // A screen that is switched off can take seconds to confirm. The others need not wait to look right.
    Timer { interval: 600; running: lock.locked; onTriggered: Lock.begin() }
    Connections { target: Lock; function onUnlocked() { lock.locked = false; leave.start(); } }
    // Any other way for this to end counts as a failure. 10 tells lock.sh that the password was right.
    Timer { id: leave; interval: 150; onTriggered: Qt.exit(10) }
}
