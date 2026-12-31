import QtQuick
import "LockLook.js" as Look

// The big time (and date) on the lock screen, in pixels as big as the art's. Its middle sits at 0,0; `u` = screen pixels per art pixel.
Item {
    id: c
    property var look: Look.clean({})
    property real u: 4
    readonly property real wide: (look.clockStyle === "cards" ? 64 : 57) * look.clockSize
    readonly property real high: (look.clockDate || !look.clock24 ? 28 : 19) * look.clockSize
    Canvas {
        id: g_
        readonly property int k: Math.max(1, Math.round(c.u * c.look.clockSize))
        width: 97 * k; height: 34 * k
        scale: c.look.clockSize / k; transformOrigin: Item.TopLeft
        x: -48 * c.look.clockSize; y: -16 * c.look.clockSize
        renderStrategy: Canvas.Immediate
        readonly property string t: { let h = DateTime.now.getHours(), m = DateTime.now.getMinutes(); if (!c.look.clock24) h = h % 12 || 12; return (c.look.clock24 ? String(h).padStart(2, "0") : String(h).padStart(2, " ")) + String(m).padStart(2, "0"); }
        readonly property string d: [c.look.clockDate ? DateTime.now.toLocaleDateString(Qt.locale("en_US"), "ddd d MMM").toUpperCase() : "", c.look.clock24 ? "" : DateTime.now.getHours() < 12 ? "AM" : "PM"].filter(x => x).join(" ")
        readonly property string fill: Look.tint(c.look.clockColour, Cute)
        readonly property string dark: c.look.clockColour === "cream" ? "#1f3f78" : String(Cute.crust)
        readonly property string key: [t, d, k, fill, dark, c.look.clockStyle].join()
        onKeyChanged: requestPaint()
        function box(g, x, y, w, h, col) { g.fillStyle = String(col); g.fillRect(x * k, y * k, w * k, h * k); }
        function wideOf(s) { let w = 0; for (let ch of s) w += (Look.font[ch] || Look.font[" "])[0].length + 1; return w - 1; }
        function word(g, x, y, s, col) { for (let ch of s) { let f = Look.font[ch] || Look.font[" "]; for (let j = 0; j < 5; j++) for (let i = 0; i < f[j].length; i++) if (f[j][i] === "#") box(g, x + i, y + j, 1, 1, col); x += f[0].length + 1; } }
        // 3 x 5 digits with 3 px strokes, and their outer corners nibbled off
        function digit(g, x, y, ch, col) {
            if (ch === " ") return;
            let X = [0, 3, 7, 10], Y = [0, 3, 7, 10, 14, 17], f = Look.font[ch], on = (i, j) => j >= 0 && j < 5 && i >= 0 && i < 3 && f[j][i] === "#";
            for (let j = 0; j < 5; j++) for (let i = 0; i < 3; i++) {
                if (!on(i, j)) continue;
                for (let py = Y[j]; py < Y[j + 1]; py++) for (let px = X[i]; px < X[i + 1]; px++) {
                    let lft = px === X[i] && !on(i - 1, j), r = px === X[i + 1] - 1 && !on(i + 1, j), tp = py === Y[j] && !on(i, j - 1), b = py === Y[j + 1] - 1 && !on(i, j + 1);
                    if (!((lft || r) && (tp || b))) box(g, x + px, y + py, 1, 1, col);
                }
            }
        }
        function all(g, ox, oy, col, digits, date) {
            if (digits) { for (let i = 0; i < 4; i++) digit(g, xs[i] + ox, 3 + oy, t[i], col); for (let y of [7, 13]) box(g, 46 + ox, y + oy, 3, 3, col); }
            if (date && d) word(g, Math.round((97 - wideOf(d)) / 2) + ox, 24 + oy, d, col);
        }
        readonly property var xs: c.look.clockStyle === "cards" ? [17, 31, 54, 68] : [21, 33, 52, 64]
        readonly property var around: [[-1, 0], [1, 0], [0, -1], [0, 1], [1, 1], [-1, -1], [1, -1], [-1, 1]]
        onPaint: {
            let g = getContext("2d"), s = c.look.clockStyle; g.reset();
            if (s === "shadow") { all(g, 2, 2, Qt.alpha(dark, 0.75), true, false); all(g, 1, 1, Qt.alpha(dark, 0.75), false, true); all(g, 0, 0, fill, true, true); }
            else if (s === "neon") {            // a glowing tube around dark digits
                for (let r of [3, 2]) for (let [x, y] of around) { g.globalAlpha = r === 3 ? 0.05 : 0.09; all(g, x * r, y * r, fill, true, false); }
                g.globalAlpha = 1;
                for (let [x, y] of around) { all(g, x, y, fill, true, false); all(g, x, y, dark, false, true); }
                all(g, 0, 0, dark, true, false); all(g, 0, 0, fill, false, true);
            }
            else if (s === "cards") {           // flip cards
                for (let x of xs.map(v => v - 1)) { box(g, x, 2, 12, 19, dark); box(g, x + 1, 1, 10, 21, dark); box(g, x + 1, 2, 10, 9, Qt.lighter(dark, 1.35)); }
                for (let [x, y] of around) { all(g, x, y, dark, false, true); for (let yy of [7, 13]) box(g, 46 + x, yy + y, 3, 3, dark); }
                all(g, 0, 0, fill, true, true);
                for (let x of xs.map(v => v - 1)) box(g, x, 11, 12, 1, dark);
            }
            else { for (let [x, y] of around) all(g, x, y, dark, true, true); all(g, 0, 0, fill, true, true); }      // an outline all around: reads on a pale day sky and at night
        }
    }
}
