import QtQuick
import Quickshell
import Quickshell.Io
import qs

// The plant by the window grows with your study quests (Obsidian, Study/Quests, ~/.local/bin/quest-card):
// a flower opens on a leaf tip for each quest step you tick today. Nothing ticked by the evening: it droops, a bit sad.
Art {
    id: r
    readonly property var box: Spots.j.plantBox || [20, 136, 20, 56]          // x, y, w, h in the room picture
    aw: box[2]; ah: box[3]; ax: box[0] - 20; ay: box[1]
    ownPaint: true; roomOnly: true; rooms: ["blue", "pink"]
    property int realTicks: 0
    readonly property int ticks: Sys.flowers >= 0 ? Sys.flowers : realTicks
    property int hour: new Date().getHours()
    onTicksChanged: redraw()
    onHourChanged: redraw()
    Process {
        id: lister; command: [Quickshell.env("HOME") + "/.local/bin/quest-card", "list"]
        stdout: StdioCollector { onStreamFinished: { try { let t = JSON.parse(text).today; r.realTicks = Array.isArray(t) ? t.length : (+t || 0); } catch (e) {} } }
    }
    Timer { interval: 120000; repeat: true; running: Room.scene !== ""; triggeredOnStart: true; onTriggered: { r.hour = new Date().getHours(); if (!lister.running) lister.running = true; } }
    Connections { target: Spots; function onJChanged() { r.redraw(); } }
    draw: g => {
        let tips = Spots.j.plantTips || [];
        if (ticks === 0 && hour >= 18) {                 // drooping: the leaves dull a little, the tips hang down a pixel
            for (let p of Spots.j.plant || []) g.dot(p[0] - box[0], p[1] - box[1], 1, 1, mix(Spots.col(p[0], p[1], "#1c3a44"), "#24304a", 0.35));
            for (let p of tips) g.dot(p[0] - box[0], p[1] - box[1] + 1, 1, 1, Spots.col(p[0], p[1], "#1c3a44"));
        }
        let cols = ["#ff9ac8", "#c9b8ff", "#ffb3d1", "#8eddff", "#ff9ac8", "#ffd1e8"];
        for (let i = 0; i < Math.min(ticks, tips.length); i++) {
            let [x, y] = tips[i], px = x - box[0], py = y - box[1];
            g.dot(px, py - 2, 1, 1, cols[i]); g.dot(px - 1, py - 1, 1, 1, cols[i]); g.dot(px + 1, py - 1, 1, 1, cols[i]); g.dot(px, py, 1, 1, cols[i]);
            g.dot(px, py - 1, 1, 1, "#fff0a0");
        }
    }
}
