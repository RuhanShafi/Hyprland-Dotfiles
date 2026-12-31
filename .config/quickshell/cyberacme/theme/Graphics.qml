pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Qt.labs.folderlistmodel

// Finds graphics by name. A file in theme/graphics/ replaces the one in theme/graphics/placeholder/.
// See theme/graphics/README.md.
Singleton {
    id: root

    // Counts edits to each of your files, so a saved change shows straight away.
    property var edits: ({})
    readonly property var mine: index(own, own.count)
    readonly property var stand: index(placeholders, placeholders.count)
    readonly property var names: Object.keys(Object.assign({}, stand, mine)).sort()

    function index(model, count) {
        const found = {};
        for (let i = 0; i < count; i++) {
            const file = model.get(i, "fileName"), base = file.replace(/\.[^.]+$/, "");
            const keep = base.endsWith(".color");
            found[keep ? base.slice(0, -6) : base] = {
                file: file, url: model.get(i, "fileUrl") + "?" + (edits[file] ?? 0), keepColours: keep
            };
        }
        return found;
    }
    function find(name) { return mine[name] ?? stand[name] ?? null; }
    function isPlaceholder(name) { return !(name in mine); }

    readonly property var types: ["*.svg", "*.png", "*.webp", "*.jpg"]
    FolderListModel { id: own; folder: Qt.resolvedUrl("graphics"); nameFilters: root.types; showDirs: false }
    Variants {
        model: Object.values(root.mine).map(entry => entry.file)
        FileView {
            required property string modelData
            path: Qt.resolvedUrl("graphics/" + modelData); watchChanges: true; preload: false; printErrors: false
            onFileChanged: root.edits = Object.assign({}, root.edits, { [modelData]: (root.edits[modelData] ?? 0) + 1 })
        }
    }
    FolderListModel { id: placeholders; folder: Qt.resolvedUrl("graphics/placeholder"); nameFilters: root.types; showDirs: false }
}
