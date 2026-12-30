import QtQuick
import qs

// A little router on the wall under the window, plugged into the outlet. Screen: ping, then download / upload in turns. Lights blink with traffic.
Art {
    id: r
    aw: Room.blue ? 12 : 32; ah: Room.blue ? 6 : 31; ax: Room.blue ? 302 : 90; ay: Room.blue ? 157 : 156          // blue room: the PC tower's LEDs
    property bool upload: false
    property bool blink: false
    click: Room.blue ? (() => Sys.panel("network")) : null
    dayPaint: true
    property bool flash: false           // on for a moment after each beat
    Timer { id: flashOff; interval: 110; onTriggered: { r.flash = false; r.redraw(); } }
    Connections { target: Sys
        function onBeatChanged() { if (Sys.songTint.a > 0 && Room.blue) { r.flash = true; flashOff.restart(); r.redraw(); } }
        function onSongTintChanged() { r.redraw(); }
        function onCalmChanged() { r.blink = false; r.redraw(); } }
    readonly property color q: Sys.ping < 0 ? "#b8444f" : Sys.ping < 60 ? "#57a08f" : Sys.ping < 150 ? "#a98a58" : "#b8444f"
    // short, so it fits next to the arrow: 0B, 1K..99K, .1M...9M, 1M..99M
    function rate(b) { let k = b / 1024, m = k / 1024; return k < 0.5 ? "0B" : k < 99.5 ? Math.round(k) + "K" : m < 0.95 ? "." + Math.max(1, Math.round(m * 10)) + "M" : Math.max(1, Math.min(99, Math.round(m))) + "M"; }
    Timer { interval: 3000; running: !Sys.covered; repeat: true; onTriggered: { r.upload = !r.upload; r.redraw(); } }
    Timer { interval: 450; running: !Sys.covered && !Sys.calm; repeat: true; onTriggered: { r.blink = !r.blink; r.redraw(); } }
    readonly property int fy: 11         // front of the box; you see its left side and a bit of the top, like the other things on the desk
    draw: g => {
        if (Room.blue) return;
        let wire = "#08060a", mast = "#2b2128", shade = "#120a10", top = "#3a2d35", front = "#1f1719", rim = "#2a2023", side = "#31262d", glass = "#040305", key = "#120d10";
        if (r.lively) glass = "#07050a";      // a dark screen, so the numbers read
        if (r.morning) { wire = "#a07a9a"; mast = "#c79ab4"; shade = "#cf9fb6"; top = "#ffe6ea"; front = "#f0c3d0"; rim = "#fbdbe2"; side = "#cf9ab3"; glass = "#2d2644"; key = "#c98aa6"; }
        g.box(12, 26, 1, 4, wire);                                                          // cable to the outlet
        for (let x of [6, 25]) { let y = x === 6 ? 2 : 1; g.box(x, y, 1, 8, mast); }   // antennas
        g.wall(4);
        g.box(4, fy + 14, 27, 2, shade);                                                // shadow on the wall
        g.box(4, fy - 2, 25, 1, top); g.box(5, fy - 1, 25, 1, top);             // top
        g.box(4, fy, 27, 15, front); g.box(4, fy, 27, 1, rim);                    // front
        for (let i = 0; i < 3; i++) g.box(1 + i, fy - 2 + i, 1, 15, side);             // left side
        g.box(6, fy + 1, 21, 13, glass);
        for (let i = 0; i < 3; i++) g.map(28, fy + 3 + i * 4, ["##", "##"], key);
    }
    glow: g => {
        if (Room.blue) {                                // the PC's little LEDs: the left two say how the ping is, the right two blink with download / upload
            if (Sys.songTint.a > 0) {                   // music playing: the LEDs take the song's colour, left pair on the beat, right pair a beat behind
                let t = Sys.songTint, hi = Qt.rgba(Math.min(1, t.r * 1.15), Math.min(1, t.g * 1.15), Math.min(1, t.b * 1.15), 1), lo = Qt.rgba(t.r * 0.35, t.g * 0.35, t.b * 0.35, 1);
                let a = flash || Sys.calm, b = a || Sys.bass > 0.55;          // focus mode: a steady glow
                g.dot(2, 2, 1, 1, String(a ? hi : lo)); g.dot(4, 2, 1, 1, String(a ? hi : lo));
                g.dot(7, 3, 1, 1, String(b ? hi : lo)); g.dot(9, 3, 1, 1, String(b ? hi : lo));
                return;
            }
            let pq = Sys.ping < 0 ? "#ff4a5a" : Sys.ping < 60 ? "#7fd0ff" : Sys.ping < 150 ? "#ffc0e0" : "#ff4a5a", off = "#1a1d2c";
            g.dot(2, 2, 1, 1, pq); g.dot(4, 2, 1, 1, pq);
            g.dot(7, 3, 1, 1, Sys.down > 2048 && blink ? "#ff8fc0" : off);
            g.dot(9, 3, 1, 1, Sys.up > 2048 && !blink ? "#c9b8ff" : off);
            return;
        }
        for (let x of [6, 25]) g.box(x, x === 6 ? 1 : 0, 1, 1, q);
        g.wall(4);
        g.text(7, fy + 2, Sys.ping < 0 ? "OFF" : String(Math.min(999, Sys.ping)), lit(q));
        if (Sys.ping >= 0 && Sys.ping < 100) g.text(17, fy + 2, "MS", day || lively ? lit(mix("#2d2644", q, 0.75)) : mix("#040305", q, 0.5));
        let v = upload ? Sys.up : Sys.down, col = lit(upload ? "#7a69ab" : "#b2606f");
        g.text(7, fy + 8, upload ? "↑" : "↓", col); g.text(26 - wide(rate(v)), fy + 8, rate(v), col);
        [[Sys.ping >= 0, q], [Sys.down > 2048 && blink, "#b2606f"], [Sys.up > 2048 && !blink, "#7a69ab"]].forEach((l, i) => { if (l[0]) g.map(28, fy + 3 + i * 4, ["##", "##"], l[1]); });
    }
}
