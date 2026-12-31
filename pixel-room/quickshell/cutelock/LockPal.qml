import QtQuick
import "LockLook.js" as Look

// The friend on the lock screen, with a hat if it wants one. 0,0 = the top left of its body (ears and hats stick out above).
Item {
    id: p
    property var look: Look.clean({})
    property int c: 4
    property string mood: "awake"
    property int eyes: 0
    property bool alive: false
    property bool up: false                 // in the air: the bunny's ears swing
    readonly property var at: Look.friends[look.who] || Look.friends.bunny
    readonly property color tint: Look.tint(look.whoColour, Cute)
    readonly property int peek: at.peek * c
    visible: look.who !== "nobody"
    width: body.width; height: body.height
    PixSprite { visible: p.look.who === "bunny"; x: 3 * p.c; y: -9 * p.c; art: "ear"; c: p.c; body: p.tint; rotation: p.up ? -9 : 0; transformOrigin: Item.Bottom }
    PixSprite { visible: p.look.who === "bunny"; x: 12 * p.c; y: -9 * p.c; art: "ear"; c: p.c; body: p.tint; rotation: p.up ? 9 : 0; transformOrigin: Item.Bottom }
    PixSprite { id: body; art: p.look.who === "nobody" ? "" : p.look.who; c: p.c; body: p.tint; alive: p.alive; look: p.eyes; mood: p.mood }
    Canvas {
        id: hat
        readonly property var rows: Look.hats[p.look.wear] || []
        readonly property string key: [p.look.wear, p.c].join()
        onKeyChanged: requestPaint()
        renderStrategy: Canvas.Immediate
        width: rows.length ? rows[0].length * p.c : 0; height: rows.length * p.c
        x: Math.round(p.at.hat[0] - (rows.length ? rows[0].length : 0) / 2) * p.c; y: (p.at.hat[1] - rows.length + 1) * p.c - (p.up ? p.c : 0)
        onPaint: { let g = getContext("2d"); g.reset(); for (let y = 0; y < rows.length; y++) for (let x = 0; x < rows[y].length; x++) { let i = Look.hatInk[rows[y][x]]; if (i) { g.fillStyle = i; g.fillRect(x * p.c, y * p.c, p.c, p.c); } } }
    }
}
