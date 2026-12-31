import QtQuick

// The little laptop in the workshop (mouse & keys → gestures): paw beans swipe on its trackpad and its screen acts out what that does.
Canvas {
    id: p
    property int fingers: 3
    property string way: "left"         // left right up down tap
    property string act: "none"         // the scene (Gestures.js)
    property bool live: false
    property int t: 0                   // 0-23: swipe, show, rest
    readonly property int c: 4
    width: 66 * c; height: 58 * c
    renderStrategy: Canvas.Immediate
    onWayChanged: again()
    onActChanged: again()
    onFingersChanged: again()
    function again() { t = 0; requestPaint(); }
    Timer { running: p.live; repeat: true; interval: 90; onTriggered: { p.t = (p.t + 1) % 24; p.requestPaint(); } }
    readonly property string look: [Cute.pink, Cute.accent, Cute.isLight].join()
    onLookChanged: requestPaint()
    onPaint: {
        let g = getContext("2d"), L = Cute.isLight, ink = String(Cute.k("#3a1f2b"));
        g.clearRect(0, 0, width, height);
        let B = (x, y, w, h, k) => { if (w <= 0 || h <= 0) return; g.fillStyle = String(k); g.fillRect(Math.round(x) * c, Math.round(y) * c, Math.round(w) * c, Math.round(h) * c); };
        let R = (x, y, w, h, k) => { B(x + 1, y, w - 2, h, k); B(x, y + 1, w, h - 2, k); };          // round corners
        let H = (x, y, k) => { B(x, y, 2, 2, k); B(x + 3, y, 2, 2, k); B(x, y + 1, 5, 2, k); B(x + 1, y + 3, 3, 1, k); B(x + 2, y + 4, 1, 1, k); };
        let pink = Cute.pink, mint = Cute.mint, butter = Cute.butter, mauve = Cute.mauve, peach = Cute.peach, white = "#fff6fa", hot = Cute.accent;
        // the screen, with a little sky and hills
        let sky = Cute.k(L ? "#ffd3e6" : "#6a3f86"), far_ = Cute.k(L ? "#ffb3d3" : "#8a4f9c"), near_ = Cute.k(L ? "#f58fbd" : "#b565a8");
        R(5, 0, 56, 34, ink); R(7, 2, 52, 30, sky);
        g.save(); g.beginPath(); g.rect(8 * c, 3 * c, 50 * c, 28 * c); g.clip();
        for (let i = 0; i < 7; i++) if ((i + (t >> 2)) % 4) B(11 + i * 13 % 47, 5 + i * 5 % 11, 1, 1, white);
        for (let x = 8; x < 58; x++) { let a = 5 + Math.round(Math.sin(x / 6) * 2), b = 3 + Math.round(Math.sin(x / 4 + 2) * 1.6); B(x, 31 - a, 1, a, far_); B(x, 31 - b, 1, b, near_); }
        let go = Math.max(0, Math.min(1, (t - 5) / 6)), k = go * go * (3 - 2 * go), out = t > 20 ? (t - 20) / 4 : 0;
        let win = (x, y, w, h, col) => { R(x, y, w, h, ink); B(x + 1, y + 1, w - 2, 3, col); B(x + 1, y + 4, w - 2, h - 5, white); if (w > 7) { B(x + 2, y + 2, 1, 1, ink); B(x + 4, y + 2, 1, 1, ink); } };
        let note = (x, y, col) => { B(x + 2, y, 1, 7, col); B(x + 3, y, 4, 2, col); B(x + 6, y, 1, 6, col); B(x, y + 6, 3, 2, col); B(x + 4, y + 5, 3, 2, col); };
        let moon = (x, y) => ["...####.....", ".####.......", ".###........", "####........", "####........", "####........", "#####.......", "#####......#", ".######..###", ".##########.", "..########..", "....####...."].forEach((r, i) => { for (let q = 0; q < 12; q++) if (r[q] === "#") B(x + q, y + i, 1, 1, butter); });
        let s = act;
        if (s === "slide-" || s === "slide+") { let d = s === "slide-" ? -1 : 1, x = Math.round(d * 50 * k); win(20 + x, 8, 26, 17, pink); win(20 + x - d * 50, 8, 26, 17, mint); H(30 + x - d * 50, 16, hot); }
        else if (s === "grid") { [[pink, 11, 5], [mint, 34, 5], [butter, 11, 19], [mauve, 34, 19]].forEach((q, i) => { let z = Math.max(0, Math.min(1, k * 2 - i * 0.25)); win(q[1] + 10 * (1 - z), q[2] + 5 * (1 - z), 20 * z, 11 * z, q[0]); }); }
        else if (s === "island") { let w = 12 + 24 * k, h = 4 + 15 * k; R(33 - w / 2, 4, w, h, ink); R(34 - w / 2, 5, w - 2, h - 2, pink); if (k > 0.8) { B(24, 8, 5, 4, white); B(31, 8, 5, 4, butter); B(38, 8, 4, 4, mint); B(24, 14, 18, 2, hot); } }
        else if (s === "panel") { let y = Math.round(-22 + 26 * k); R(18, y, 30, 21, ink); R(19, y + 1, 28, 19, white); B(21, y + 3, 11, 3, pink); H(39, y + 3, hot); for (let i = 0; i < 8; i++) B(21 + i % 4 * 6, y + 9 + (i >> 2) * 5, 4, 3, [mint, butter, mauve, peach][(i * 3 + (i >> 2)) % 4]); }
        else if (s === "search") { let w = Math.round(32 * k); R(33 - w / 2, 7, w, 6, ink); R(34 - w / 2, 8, w - 2, 4, white); if (k > 0.9) { B(20, 9, Math.min(12, (t - 10) * 2), 2, hot); [pink, mint, butter, mauve].forEach((q, i) => { if (t > 11 + i) R(18 + i * 8, 17, 6, 6, q); }); } }
        else if (s === "strip") [pink, mint, butter, mauve].forEach((q, i) => { let y = 31 - Math.round(18 * Math.max(0, Math.min(1, k * 1.6 - i * 0.2))); R(10 + i * 12, y, 10, 12, ink); R(11 + i * 12, y + 1, 8, 10, q); });
        else if (s === "note") { let y = Math.round(-18 + 25 * k); B(25, y, 16, 16, butter); B(37, y + 12, 4, 4, peach); for (let i = 0; i < 3; i++) B(27, y + 3 + i * 3, Math.max(0, Math.min(11 - i * 2, (t - 11 - i) * 3)), 1, ink); }
        else if (s === "window") win(33 - 17 * k, 16 - 11 * k, 34 * k, 21 * k, mauve);
        else if (s === "drop") { let h = Math.round(17 * k); B(10, 3, 46, h, ink); if (k > 0.9) { B(13, 7, 2, 1, mint); B(16, 7, Math.min(16, (t - 10) * 2), 1, white); if (t % 4 < 2) B(13, 11, 2, 2, pink); } }
        else if (s.startsWith("song")) { let d = s === "song+" ? 1 : s === "song-" ? -1 : 0, x = Math.round(-d * 40 * k), hop = t % 6 < 3 ? 1 : 0; note(30 + x, 11 - hop, white); if (d) note(30 + x + d * 40, 11 - hop, butter); else for (let i = 0; i < 6; i++) B(16 + i * 6, 27 - (k * (3 + (i * 5 + t) % 5)), 4, k * (3 + (i * 5 + t) % 5), [pink, mint, butter][i % 3]); }
        else if (s.startsWith("bars")) { let n = s === "bars+" ? 2 + Math.round(6 * k) : 8 - Math.round(6 * k); for (let i = 0; i < 8; i++) { let h = 3 + i * 2; B(14 + i * 5, 25 - h, 4, h, i < n ? [mint, mint, butter, butter, peach, peach, pink, hot][i] : Qt.alpha(ink, 0.35)); } }
        else if (s.startsWith("sun")) { let q = s === "sun+" ? k : 1 - k; g.globalAlpha = 0.45 * (1 - q); B(8, 3, 50, 28, "#1c0f2a"); g.globalAlpha = 1; let r = 4 + Math.round(2 * q); R(33 - r, 15 - r, r * 2, r * 2, butter); if (q > 0.4) { let o = r + 2 + t % 2; B(32, 15 - o - 2, 2, 2, butter); B(32, 15 + o, 2, 2, butter); B(33 - o - 2, 14, 2, 2, butter); B(33 + o, 14, 2, 2, butter); } B(30, 14, 1, 2, ink); B(35, 14, 1, 2, ink); }
        else if (s === "close") { let z = 1 - k; if (z > 0.1) win(33 - 14 * z, 16 - 9 * z, 28 * z, 18 * z, pink); else if (t < 18) [[24, 9], [40, 10], [27, 21], [38, 20]].forEach((q, i) => B(q[0] + (i % 2 ? 1 : -1) * (t - 11), q[1], 2, 2, [butter, mint, pink, white][i])); }
        else if (s === "grow") win(22 - 14 * k, 9 - 6 * k, 22 + 28 * k, 14 + 14 * k, mint);
        else if (s === "float") { win(10, 5, 46, 24, mauve); win(22, 11 - Math.round(3 * k) + (k === 1 && t % 8 < 4 ? 1 : 0), 22, 14, pink); }
        else if (s === "flash") { win(16, 7, 34, 20, mint); H(30, 16, hot); if (t > 6 && t < 10) { g.globalAlpha = (10 - t) / 3; B(8, 3, 50, 28, "#ffffff"); g.globalAlpha = 1; } if (t > 10) { [[13, 5, 1, 1], [52, 5, -1, 1], [13, 28, 1, -1], [52, 28, -1, -1]].forEach(q => { B(Math.min(q[0], q[0] + q[2] * 4), q[1], 5, 1, butter); B(q[0], Math.min(q[1], q[1] + q[3] * 4), 1, 5, butter); }); } }
        else if (s === "moon") { let y = Math.round(28 - 21 * k); moon(27, y); for (let i = 0; i < 3; i++) if (t > 11 + i * 3) { B(41 + i * 4, 15 - i * 4, 3, 1, white); B(42 + i * 4, 16 - i * 4, 1, 1, white); B(41 + i * 4, 17 - i * 4, 3, 1, white); } }
        else if (s === "theme") { let w = Math.round(50 * k); B(8, 3, w, 28, Cute.k(L ? "#6a3f86" : "#ffd3e6")); if (L ? k > 0.5 : k < 0.5) moon(28, 10); else R(28, 11, 10, 10, butter); }
        else if (s === "lock") { let u = Math.round(4 * (1 - k)); B(28, 7 - u, 2, 8, white); B(36, 7 - u, 2, 8, white); B(29, 6 - u, 8, 2, white); R(25, 13, 16, 12, pink); H(31, 16, hot); }
        else { B(27, 14, 4, 1, white); B(35, 14, 4, 1, white); B(32, 18, 2, 1, white); if (t > 8) B(42, 10, 3, 1, white); if (t > 14) B(46, 6, 3, 1, white); }          // nothing: it naps
        g.restore();
        B(29, 34, 8, 1, ink);
        // the bottom half, with the trackpad
        let body = Cute.k(L ? "#ffc2dc" : "#d98fc0"); R(0, 35, 66, 23, ink); R(1, 36, 64, 21, body);
        for (let i = 0; i < 14; i++) B(5 + i * 4, 38, 3, 1, Qt.alpha(ink, 0.35));
        R(13, 41, 40, 15, ink); R(14, 42, 38, 13, white);
        // paw beans: down, slide, up again
        let m = Math.max(0, Math.min(1, (t - 2) / 7)), e = m * m * (3 - 2 * m), dx = 0, dy = 0, tap_ = way === "tap", down = tap_ ? t >= 4 && t < 8 : t >= 1 && t < 12;
        if (way === "left") dx = 8 - 16 * e; if (way === "right") dx = -8 + 16 * e; if (way === "up") dy = 3 - 6 * e; if (way === "down") dy = -3 + 6 * e;
        let fade = t < 13 ? 1 : t < 16 ? 0.5 : 0, w0 = fingers * 5 - 1, x0 = 33 - Math.floor(w0 / 2);
        if (tap_) fade = t < 13 ? 1 : 0.5;
        for (let i = 0; i < fingers; i++) {
            let x = x0 + i * 5 + dx, y = 46 + dy + (i === 0 || i === fingers - 1 ? 1 : 0) - (down ? 0 : 1);
            if (down && !tap_) for (let q = 1; q < 4; q++) { g.globalAlpha = 0.28 - q * 0.07; R(x + (way === "left" ? q * 2 : way === "right" ? -q * 2 : 0), y + (way === "up" ? q : way === "down" ? -q : 0), 4, 4, hot); }
            g.globalAlpha = fade; R(x, y, 4, 4, down ? hot : pink); B(x + 1, y + 1, 1, 1, white); g.globalAlpha = 1;
        }
        if (tap_ && t >= 5 && t < 11) { let r = (t - 4) * 2; g.globalAlpha = (11 - t) / 6; B(x0 - r, 48, 2, 2, hot); B(x0 + w0 + r - 2, 48, 2, 2, hot); g.globalAlpha = 1; }
    }
}
