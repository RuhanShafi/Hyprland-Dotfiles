import QtQuick
import qs.theme

// A filled curve made of squares, thinning out towards the bottom. Values are 0 to 1.
Canvas {
    id: root
    property var values: []
    property var dense: []             // true where a column is filled more tightly
    property int cell: 6
    property color color: Theme.bone
    property color crest: Theme.bone
    onValuesChanged: requestPaint()
    onDenseChanged: requestPaint()
    onColorChanged: requestPaint()
    onWidthChanged: requestPaint()
    onAvailableChanged: requestPaint()
    readonly property var grid: [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]
    onPaint: {
        const g = getContext("2d"), n = values.length;
        g.reset();
        if (n === 0) return;
        const wide = Math.floor(width / cell), tall = Math.floor(height / cell);
        for (let x = 0; x < wide; x++) {
            const p = n === 1 ? 0 : x / (wide - 1) * (n - 1), i = Math.min(n - 1, Math.floor(p)), next = values[Math.min(n - 1, i + 1)];
            const value = values[i] + (next - values[i]) * (p - i), top = Math.round((1 - Math.max(0, Math.min(1, value))) * (tall - 1));
            for (let y = top; y < tall; y++) {
                const first = y === top, fade = 0.92 - 0.6 * (y - top) / Math.max(1, tall - top);
                const fill = dense.length > 0 ? (dense[i] ? 0.9 : 0.5) : fade;
                if (!first && (grid[(y % 4) * 4 + x % 4] + 0.5) / 16 > fill) continue;
                g.fillStyle = first ? crest : color;
                g.fillRect(x * cell, y * cell, cell - 1, cell - 1);
            }
        }
    }
}
