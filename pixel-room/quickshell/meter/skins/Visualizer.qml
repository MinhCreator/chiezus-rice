import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import qs

// The speaker next to the desk clock: its front lights up with the music, and goes dark when it's quiet.
// The audio side follows Serpantinum: it wakes when a music player is playing OR any app is making sound.
Art {
    id: root
    aw: Room.blue ? 68 : 15; ah: Room.blue ? 42 : 9; ax: Room.blue ? 252 : 137; ay: Room.blue ? 104 : 154          // blue room: the hexagon lamps on the wall
    // the lamps' pixels (made by ~/.config/cute/daynight/scenes/blue/build.py)
    property var hexes: []
    property var hexCol: ({})
    FileView { path: Quickshell.env("HOME") + "/.config/cute/daynight/scenes/blue/spots.json"; printErrors: false
        onLoaded: { try { let j = JSON.parse(text()); root.hexes = j.hexes; root.hexCol = j.colours; } catch (e) {} } }

    readonly property int count: 8
    passThrough: Room.blue

    property var levels: []
    function zeros() { let a = []; for (let i = 0; i < root.count; i++) a.push(0); return a; }

    // ---- "is audio playing", the Serpantinum way ----
    readonly property bool mprisPlaying: {
        let list = Mpris.players.values;
        for (let i = 0; i < list.length; i++) if (list[i].isPlaying) return true;
        return false;
    }
    PwObjectTracker { objects: Pipewire.nodes.values.filter(n => n.isStream && n.audio) }
    readonly property bool streamPlaying: {
        let ns = Pipewire.nodes.values;
        for (let i = 0; i < ns.length; i++) {
            let n = ns[i];
            if (!n || !n.isStream || !n.audio) continue;
            let p = n.properties || {};
            if (p["media.class"] !== "Stream/Output/Audio") continue;
            if (p["application.id"] === "org.PulseAudio.pavucontrol") continue;
            if (String(p["application.name"] || "").toLowerCase().indexOf("quickshell") >= 0) continue;
            if (p["pulse.corked"] === "true" || p["pulse.corked"] === true) continue;
            if (n.audio.muted || n.audio.volume <= 0.001) continue;
            return true;
        }
        return false;
    }
    readonly property bool playing: mprisPlaying || streamPlaying

    // short decay after playback stops
    property bool decaying: false
    onPlayingChanged: { if (playing) { decaying = false; decay.stop(); } else { decaying = true; decay.restart(); } }
    Timer { id: decay; interval: 1200; onTriggered: root.decaying = false }

    readonly property bool active: (playing || decaying) && !Sys.covered && !Sys.calm
    Binding { target: Sys; property: "hearing"; value: root.active }
    onActiveChanged: if (!active) { root.levels = root.zeros(); Sys.bass = 0; }
    Component.onCompleted: root.levels = root.zeros()

    // fade away completely when nothing is playing
    opacity: (playing || decaying) ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 600; easing.type: Easing.InOutQuad } }

    Process {
        id: proc
        running: root.active
        // cava, like the music panel and the top bar (its settings: ../cava-speaker.conf, the bar count filled in here)
        // on battery cava runs at 30 frames a second instead of 60
        command: ["sh", "-c", "f=${XDG_RUNTIME_DIR:-/tmp}/cava-speaker-" + root.count + ".conf; sed -e 's/^bars = BARS/bars = " + root.count + "/' -e 's/^framerate = .*/framerate = " + (Sys.onBattery ? 30 : 60) + "/' \"$1\" > \"$f\" && exec cava -p \"$f\"", "sh", Qt.resolvedUrl("../cava-speaker.conf").toString().replace("file://", "")]
        onCommandChanged: if (running) { running = false; Qt.callLater(() => proc.running = Qt.binding(() => root.active)); }
        stdout: SplitParser {
            onRead: line => {
                let v = line.split(";").filter(x => x !== "").map(x => Math.min(1, Number(x) / 100 * 1.5));     // a little louder, like the old helper
                if (v.length === root.count) root.levels = v;
            }
        }
    }

    onLevelsChanged: { redraw(); Sys.bass = active ? Math.min(1, ((levels[0] || 0) + (levels[1] || 0)) / 2) : 0; }
    glow: g => {
        if (Room.blue) {                                // each lamp brightens with its part of the music (never darker than the lamp in the picture)
            hexes.forEach((h, i) => {
                let v = Math.min(1, levels[Math.floor(i * count / Math.max(1, hexes.length))] || 0);
                for (let p of h) {
                    let o = hexCol[p[0] + "," + p[1]] || "#6fb8f0";
                    if (v > 0.15) g.dot(p[0] - 272, p[1] - 104, 1, 1, mix(o, "#e6f8ff", (v - 0.15) / 0.85 * 0.8));        // only ever brighter than the lamp itself
                }
            });
            return;
        }
        for (let i = 0; i < count; i++) {
            let n = Math.max(1, Math.round(Math.min(1, levels[i] || 0) * ah));
            for (let y = 0; y < n; y++) g.box(i * 2, ah - 1 - y, 1, 1, y > 6 ? "#a98a58" : y > 3 ? "#7a69ab" : "#b2606f");
        }
    }
}
