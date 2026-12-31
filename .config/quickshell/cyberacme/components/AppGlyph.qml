import QtQuick
import qs.services

// The symbol for an app, or a crosshair for none. An app without a symbol shows its own icon in grey.
Mosh {
    property string app: ""
    readonly property string symbol: app ? Apps.symbol(app) : ""
    own: app && !symbol ? Apps.icon(app) : ""
    name: !app ? "workspace-empty" : symbol || "app-window"
    scatter: !app
}
