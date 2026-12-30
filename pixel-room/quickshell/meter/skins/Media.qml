import QtQuick
import Quickshell.Services.Mpris
import Quickshell
import Quickshell.Io
import qs

// The computer on the desk plays the song: a tiny music player window on its screen, painted into the room.
// Cover (a few pixels big), a dancing bar, the title sliding across, and how far along the song is.
// Nothing playing: the screen shows the wallpaper's own desktop again.
Art {
    id: r
    // where it is in each room: the pink room's computer, or the little laptop on the blue room's desk (corners measured on it)
    readonly property var spot: Room.blue
        ? { ax: 265, ay: 137, aw: 20, ah: 11, tl: [1, 1], tr: [18.5, 1.7], br: [18.5, 9.5], bl: [1, 9.3], w: 17, h: 8, cn: 6 }
        : { ax: 186, ay: 111, aw: 44, ah: 37, tl: [1, 3], tr: [37.5, 2], br: [43, 33], bl: [8, 36], w: 35, h: 33, cn: 12, fill: 28, titleY: 18, barY: 25, top: 2,
            bg: "#333c8f", title: "#666f96", ink: "#c4c8ec", dim: "#4a52a0", pink: "#d77a9c", well: "#2b3280", dots: ["#c64f5a", "#9aa0c4", "#9aa0c4"], eq: ["#c64f5a", "#d0913a", "#3fae4f", "#4483a0", "#7a69ab", "#d77a9c"] }
    aw: spot.aw; ah: spot.ah; ax: spot.ax; ay: spot.ay
    onSpotChanged: { shrink.requestPaint(); redraw(); }
    readonly property var player: {
        let list = Mpris.players.values;
        for (let i = 0; i < list.length; i++) if (list[i].isPlaying) return list[i];
        return list.length > 0 ? list[0] : null;
    }
    readonly property bool test: Sys.mediaTest !== ""
    readonly property bool has: test || !!player && (player.trackTitle || "") !== ""
    readonly property bool playing: test || has && player.isPlaying
    readonly property string words: {
        if (!has) return "";
        if (test) return "SOFT PINK SONG  MASAKI   ";
        let t = name(player.trackTitle), a = name(player.trackArtist || "");
        return (t || "MUSIC") + (a ? "  " + a : "") + "   ";
    }
    // Japanese titles and artists: these tiny letters have no kana, so they're written in romaji (the lyrics' own helper)
    property var latin: ({})
    function name(s) { let f = fit(s, 999); return f.length >= 3 ? f : fit(latin[s] || "", 999) || f; }
    readonly property string asked: has && !test ? JSON.stringify([player.trackTitle || "", player.trackArtist || ""]) : ""
    onAskedChanged: if (/[\u3040-\u30ff\u4e00-\u9fff]/.test(asked)) romaji.ask()
    Process {
        id: romaji
        property string want: ""
        function ask() { if (running) return; want = r.asked; command = [Quickshell.env("HOME") + "/.config/quickshell/.venv/bin/python", Quickshell.env("HOME") + "/.config/quickshell/overview/lyrics.py", "--romaji"].concat(JSON.parse(want)); running = true; }
        stdout: StdioCollector { onStreamFinished: { try { let o = JSON.parse(romaji.want), l = JSON.parse(text), m = {}; o.forEach((x, i) => m[x] = l[i]); r.latin = m; } catch (e) {} } }
        onExited: if (r.asked && r.asked !== want) Qt.callLater(ask)          // the song changed meanwhile
    }
    property int slide: 0
    click: Room.blue ? (() => Sys.panel("music")) : null
    property int beat: 0
    opacity: has ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 400 } }
    onWordsChanged: { slide = 0; redraw(); }
    onPlayingChanged: redraw()
    Timer { interval: 220; repeat: true; running: r.has && (!Sys.covered || r.test)
        onTriggered: { if (r.playing) { r.slide = (r.slide + 1) % Math.max(1, r.wide(r.words) + 4); if (!Sys.calm) r.beat++; } if (r.player && !r.test) r.player.positionChanged(); r.redraw(); } }

    // the screen in the picture leans a little (measured on the wallpaper): its corners, in this skin's art pixels
    // measured on the wallpaper's own blue screen: its four corners, in this skin's art pixels (the bottom leans more than the top)
    readonly property var tl: spot.tl
    readonly property var tr: spot.tr
    readonly property var br: spot.br
    readonly property var bl: spot.bl
    // the sheet (0..1, 0..1) laid onto that four-cornered shape: a true perspective map and its way back
    readonly property var warp: {
        let [x0, y0] = tl, [x1, y1] = tr, [x2, y2] = br, [x3, y3] = bl;
        let dx1 = x1 - x2, dx2 = x3 - x2, dx3 = x0 - x1 + x2 - x3, dy1 = y1 - y2, dy2 = y3 - y2, dy3 = y0 - y1 + y2 - y3;
        let den = dx1 * dy2 - dx2 * dy1, g = (dx3 * dy2 - dx2 * dy3) / den, h = (dx1 * dy3 - dx3 * dy1) / den;
        let a = x1 - x0 + g * x1, b = x3 - x0 + h * x3, c = x0, d = y1 - y0 + g * y1, e = y3 - y0 + h * y3, f = y0;
        return { a, b, c, d, e, f, g, h,
            A: e - f * h, B: c * h - b, C: b * f - c * e, D: f * g - d, E: a - c * g, F: c * d - a * f, G: d * h - e * g, H: b * g - a * h, I: a * e - b * d };
    }
    readonly property int sheetW: spot.w          // the player is drawn flat on a W x H sheet, then laid onto the screen's shape
    readonly property int sheetH: spot.h
    property var cover: []               // 12 x 12 colours sampled from the album cover
    readonly property int cn: spot.cn
    // the player fills the whole screen like a music app, in the screen's own colours (the desktop blue, the lavender taskbar)
    // so it looks like part of the picture; the wallpaper's own taskbar stays at the bottom
    glow: g => {
        if (!has) return;
        if (Room.blue) {                                // the laptop: cover, a dancing bar, how far along (no room for words)
            let sh = sheet(spot.w, spot.h), bg = "#8ecdf8", n = cn;
            sh.box(0, 0, sh.W, sh.H, bg);
            sh.box(0, 0, sh.W, 1, "#cbefff");
            if (cover.length === n * n) { for (let j = 0; j < n; j++) for (let i = 0; i < n; i++) sh.put(1 + i, 1 + j, cover[j * n + i]); }
            else sh.box(1, 1, n, n, "#5d93d8");
            let eq = ["#ff6fae", "#3d6fd0", "#ff6fae", "#3d6fd0", "#ff6fae"];
            for (let i = 0; i < 5; i++) { let h = playing ? 1 + ((beat * (i + 3) + i * 5) % 5) : 1; sh.box(8 + i * 2, 6 - h, 1, h, eq[i]); }
            let len = !test && player.length > 0 ? player.length : 0, p = test ? 0.4 : len ? Math.min(1, player.position / len) : 0;
            sh.box(8, 7, 9, 1, "#5d93d8"); sh.box(8, 7, Math.max(1, Math.round(9 * p)), 1, "#ff6fae");
            lay(g, quad(tl, tr, br, bl), sh);
            if (test) Qt.callLater(() => r.grabToImage(res => res.saveToFile(Quickshell.env("XDG_RUNTIME_DIR") + "/meter-media-test.png")));
            return;
        }
        let S = spot, bg = S.bg, title = S.title, ink = S.ink, dim = S.dim, pink = S.pink, well = S.well;
        let buf = new Array(sheetW * sheetH).fill(null);        // null: the wallpaper shows through
        let put = (x, y, col) => { if (x >= 0 && y >= 0 && x < sheetW && y < sheetH) buf[y * sheetW + x] = col; };
        let box = (x, y, w, h, col) => { for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) put(x + i, y + j, col); };
        box(0, 0, sheetW, S.fill, bg);
        box(0, 0, sheetW, S.top, title);
        for (let i = 0; i < 3; i++) put(sheetW - 3 - i * 2, 0, S.dots[i]);
        // cover, sitting in a darker well
        let cx = 3, cy = 4;
        box(cx - 1, cy - 1, cn + 2, cn + 2, well);
        if (cover.length === cn * cn) { for (let j = 0; j < cn; j++) for (let i = 0; i < cn; i++) put(cx + i, cy + j, cover[j * cn + i]); }
        else { box(cx, cy, cn, cn, dim); box(cx + Math.floor(cn / 2), cy + 2, 1, cn - 5, ink); box(cx + Math.floor(cn / 2) - 2, cy + cn - 4, 2, 2, ink); }
        // then a dancing bar
        let px = cx + cn + 4, py = cy + 1, nb = 6, tall = 6;
        for (let i = 0; i < nb; i++) {
            let h = playing ? 1 + ((beat * (i + 3) + i * 5) % tall) : 1;
            box(px + 4 + i * 2, cy + cn - h, 1, h, S.eq[i]);
        }
        // how far along
        let len = !test && player.length > 0 ? player.length : 0, p = test ? 0.4 : len ? Math.min(1, player.position / len) : 0;
        box(3, S.barY, sheetW - 6, 1, dim); box(3, S.barY, Math.max(1, Math.round((sheetW - 6) * p)), 1, pink);
        // lay the sheet onto the screen: every art pixel of the screen looks up its spot on the sheet
        let m = warp;
        for (let y = 0; y < ah; y++) for (let x = 0; x < aw; x++) {
            let px_ = x + 0.5, py_ = y + 0.5, w = m.G * px_ + m.H * py_ + m.I;
            let u = (m.A * px_ + m.B * py_ + m.C) / w * sheetW, v = (m.D * px_ + m.E * py_ + m.F) / w * sheetH;
            if (u < 0 || v < 0 || u >= sheetW || v >= sheetH) continue;
            let col = buf[Math.floor(v) * sheetW + Math.floor(u)];
            if (col) g.dot(x, y, 1, 1, col);
        }
        // the title slides along, each letter kept whole (bending the tiny letters breaks them); it only follows the screen
        let at = (u, v) => { let s_ = u / sheetW, t_ = v / sheetH, w = m.g * s_ + m.h * t_ + 1; return [Math.round((m.a * s_ + m.b * t_ + m.c) / w), Math.round((m.d * s_ + m.e * t_ + m.f) / w)]; };
        let c0 = 3, c1 = sheetW - c0, ty = S.titleY;
        let write = x => { for (let ch of words) { let f = font[ch] || font[" "], o = at(x, ty);
            for (let j = 0; j < f.length; j++) for (let i = 0; i < f[j].length; i++) if (f[j][i] === "#" && x + i >= c0 && x + i < c1) g.dot(o[0] + i, o[1] + j, 1, 1, ink);
            x += f[0].length + 1; } };
        // play / pause, kept whole like the letters
        let ink2 = ink, icon = playing ? ["#.#", "#.#", "#.#", "#.#"] : ["#..", "##.", "###", "##.", "#.."], io = at(px, py);
        for (let j = 0; j < icon.length; j++) for (let i = 0; i < 3; i++) if (icon[j][i] === "#") g.dot(io[0] + i, io[1] + j, 1, 1, ink);
        write(c0 - slide);
        if (wide(words) > c1 - c0) write(c0 - slide + wide(words) + 4);
        if (test) Qt.callLater(() => r.grabToImage(res => res.saveToFile(Quickshell.env("XDG_RUNTIME_DIR") + "/meter-media-test.png")));
    }
    // the cover, shrunk to 12 x 12, a few shades per colour and a touch of the screen's blue, read back as colours
    Canvas {
        id: shrink
        width: r.cn; height: r.cn; opacity: 0; renderStrategy: Canvas.Immediate
        readonly property string url: r.test ? "file://" + Sys.mediaTest : r.has ? (r.player.trackArtUrl || "") : ""
        onUrlChanged: { r.cover = []; if (url) { if (isImageLoaded(url)) requestPaint(); else loadImage(url); } r.redraw(); }      // a cover seen before is already loaded: just read it again
        onImageLoaded: requestPaint()
        onPaint: {
            let c = getContext("2d"); c.reset();
            if (!url || !isImageLoaded(url)) return;
            c.drawImage(url, 0, 0, r.cn, r.cn);
            let d = c.getImageData(0, 0, r.cn, r.cn).data, out = [], q = v => Math.round(v / 255 * 5) / 5;
            for (let i = 0; i < r.cn * r.cn; i++) out.push(String(Qt.tint(Qt.rgba(q(d[i * 4]) * 0.9, q(d[i * 4 + 1]) * 0.9, q(d[i * 4 + 2]) * 0.9, 1), Qt.alpha("#333c8f", 0.18))));
            r.cover = out; r.redraw();
        }
    }
}
