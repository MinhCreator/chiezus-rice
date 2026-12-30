import QtQuick
import Quickshell
import qs

// The long lamp on the ceiling: it switches on in the evening (the sun low, like the wallpaper's own day and night),
// and goes off while you're away (the idle shell says so after 3 minutes), back on when you return.
Art {
    id: r
    aw: 92; ah: 34; ax: 236; ay: 2
    ownPaint: true; roomOnly: true
    readonly property int ox: 256
    readonly property int oy: 2
    readonly property bool auto: Room.elev < 2 && !Sys.away
    property var manual: null           // you clicked it: on or off until the next evening / morning
    onAutoChanged: manual = null
    readonly property bool on: Room.blue && (manual !== null ? manual : auto)
    click: () => { r.manual = !r.on; }
    opacity: on ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 1400; easing.type: Easing.InOutQuad } }
    Connections { target: Spots; function onJChanged() { r.redraw(); } }
    glow: g => {
        let L = Spots.j.lamp || [];
        for (let p of L) {
            let x = p[0] - ox, y = p[1] - oy;
            g.dot(x, y, 1, 1, "#eef8ff");                         // the lit strip under the bar
            g.dot(x, y + 1, 1, 1, "rgba(200,232,255,0.55)");
            for (let k = 2; k < 12; k++) g.dot(x, y + k, 1, 1, "rgba(190,225,255," + (0.2 * Math.pow(1 - k / 12, 1.6)).toFixed(3) + ")");   // its soft light below
        }
    }
}
