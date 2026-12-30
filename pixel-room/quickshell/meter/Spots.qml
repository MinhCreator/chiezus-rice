pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Spots in the room that's showing (scenes/<room>/spots.json, made by blue/build.py and pink/build-spots.py): which wallpaper pixels are the lamp,
// the LEDs, the cat, the plant... and their colours. Plus things several room pieces want to know: idle, music, its colour.
Singleton {
    id: s
    property var j: ({})
    function col(x, y, or) { return (j.colours || {})[x + "," + y] || or; }
    FileView { path: Quickshell.env("HOME") + "/.config/cute/daynight/scenes/" + (Room.scene || "blue") + "/spots.json"; watchChanges: true; printErrors: false
        onFileChanged: reload(); onPathChanged: s.j = ({}); onLoaded: { try { s.j = JSON.parse(text()); } catch (e) {} } }
}
