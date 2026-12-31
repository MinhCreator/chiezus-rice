pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Colours for the lock face: my palette (~/.config/cute/colors.json), so light/dark carries over.
Singleton {
    // the font picked in super + , → look → fonts (~/.config/cute/fonts.json); empty = the pixel fonts
    property var fontPick: ({})
    FileView { path: Quickshell.env("HOME") + "/.config/cute/fonts.json"; watchChanges: true; printErrors: false; onFileChanged: reload()
        onLoaded: try { fontPick = JSON.parse(text()) || {}; } catch (e) { fontPick = {}; }
        onLoadFailed: fontPick = {} }

    id: me
    readonly property var usual: ({ base: "#482a37", crust: "#36202a", surface0: "#5a3445", surface1: "#6b3f52", text: "#ffe6ef", subtext0: "#e8c3d2", red: "#ff7aa2", pink: "#ff9ec4", mauve: "#d7a6ff", peach: "#ffb38a", yellow: "#ffe08a" })
    readonly property var c: { let o = usual; try { let j = JSON.parse(palette.text()); if (j.home) j = j.home; if (j.base) o = Object.assign({}, usual, j); } catch (e) {} return o; }      // read right away, so nothing is ever drawn in the wrong colours
    readonly property color base: c.base
    readonly property bool light: Qt.color(c.base).hslLightness > 0.5       // light mode's colours are deep (made for white paper): on the lock they stay candy
    readonly property color crust: light ? "#4a2436" : c.crust
    readonly property color surface0: c.surface0
    readonly property color surface1: c.surface1
    readonly property color text: c.text
    readonly property color subtext: c.subtext0
    readonly property color accent: light ? "#ff6fa0" : c.red
    readonly property color pink: light ? "#ffb8d6" : c.pink
    readonly property color mauve: light ? "#cdb0ff" : c.mauve
    readonly property color peach: light ? "#ffbf9a" : c.peach
    readonly property color butter: light ? "#ffe39a" : c.yellow
    readonly property string font: fontPick.pixel || "Pixelon"
    FileView { id: palette; path: Quickshell.env("HOME") + "/.config/cute/colors.json"; printErrors: false; watchChanges: true; blockLoading: true; onFileChanged: reload() }
}
