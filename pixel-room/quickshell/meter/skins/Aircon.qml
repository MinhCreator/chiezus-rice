import QtQuick
import Quickshell
import Quickshell.Io
import qs

// The aircon's little display shows the real temperature outside (cute-weather's ~/.cache/cute/weather.json),
// in its own tiny slanted digits. No weather yet: it keeps the 25° it came with.
Art {
    id: r
    readonly property var box: Spots.j.airBox || [264, 36, 20, 12]          // x, y, w, h in the room picture
    aw: box[2]; ah: box[3]; ax: box[0] - 20; ay: box[1]
    ownPaint: true; roomOnly: true; rooms: ["blue", "pink"]
    property int temp: -99
    onTempChanged: redraw()
    readonly property bool sunUp: Room.elev > 0
    onSunUpChanged: redraw()
    readonly property bool lit2: Room.vivid > 0.5         // light mode's brighter room: a brighter display
    onLit2Changed: redraw()
    FileView { path: Quickshell.env("HOME") + "/.cache/cute/weather.json"; watchChanges: true; printErrors: false
        onFileChanged: reload(); onLoaded: { try { let t = Math.round(parseFloat(JSON.parse(text()).current_temp)); r.temp = isNaN(t) ? -99 : t; } catch (e) {} } }
    Connections { target: Spots; function onJChanged() { r.redraw(); } }
    readonly property var digits: ({
        "0": ["###", "#.#", "#.#", "###"], "1": [".#.", "##.", ".#.", "###"], "2": ["##.", "..#", ".#.", "###"], "3": ["##.", ".##", "..#", "##."],
        "4": ["#.#", "#.#", "###", "..#"], "5": ["###", "##.", "..#", "##."], "6": [".##", "#..", "###", "###"], "7": ["###", "..#", ".#.", ".#."],
        "8": ["###", "###", "#.#", "###"], "9": ["###", "###", "..#", "##."], "C": ["###", "#..", "#..", "###"], "-": ["...", "###", "...", "..."] })
    draw: g => {                                        // wipe the painted 25° off the display
        if (temp === -99) return;
        let p = Spots.j.airPlain || {};
        for (let k in p) { let [x, y] = k.split(",").map(Number); g.dot(x - box[0], y - box[1], 1, 1, p[k]); }
    }
    glow: g => {                                        // the new number on a flat sheet, tilted (airStep per digit) to follow the display's slant like the old 25°
        if (temp === -99) return;
        let at = Spots.j.airText || [268, 41], step = Spots.j.airStep ?? -1, gap = Spots.j.airGap ?? 4, t = String(Math.max(-9, Math.min(99, temp))), x = at[0] - box[0], y = at[1] - box[1], inks = Spots.j.airInk || ["#3cb2f2", "#3a6fd0"], ink = r.lit2 ? "#b8efff" : day ? "#2f6fe0" : Room.elev > 0 ? inks[0] : inks[1];      // brighter by day, like the painted one
        let sh = sheet(t.length * gap + 6, 6), end = t.length * gap, up = step / gap;
        Array.from(t).forEach((ch, i) => sh.map(i * gap, 0, (Spots.j.airTall ? font : digits)[ch] || digits["-"], ink));      // airTall: 5 px high digits, easier to read
        sh.put(end, 0, ink);                       // the little degree dot
        if (Spots.j.airUnit) sh.map(end + 2, 1, digits[Spots.j.airUnit], ink);      // then a C, like the painted one
        y -= 1.5 * up;                             // (the slant turns round the middle of the first digit)
        lay(g, quad([x, y], [x + sh.W, y + sh.W * up], [x + sh.W, y + sh.W * up + sh.H], [x, y + sh.H]), sh, 4);
    }
}
