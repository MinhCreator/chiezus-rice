import QtQuick
import Quickshell.Services.Mpris
import qs

// The computer on the desk plays the song: a tiny music player window on its screen, painted into the room.
// Cover (a few pixels big), a dancing bar, the title sliding across, and how far along the song is.
// Nothing playing: the screen shows the wallpaper's own desktop again.
Art {
    id: r
    aw: 44; ah: 37; ax: 186; ay: 111
    readonly property var player: {
        let list = Mpris.players.values;
        for (let i = 0; i < list.length; i++) if (list[i].isPlaying) return list[i];
        return list.length > 0 ? list[0] : null;
    }
    readonly property bool has: !!player && (player.trackTitle || "") !== ""
    readonly property bool playing: has && player.isPlaying
    readonly property string words: {
        if (!has) return "";
        let t = fit(player.trackTitle, 999), a = fit(player.trackArtist || "", 999);
        return (t || "MUSIC") + (a ? "  " + a : "") + "   ";
    }
    property int slide: 0
    property int beat: 0
    opacity: has ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 400 } }
    onWordsChanged: { slide = 0; redraw(); }
    onPlayingChanged: redraw()
    Timer { interval: 220; repeat: true; running: r.has && !Sys.covered
        onTriggered: { if (r.playing) { r.slide = (r.slide + 1) % Math.max(1, r.wide(r.words) + 4); r.beat++; } if (r.player) r.player.positionChanged(); r.redraw(); } }

    // the screen in the picture leans a little (measured on the wallpaper): its corners, in this skin's art pixels
    readonly property var tl: [3, 3]
    readonly property var tr: [38, 2]
    readonly property var bl: [8, 36]
    readonly property int sheetW: 35          // the player is drawn flat on a W x H sheet, then laid onto the screen's shape
    readonly property int sheetH: 33
    property var cover: []               // 11 x 11 colours sampled from the album cover
    glow: g => {
        if (!has) return;
        let bg = "#151a3a", bar = "#b2606f", ink = "#c9b6d6", dim = "#5d5a86", desk = "#25308a";
        let buf = new Array(sheetW * sheetH).fill(desk);
        let put = (x, y, col, clip) => { if (x < 0 || y < 0 || x >= sheetW || y >= sheetH) return; if (clip && (x < clip[0] || x >= clip[1])) return; buf[y * sheetW + x] = col; };
        let box = (x, y, w, h, col) => { for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) put(x + i, y + j, col); };
        let text = (x, y, str, col, clip) => { for (let ch of str) { let f = font[ch] || font[" "]; for (let j = 0; j < f.length; j++) for (let i = 0; i < f[j].length; i++) if (f[j][i] === "#") put(x + i, y + j, col, clip); x += f[0].length + 1; } };
        // the player window
        box(1, 1, sheetW - 2, sheetH - 2, bg);
        box(1, 1, sheetW - 2, 3, bar);
        for (let i = 0; i < 3; i++) put(sheetW - 5 - i * 3, 2, "#e8c6cf");
        // cover
        if (cover.length === 121) { for (let j = 0; j < 11; j++) for (let i = 0; i < 11; i++) put(3 + i, 6 + j, cover[j * 11 + i]); }
        else { box(3, 6, 11, 11, dim); text(6, 9, "♪" in font ? "♪" : "M", ink); }
        // play / pause
        if (playing) { box(17, 7, 1, 4, ink); box(19, 7, 1, 4, ink); }
        else { box(17, 7, 1, 5, ink); box(18, 8, 1, 3, ink); box(19, 9, 1, 1, ink); }
        // a little dancing bar
        for (let i = 0; i < 4; i++) {
            let h = playing ? 1 + ((beat * (i + 3) + i * 5) % 5) : 1;
            box(21 + i * 2, 16 - h, 1, h, ["#b2606f", "#a98a58", "#57a08f", "#7a69ab"][i]);
        }
        // the title, sliding
        let clip = [3, sheetW - 3], tx = 3 - slide;
        text(tx, 20, words, ink, clip);
        if (wide(words) > sheetW - 6) text(tx + wide(words) + 4, 20, words, ink, clip);
        // how far along
        let len = player.length > 0 ? player.length : 0, p = len ? Math.min(1, player.position / len) : 0;
        box(3, 28, sheetW - 6, 1, dim); box(3, 28, Math.max(1, Math.round((sheetW - 6) * p)), 1, bar);
        // lay the sheet onto the leaning screen: every art pixel of the screen looks up its spot on the sheet
        let ax_ = (tr[0] - tl[0]) / sheetW, ay_ = (tr[1] - tl[1]) / sheetW, bx_ = (bl[0] - tl[0]) / sheetH, by_ = (bl[1] - tl[1]) / sheetH, det = ax_ * by_ - ay_ * bx_;
        for (let y = 0; y < ah; y++) for (let x = 0; x < aw; x++) {
            let dx = x + 0.5 - tl[0], dy = y + 0.5 - tl[1];
            let u = (dx * by_ - dy * bx_) / det, v = (ax_ * dy - ay_ * dx) / det;
            if (u < 0 || v < 0 || u >= sheetW || v >= sheetH) continue;
            g.dot(x, y, 1, 1, buf[Math.floor(v) * sheetW + Math.floor(u)]);
        }
    }
    // the cover, shrunk to 11 x 11 and read back as colours
    Canvas {
        id: shrink
        width: 11; height: 11; opacity: 0; renderStrategy: Canvas.Immediate
        readonly property string url: r.has ? (r.player.trackArtUrl || "") : ""
        onUrlChanged: { r.cover = []; if (url) loadImage(url); r.redraw(); }
        onImageLoaded: requestPaint()
        onPaint: {
            let c = getContext("2d"); c.reset();
            if (!url || !isImageLoaded(url)) return;
            c.drawImage(url, 0, 0, 11, 11);
            let d = c.getImageData(0, 0, 11, 11).data, out = [];
            for (let i = 0; i < 121; i++) out.push(Qt.rgba(d[i * 4] / 255, d[i * 4 + 1] / 255, d[i * 4 + 2] / 255, 1).toString());
            r.cover = out; r.redraw();
        }
    }
}
