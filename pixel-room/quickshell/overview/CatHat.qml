// What the DJ cat wears, drawn on the cat's own pixels (put it inside the cat's PixSprite): "phones" by day, "nightcap" late, "party" at New Year.
import QtQuick

Canvas {
    id: h
    property string kind: "phones"
    property int c: 4
    property color tint: Cute.mauve
    readonly property int padX: 3       // room around the cat's 20 x 14 dots
    readonly property int padY: 7
    property int ox: 0                  // moved over for heads that aren't the cat's (in dots)
    property int oy: 0
    x: (ox - padX) * c; y: (oy - padY) * c; width: 26 * c; height: 22 * c
    renderStrategy: Canvas.Immediate
    readonly property string key: [kind, c, tint, Cute.crust, Cute.accent, Cute.butter, Cute.mint, Cute.pink].join()
    onKeyChanged: requestPaint()
    onPaint: {
        let g = getContext("2d"), ink = String(Cute.crust); g.reset();
        let b = (x, y, w, t, col) => { g.fillStyle = String(col); g.fillRect((x + padX) * c, (y + padY) * c, w * c, t * c); };
        if (kind === "phones") {
            b(5, -1, 10, 1, ink); b(4, 0, 12, 1, tint); b(5, 1, 10, 1, ink);         // the band over the head
            for (let x of [-1, 18]) { b(x, 4, 3, 7, ink); b(x + (x < 0 ? 0 : 1), 5, 2, 5, tint); b(x + (x < 0 ? 0 : 2), 6, 1, 2, "#ffffff"); }      // cups
            b(0, 2, 1, 2, ink); b(19, 2, 1, 2, ink);
        } else if (kind === "party") {
            let rows = [[8, 4], [8, 4], [7, 6], [7, 6], [6, 8], [6, 8]], cols = [Cute.accent, Cute.butter, Cute.mint];
            rows.forEach((r, i) => { b(r[0] - 1, i - 4, r[1] + 2, 1, ink); b(r[0], i - 4, r[1], 1, cols[(i >> 1) % 3]); });
            b(5, 2, 10, 1, ink); b(8, -6, 4, 2, "#ffffff"); b(9, -7, 2, 1, "#ffffff");       // pompom
        } else if (kind === "nightcap") {
            let rows = [[8, 7], [7, 10], [6, 11], [5, 10]];
            rows.forEach((r, i) => { b(r[0] - 1, i - 3, r[1] + 2, 1, ink); b(r[0], i - 3, r[1], 1, i % 2 ? Qt.lighter(tint, 1.1) : tint); });
            b(7, -4, 8, 1, ink); b(16, -1, 3, 4, ink); b(16, -1, 2, 2, tint); b(16, 2, 3, 3, "#ffffff");      // the floppy end, with its pompom
            b(4, 1, 12, 2, "#fff6fa"); b(4, 3, 12, 1, ink);
        }
    }
}
