import QtQuick
import Quickshell
import qs

// A phone lying on the bed. A notification comes in: it lights up and buzzes (wiggles), and stays lit a little while.
// Click it to open your notifications. (The overview shell pings it: qs -c meter ipc call meter buzz.)
Art {
    id: r
    aw: 14; ah: 10; ax: 82; ay: 192
    ownPaint: true; roomOnly: true
    property int lit: 0                     // half-seconds left lit
    property int shake: 0                   // half-seconds left buzzing
    property int step: 0
    Connections { target: Sys; function onBuzzChanged() { r.lit = 16; r.shake = 4; r.redraw(); } }
    Timer { interval: 120; running: r.shake > 0; repeat: true; onTriggered: { r.step++; r.redraw(); } }
    Timer { interval: 500; running: r.lit > 0; repeat: true; onTriggered: { r.lit--; if (r.shake > 0) r.shake--; r.redraw(); } }
    readonly property int dx: shake > 0 ? (step % 2 ? 1 : -1) : 0
    // lying flat on the blanket, seen from above the foot of the bed: a little slanted box
    draw: g => {
        let x = 4 + dx, y = 4;
        g.box(x + 1, y, 7, 1, "#1b2033"); g.box(x, y + 1, 8, 1, "#161a2b"); g.box(x, y + 2, 7, 1, "#121523");
        g.box(x + 1, y + 3, 7, 1, "#0d1224");           // its shadow on the bed
    }
    glow: g => {
        if (lit <= 0) return;
        let x = 4 + dx, y = 4;
        g.box(x + 2, y, 5, 1, "#bfe6ff"); g.box(x + 1, y + 1, 5, 1, "#9fd4f8");
        g.dot(x + 6, y + 1, 1, 1, "#ff9ac8");           // the app's little dot
        if (shake > 0) {                                 // buzz lines
            let a = step % 2 ? "rgba(207,227,255,0.8)" : "rgba(207,227,255,0.4)";
            g.dot(x - 2, y, 1, 2, a); g.dot(x + 10, y, 1, 2, a);
        }
    }
    MouseArea {
        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
        onClicked: { r.lit = 0; r.redraw(); Quickshell.execDetached(["sh", "-c", "qs -c overview ipc call panel open system && qs -c overview ipc call panel systemPage notes"]); }
    }
}
