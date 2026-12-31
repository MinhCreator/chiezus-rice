import QtQuick
import Quickshell

// A drawing on the wallpaper's own pixel grid (1 art pixel = 4 screen px), so a skin looks painted into the room.
//   draw(g)  things, in the raw colours of the video; Room lights them like the wallpaper (room.frag)
//   glow(g)  screens and lamps, shown as they are
// g.box(x, y, w, h, colour)  g.text(x, y, "ABC", colour)  g.map(x, y, rows, colour, size)
// g.wall(x0): from here on things hang on the wall, which runs away to the right. Its lines meet at row 124 of the
// wallpaper (measured on the old poster and the window sill), and so do the letters.
Item {
    id: a
    property int aw: 10
    property int ah: 10
    property int ax: 0                  // where it hangs in the 360 x 225 art pixels of the screen
    property int ay: 0
    property var draw: g => {}
    property var glow: g => {}
    property bool ownPaint: false         // paints taken from the wallpaper itself: lit like the room but not re-toned
    property bool dayPaint: false         // it has its own morning colours for light mode (it checks a.morning in draw)
    readonly property bool day: Room.bright > 0.5            // light mode's morning light is in the room
    readonly property bool morning: dayPaint && day
    onDayChanged: redraw()
    readonly property bool lively: Room.vivid > 0.5          // light mode's pink room: screens need brighter ink there too
    onLivelyChanged: redraw()
    // screens and lamps in a bright room: the same colour, turned up so it still reads
    function lit(col) { if (!day && !lively) return String(col); let q = Qt.color(String(col)); return String(Qt.hsva(q.hsvHue, q.hsvSaturation * 0.8, Math.min(1, q.hsvValue * 1.3 + 0.12), 1)); }
    property bool roomOnly: false       // a piece of the blue room only (the cat, the lamp...): never a free card
    property var click: null            // a function: what a left click on it does (painted in the room only)
    property var rooms: ["blue"]            // roomOnly pieces: the rooms that have this thing (its spot is in that room's spots.json)
    property bool passThrough: false     // painted in the room: the mouse goes straight through it (big boxes over other pieces)
    property bool patch: false          // blue room: paint out the wallpaper's poster under this skin (scenes/blue/clean.png)
    readonly property int c: 4
    implicitWidth: aw * c; implicitHeight: ah * c
    width: implicitWidth; height: implicitHeight
    function redraw() { base.requestPaint(); lamps.requestPaint(); }
    function wide(s) { let w = 0; for (let ch of s) w += (font[ch] || font[" "])[0].length + 1; return w - 1; }
    function fit(s, w) {                // words as this font can write them: capitals, only letters it has, cut to w art pixels
        let t = Array.from(String(s).toUpperCase()).filter(ch => font[ch]).join("").trim();
        while (t && wide(t) > w) t = t.slice(0, -1);
        return t.trim();
    }
    // a flat W x H sheet laid onto a four-cornered screen in the picture (corners in this skin's art pixels): a true perspective map
    function quad(tl, tr, br, bl) {
        let [x0, y0] = tl, [x1, y1] = tr, [x2, y2] = br, [x3, y3] = bl;
        let dx1 = x1 - x2, dx2 = x3 - x2, dx3 = x0 - x1 + x2 - x3, dy1 = y1 - y2, dy2 = y3 - y2, dy3 = y0 - y1 + y2 - y3;
        let den = dx1 * dy2 - dx2 * dy1, g = (dx3 * dy2 - dx2 * dy3) / den, h = (dx1 * dy3 - dx3 * dy1) / den;
        let a = x1 - x0 + g * x1, b = x3 - x0 + h * x3, c = x0, d = y1 - y0 + g * y1, e = y3 - y0 + h * y3, f = y0;
        return { a, b, c, d, e, f, g, h,
            A: e - f * h, B: c * h - b, C: b * f - c * e, D: f * g - d, E: a - c * g, F: c * d - a * f, G: d * h - e * g, H: b * g - a * h, I: a * e - b * d };
    }
    function sheet(W, H) {              // a blank sheet to paint on: null shows the wallpaper through
        let buf = new Array(W * H).fill(null);
        return { W, H, buf,
            put(x, y, col) { if (x >= 0 && y >= 0 && x < W && y < H) buf[y * W + x] = col; },
            box(x, y, w, h, col) { for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) this.put(x + i, y + j, col); },
            map(x, y, rows, col) { for (let j = 0; j < rows.length; j++) for (let i = 0; i < rows[j].length; i++) if (rows[j][i] === "#") this.put(x + i, y + j, col); },
            text(x, y, t, col) { for (let ch of t) { let f = a.font[ch] || a.font[" "]; this.map(x, y, f, col); x += f[0].length + 1; } } };
    }
    function lay(g, m, s, n) {          // every art pixel of the screen looks up its spot on the sheet (n: cut finer, 1/n art pixel, so letters can tilt)
        n = n || 1;
        let k = m.g + m.h + 1, X = [m.c, (m.a + m.c) / (m.g + 1), (m.b + m.c) / (m.h + 1), (m.a + m.b + m.c) / k], Y = [m.f, (m.d + m.f) / (m.g + 1), (m.e + m.f) / (m.h + 1), (m.d + m.e + m.f) / k];
        let from = l => Math.max(0, Math.floor(Math.min(...l) * n)), to = (l, end) => Math.min(end * n, Math.ceil(Math.max(...l) * n)), x1 = to(X, aw), y1 = to(Y, ah);
        for (let y = from(Y); y < y1; y++) for (let x = from(X); x < x1; x++) {
            let px = (x + 0.5) / n, py = (y + 0.5) / n, w = m.G * px + m.H * py + m.I;
            let u = (m.A * px + m.B * py + m.C) / w * s.W, v = (m.D * px + m.E * py + m.F) / w * s.H;
            if (u < 0 || v < 0 || u >= s.W || v >= s.H) continue;
            let col = s.buf[Math.floor(v) * s.W + Math.floor(u)];
            if (col) g.dot(x / n, y / n, 1 / n, 1 / n, col);
        }
    }
    function part(m, s, x, y, w, h) {   // the four corners of a piece of the sheet, to lay something finer there (the letters)
        let at = (u, v) => { let p = u / s.W, q = v / s.H, k = m.g * p + m.h * q + 1; return [(m.a * p + m.b * q + m.c) / k, (m.d * p + m.e * q + m.f) / k]; };
        return quad(at(x, y), at(x + w, y), at(x + w, y + h), at(x, y + h));
    }
    function mix(c1, c2, t) { return String(Qt.tint(c1, Qt.alpha(c2, t))); }
    // the room's tone: the skins' paints are mixed for the pink room; in the blue room they turn into its night-blue light
    // (greyer, bluer, a bit brighter), so paper and ink look painted in. Screens (glow) keep their own colours.
    function tone(col) {
        if (Room.scene === "" || (Room.kit && !Spots.j.ramp)) return String(col);
        let h = String(col).replace("#", ""), al = 1;
        if (h.length === 8) { al = parseInt(h.slice(0, 2), 16) / 255; h = h.slice(2); }
        if (h.length !== 6) return String(col);
        let q = { r: parseInt(h.slice(0, 2), 16) / 255, g: parseInt(h.slice(2, 4), 16) / 255, b: parseInt(h.slice(4, 6), 16) / 255, a: al }, l = q.r * 0.3 + q.g * 0.59 + q.b * 0.11;
        // the room's posters: navy ramp (measured on them), dark to light; a paint lands on it by brightness, keeping a bit of its own hue
        // the pink room's posters: rose frames and mauve paper with dark ink, so paper stays light and ink dark there
        let ramp = Room.kit ? Spots.j.ramp : Room.blue ? [[0.0, [11, 26, 60]], [0.08, [24, 39, 71]], [0.17, [35, 52, 115]], [0.26, [47, 75, 111]], [0.38, [63, 103, 153]], [0.6, [122, 159, 208]]]
                             : [[0.0, [26, 17, 23]], [0.1, [47, 20, 34]], [0.18, [72, 35, 38]], [0.26, [102, 63, 79]], [0.34, [123, 62, 73]], [0.44, [156, 92, 108]]];
        let t = Room.blue ? Math.max(0, Math.min(0.3, 0.27 - l * 0.75))          // like the posters: light paper turns dark navy, dark ink turns light blue
                          : Math.max(0, Math.min(0.44, l * 0.85)), o = ramp[ramp.length - 1][1];
        for (let n = 0; n < ramp.length - 1; n++) if (t <= ramp[n + 1][0]) { let f = (t - ramp[n][0]) / (ramp[n + 1][0] - ramp[n][0]); o = ramp[n][1].map((v, c) => v + (ramp[n + 1][1][c] - v) * f); break; }
        let k = 0.45, ch = [q.r - l, q.g - l, q.b - l];
        return String(Qt.rgba(Math.max(0, Math.min(1, o[0] / 255 + ch[0] * k)), Math.max(0, Math.min(1, o[1] / 255 + ch[1] * k)), Math.max(0, Math.min(1, o[2] / 255 + ch[2] * k)), q.a));
    }

    readonly property var font: ({
        " ": ["..", "..", "..", "..", ".."], ".": [".", ".", ".", ".", "#"], "%": ["#.#", "..#", ".#.", "#..", "#.#"], "°": ["##", "##", "..", "..", ".."], "-": ["...", "...", "###", "...", "..."], "/": ["..#", "..#", ".#.", "#..", "#.."], "!": ["#", "#", "#", ".", "#"], "+": ["...", ".#.", "###", ".#.", "..."], Q: ["###", "#.#", "#.#", "##.", ".##"], X: ["#.#", "#.#", ".#.", "#.#", "#.#"], Z: ["###", "..#", ".#.", "#..", "###"],
        "↓": ["..#..", "..#..", "#.#.#", ".###.", "..#.."], "↑": ["..#..", ".###.", "#.#.#", "..#..", "..#.."],
        "0": ["###", "#.#", "#.#", "#.#", "###"], "1": ["##.", ".#.", ".#.", ".#.", "###"], "2": ["###", "..#", "###", "#..", "###"], "3": ["###", "..#", ".##", "..#", "###"], "4": ["#.#", "#.#", "###", "..#", "..#"],
        "5": ["###", "#..", "###", "..#", "###"], "6": ["###", "#..", "###", "#.#", "###"], "7": ["###", "..#", "..#", ".#.", ".#."], "8": ["###", "#.#", "###", "#.#", "###"], "9": ["###", "#.#", "###", "..#", "###"],
        A: [".#.", "#.#", "###", "#.#", "#.#"], B: ["##.", "#.#", "##.", "#.#", "##."], C: ["###", "#..", "#..", "#..", "###"], D: ["##.", "#.#", "#.#", "#.#", "##."], E: ["###", "#..", "##.", "#..", "###"], F: ["###", "#..", "##.", "#..", "#.."],
        G: ["###", "#..", "#.#", "#.#", "###"], H: ["#.#", "#.#", "###", "#.#", "#.#"], I: ["###", ".#.", ".#.", ".#.", "###"], J: ["..#", "..#", "..#", "#.#", "###"], K: ["#.#", "#.#", "##.", "#.#", "#.#"], L: ["#..", "#..", "#..", "#..", "###"],
        M: ["#...#", "##.##", "#.#.#", "#...#", "#...#"], N: ["#..#", "##.#", "#.##", "#..#", "#..#"], O: ["###", "#.#", "#.#", "#.#", "###"], P: ["###", "#.#", "###", "#..", "#.."], R: ["##.", "#.#", "##.", "#.#", "#.#"],
        S: ["###", "#..", "###", "..#", "###"], T: ["###", ".#.", ".#.", ".#.", ".#."], U: ["#.#", "#.#", "#.#", "#.#", "###"], V: ["#.#", "#.#", "#.#", "#.#", ".#."], W: ["#...#", "#...#", "#.#.#", "##.##", "#...#"], Y: ["#.#", "#.#", ".#.", ".#.", ".#."]
    })
    function pen(ctx, toned) {
        let tn = toned ? (c => a.tone(c)) : (c => String(c));
        return {
            x0: -1,
            wall(x) { this.x0 = x; },
            // pink room: the wall runs away to the right (lines meet at row 124). Blue room: its right wall runs away to the
            // left, and its lines meet at art pixel (-17, 109) (measured on the posters' frames), so things shrink toward the left.
            at(x, y) { return this.x0 < 0 || Room.kit ? y : Room.blue ? y + (x - this.x0) * (a.ay + y - 109) / (a.ax + 37 + this.x0) : y + (x - this.x0) * (124 - a.ay - y) * 0.0018; },
            box(x, y, w, h, col) {
                ctx.fillStyle = tn(col);
                if (this.x0 < 0) { ctx.fillRect(x * a.c, y * a.c, w * a.c, h * a.c); return; }
                for (let i = x; i < x + w; i++) { let t = Math.round(this.at(i, y)), b = Math.round(this.at(i, y + h)); ctx.fillRect(i * a.c, t * a.c, a.c, Math.max(1, b - t) * a.c); }
            },
            dot(x, y, w, h, col) { ctx.fillStyle = tn(col); ctx.fillRect(x * a.c, y * a.c, w * a.c, h * a.c); },     // never slanted
            map(x, y, rows, col, k) {
                k = k || 1; ctx.fillStyle = tn(col);
                for (let j = 0; j < rows.length; j++) for (let i = 0; i < rows[j].length; i++) if (rows[j][i] === "#") {
                    if (this.x0 < 0) { ctx.fillRect((x + i * k) * a.c, (y + j * k) * a.c, k * a.c, k * a.c); continue; }
                    for (let p = (x + i * k) * a.c, e = p + k * a.c; p < e; p++) {         // on the wall: cut into thin columns that follow its lines
                        let t = Math.round(this.at((p + 0.5) / a.c, y + j * k) * a.c); ctx.fillRect(p, t, 1, Math.round(this.at((p + 0.5) / a.c, y + (j + 1) * k) * a.c) - t); }
                }
            },
            text(x, y, s, col) { for (let ch of s) { let f = a.font[ch] || a.font[" "]; this.map(x, y, f, col); x += f[0].length + 1; } }
        };
    }
    Image { id: dayMap; source: "file://" + Room.dayPath; visible: false; smooth: false }
    Image { id: lightMap; source: "file://" + Room.lightPath; visible: false }
    Canvas {
        id: base
        z: 1
        anchors.fill: parent
        onPaint: { let x = getContext("2d"); x.reset(); a.draw(a.pen(x, !a.ownPaint && !a.morning)); }
        layer.enabled: true
        layer.effect: ShaderEffect {
            property variant light: lightMap
            property vector4d intMul: Room.intMul
            property vector4d winAdd: Room.winAdd
            property real monitor: Room.monitor
            property variant day: dayMap
            property vector4d bright: Qt.vector4d(Room.bright, a.ownPaint ? 1 : a.morning ? 2 : 0, Room.vivid, 0)
            property real mode: Room.blue ? 1 : 0          // the blue room: its night is the art itself, the day brightens it (like dn-blue.frag)
            property vector4d place: Qt.vector4d((a.ax + 20) / 400, a.ay / 225, a.aw / 400, a.ah / 225)
            fragmentShader: Qt.resolvedUrl("room-milk2.frag.qsb")
        }
    }
    Item {                              // the clean wall, lit like the room (under the paper)
        anchors.fill: parent; visible: a.patch && Room.blue
        Image { width: a.aw * a.c; height: a.ah * a.c; smooth: false; source: parent.visible ? "file://" + Quickshell.env("HOME") + "/.config/cute/daynight/scenes/blue/clean.png" : ""
            sourceClipRect: Qt.rect(a.ax + 20, a.ay, a.aw, a.ah) }
        layer.enabled: visible
        layer.effect: ShaderEffect {
            property variant light: lightMap
            property vector4d intMul: Room.intMul
            property vector4d winAdd: Room.winAdd
            property real monitor: Room.monitor
            property variant day: dayMap
            property vector4d bright: Qt.vector4d(0, 0, 0, 0)
            property real mode: 1
            property vector4d place: Qt.vector4d((a.ax + 20) / 400, a.ay / 225, a.aw / 400, a.ah / 225)
            fragmentShader: Qt.resolvedUrl("room-milk2.frag.qsb")
        }
    }
    Canvas { id: lamps; z: 2; anchors.fill: parent; onPaint: { let x = getContext("2d"); x.reset(); a.glow(a.pen(x, false)); } }
    Connections { target: Room; function onSceneChanged() { a.redraw(); } }
    Connections { target: Spots; function onJChanged() { a.redraw(); } }      // the new room's spots (its paper colours) come in a moment later
}
