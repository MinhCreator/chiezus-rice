import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import qs

// The cat curled up on the bed. It breathes; at night little z's float up; when music plays its tail flicks;
// and when you come back after being away it opens its eyes and a heart pops up.
Art {
    id: r
    aw: 40; ah: 30; ax: 36; ay: 176
    ownPaint: true; roomOnly: true
    readonly property int ox: 56            // this skin's first art pixel in the picture
    readonly property int oy: 176
    readonly property bool music: { let l = Mpris.players.values; for (let i = 0; i < l.length; i++) if (l[i].isPlaying) return true; return false; }
    readonly property bool night: Room.elev < -6
    property bool inhale: false
    property int tail: 0
    property int awake: 0                   // ticks left with open eyes
    property int zs: 0
    click: () => { r.awake = 4; r.redraw(); }
    Timer { interval: 1500; running: Room.blue && !Sys.covered; repeat: true; onTriggered: { r.inhale = !r.inhale; if (r.awake > 0) r.awake--; r.zs = (r.zs + 1) % 4; r.redraw(); } }
    Timer { interval: 380; running: Room.blue && r.music && !Sys.covered; repeat: true; onTriggered: { r.tail = (r.tail + 1) % 2; r.redraw(); } }
    onMusicChanged: redraw()
    Connections { target: Sys; function onWakeChanged() { r.awake = 4; r.redraw(); } }
    Connections { target: Spots; function onJChanged() { r.redraw(); } }
    draw: g => {
        let cat = Spots.j.cat || [], fur = Spots.j.catCol || "#161d38";
        if (!cat.length) return;
        if (inhale) {                                   // breathing: the back rises a pixel
            let top = {};
            for (let p of cat) if (p[0] >= 63 && p[0] <= 75 && (top[p[0]] === undefined || p[1] < top[p[0]])) top[p[0]] = p[1];
            for (let x in top) g.dot(+x - ox, top[x] - 1 - oy, 1, 1, fur);
        }
        if (music) {                                    // the tail flicks
            let t = tail ? [[61, 200], [60, 199], [59, 198], [59, 197]] : [[61, 201], [60, 201], [59, 202], [58, 202]];
            for (let p of t) g.dot(p[0] - ox, p[1] - oy, 1, 1, fur);
        }
    }
    glow: g => {
        if (awake > 0) {                                // eyes open, a heart above the head
            g.dot(79 - ox, 196 - oy, 1, 1, "#ffe9a8"); g.dot(83 - ox, 196 - oy, 1, 1, "#ffe9a8");
            let hy = 187 - oy - (4 - awake);
            g.map(80 - ox, hy, ["#.#", "###", ".#."], "#ff9ac8");
        } else if (night) {                             // asleep: z's float up from its head
            let z = ["####", "..#.", ".#..", "####"];
            if (zs >= 1) g.map(85 - ox, 188 - oy, z, "rgba(207,227,255,0.5)");
            if (zs >= 2) g.map(88 - ox, 183 - oy, z, "rgba(207,227,255,0.7)");
            if (zs >= 3) g.map(91 - ox, 178 - oy, z, "rgba(207,227,255,0.9)");
        }
    }
}
