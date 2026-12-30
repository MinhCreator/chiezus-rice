pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Ready-made colour palettes (welcome + workshop colours page). Each one is a turn of the whole palette around
// the colour wheel, put on with cute-colors (so it changes kitty, gtk, qt, the panels...). Picked so light mode
// never turns beige or brown: no yellows, no oranges past peach.
Singleton {
    id: p
    // in a room with its own colours the turns start from its blue, so the names still tell the truth; the first one is the room itself
    readonly property var list: !state.room ? home : [{ name: "room", hue: 0 }].concat(home.map(h => ({ name: h.name, hue: (h.hue + 128) % 360 })))
    readonly property var home: [
        { name: "strawberry", hue: 0 }, { name: "berry", hue: 335 }, { name: "peach", hue: 20 },
        { name: "mint", hue: 150 }, { name: "sky", hue: 195 }, { name: "lavender", hue: 255 }, { name: "lilac", hue: 285 }
    ]
    property var state: ({})            // ~/.config/cute/modes/custom.json: the turn each mode has now
    FileView { path: Quickshell.env("HOME") + "/.config/cute/modes/custom.json"; watchChanges: true; printErrors: false; onFileChanged: reload()
        onLoaded: try { p.state = JSON.parse(text()); } catch (e) {} }
    function slot(light) { return (light ? "light" : "dark") + (p.state.room ? "@" + p.state.room : ""); }      // each room keeps its own turn
    function now(light) { let m = p.state[slot(light)]; return m ? (m.hue || 0) : 0; }
    function turned(c, h) { let x = Qt.color(c); if (!h || x.hslSaturation <= 0) return x; return Qt.hsla((x.hslHue + h / 360 + 1) % 1, x.hslSaturation, x.hslLightness, 1); }
    // preview: today's colours turned from where they are now to the preset
    // (in a room only the room's own colour turns, the candy accents stay: the chip shows that colour)
    function accent(pr, light) { if (state.room) return turned("#86baff", pr.hue); return turned(Cute.accent, pr.hue - now(light)); }
    function base(pr, light) { return turned(Cute.base, pr.hue - now(light)); }
    function isOn(pr, light) { let m = p.state[slot(light)]; return now(light) === pr.hue && !(m && m.keys && Object.keys(m.keys).length); }
    function use(pr) { Quickshell.execDetached(["cute-colors", "apply", JSON.stringify({ hue: pr.hue, keys: {} })]); }
}
