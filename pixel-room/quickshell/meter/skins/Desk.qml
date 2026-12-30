import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import qs

// The desk's lights: the LED strip along the desk, the box under it and the PC's glowing edges take the colour of the song
// that's playing (from its cover). And the flaps on the PC's front flip up and down on the beat.
Art {
    id: r
    readonly property var box: Spots.j.deskBox || [279, 150, 64, 59]          // x, y, w, h in the room picture
    aw: box[2]; ah: box[3]; ax: box[0] - 20; ay: box[1]
    ownPaint: true; roomOnly: true; passThrough: true; rooms: ["blue", "pink"]
    // ---- the song's colour ----
    readonly property var player: { let l = Mpris.players.values; for (let i = 0; i < l.length; i++) if (l[i].isPlaying) return l[i]; return null; }
    readonly property string art: player ? (player.trackArtUrl || "") : ""
    property color tint: "transparent"
    property real tintOn: player && tint.a > 0 ? 1 : 0
    Binding { target: Sys; property: "songTint"; value: r.player && r.tint.a > 0 ? r.tint : "transparent" }
    Behavior on tintOn { NumberAnimation { duration: 900 } }
    onTintOnChanged: redraw()
    Canvas {
        id: pick
        width: 10; height: 10; opacity: 0; renderStrategy: Canvas.Immediate
        onImageLoaded: requestPaint()
        Connections { target: r; function onArtChanged() { if (!r.art) return; if (pick.isImageLoaded(r.art)) pick.requestPaint(); else pick.loadImage(r.art); } }
        onPaint: {
            let c = getContext("2d"); c.reset();
            if (!r.art || !isImageLoaded(r.art)) return;
            c.drawImage(r.art, 0, 0, 10, 10);
            let d = c.getImageData(0, 0, 10, 10).data, sx = 0, sy = 0, w = 0;
            for (let i = 0; i < 100; i++) {                 // the cover's main hue, weighted by how colourful each bit is
                let q = Qt.rgba(d[i * 4] / 255, d[i * 4 + 1] / 255, d[i * 4 + 2] / 255, 1), k = q.hsvSaturation * q.hsvValue;
                if (q.hsvHue < 0) continue;
                sx += Math.cos(q.hsvHue * 2 * Math.PI) * k; sy += Math.sin(q.hsvHue * 2 * Math.PI) * k; w += k;
            }
            if (w < 2) { r.tint = "#ff9ac8"; return; }       // a grey cover: pink
            let h = Math.atan2(sy, sx) / (2 * Math.PI); if (h < 0) h += 1;
            r.tint = Qt.hsva(h, 0.6, 1, 1);                   // clean and bright, like a real LED
        }
    }
    glow: g => {
        if (tintOn <= 0.01) return;
        for (let p of [].concat(Spots.j.deskled || [], Spots.j.underled || [], Spots.j.pcblue || [])) {
            let o = Spots.col(p[0], p[1], "#3b74b5"), q = Qt.color(o), lum = q.r * 0.3 + q.g * 0.59 + q.b * 0.11;
            let t = Qt.rgba(tint.r * (0.45 + lum), tint.g * (0.45 + lum), tint.b * (0.45 + lum), 1);   // keep the LED's own bright / dim pixels
            g.dot(p[0] - box[0], p[1] - box[1], 1, 1, mix(o, String(t), tintOn));
        }
    }
    // ---- the flaps on the PC's front: they flip on the beat of the music (still when nothing plays) ----
    property int turn: 0
    Connections { target: Sys
        function onBeatChanged() { r.turn = (r.turn + 1) % 2; r.redraw(); }                            // a beat: flip
        function onBassChanged() { if (Sys.bass === 0 && r.turn) { r.turn = 0; r.redraw(); } } }      // quiet: rest
    draw: g => {                                        // the grille's rows step one down: its zig-zag swaps, like blades going round
        if (!turn) return;
        let gr = Spots.j.grille || {};
        for (let k in gr) { let [x, y] = k.split(",").map(Number), below = gr[x + "," + (y + 1)]; if (below) g.dot(x - box[0], y - box[1], 1, 1, below); }
    }
}
