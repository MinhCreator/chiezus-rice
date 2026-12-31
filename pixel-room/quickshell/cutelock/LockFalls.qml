import QtQuick

// What falls (or floats) in front of the room: snow, petals, leaves, stars, hearts, rain, bubbles, fireflies. Moves in chunky steps, like the art.
Item {
    id: f
    property string kind: "none"
    property bool on: true
    property int u: 4                       // one art pixel on this screen
    property int tick: 0
    readonly property bool rises: kind === "hearts" || kind === "bubbles"
    readonly property bool stays: kind === "stars" || kind === "fireflies"
    Timer { running: f.on && f.visible && f.kind !== "none"; repeat: true; interval: f.kind === "rain" ? 50 : 90; onTriggered: f.tick++ }
    clip: true
    Repeater {
        model: f.kind === "none" ? 0 : f.kind === "rain" ? 40 : 26
        Item {
            id: it
            required property int index
            readonly property real a: (index * 0.6180339) % 1
            readonly property real b: (index * 0.7548776) % 1
            readonly property real run: f.stays ? 0 : ((f.tick * (f.kind === "rain" ? 0.045 : 0.0035 + b * 0.004) + b) % 1)
            readonly property real sway: f.kind === "rain" ? -run * 18 : Math.sin(f.tick * 0.06 + index) * (f.kind === "fireflies" ? 9 : 5)
            readonly property real blink: Math.sin(f.tick * (0.1 + a * 0.08) + index * 2)
            x: Math.round((a * (f.width / f.u + 20) - 5) + sway) * f.u
            y: Math.round(f.stays ? b * f.height / f.u * (f.kind === "stars" ? 0.75 : 1) + (f.kind === "fireflies" ? Math.cos(f.tick * 0.045 + index * 3) * 7 : 0) : (f.rises ? 1 - run : run) * (f.height / f.u + 16) - 8) * f.u
            opacity: f.stays ? Math.max(0, blink) : f.rises ? Math.min(1, (1 - run) * 2) : f.kind === "rain" ? 0.55 : 0.95
            component Dot: Rectangle { property int px: 0; property int py: 0; property int w: 1; property int h: 1; x: px * f.u; y: py * f.u; width: w * f.u; height: h * f.u }
            Dot { visible: f.kind === "snow"; w: 1 + it.index % 2; h: w; color: "#ffffff" }
            Dot { visible: f.kind === "rain"; h: 4; color: "#a9d8ff" }
            Item { visible: f.kind === "petals" || f.kind === "leaves"
                readonly property var ink: f.kind === "petals" ? ["#ffc3da", "#ff9ec4", "#ffe3ee"] : ["#ffb38a", "#ffd98a", "#e88a6a"]
                Dot { w: (f.tick + it.index * 5) % 16 < 8 ? 2 : 1; h: 2; color: parent.ink[it.index % 3] }
                Dot { px: (f.tick + it.index * 5) % 16 < 8 ? 2 : 1; py: 1; color: Qt.darker(parent.ink[it.index % 3], 1.15) } }
            Item { visible: f.kind === "stars"
                Dot { px: -1; w: 3; color: "#ffe9a8" } Dot { py: -1; h: 3; color: "#ffe9a8" } Dot { color: "#ffffff" } }
            Item { visible: f.kind === "fireflies"
                Dot { px: -1; py: -1; w: 3; h: 3; color: Qt.alpha("#ffe08a", 0.25) } Dot { color: "#fff3b0" } }
            Item { visible: f.kind === "hearts"
                readonly property color ink: ["#ff8fb1", "#ffc3da", "#d7a6ff"][it.index % 3]
                Dot { w: 2; h: 2; color: parent.ink } Dot { px: 3; w: 2; h: 2; color: parent.ink } Dot { py: 1; w: 5; h: 2; color: parent.ink } Dot { px: 1; py: 3; w: 3; color: parent.ink } Dot { px: 2; py: 4; color: parent.ink } }
            Item { visible: f.kind === "bubbles"
                Dot { px: 1; w: 3; color: "#cfeeff" } Dot { px: 1; py: 4; w: 3; color: "#cfeeff" } Dot { py: 1; h: 3; color: "#cfeeff" } Dot { px: 4; py: 1; h: 3; color: "#cfeeff" } Dot { px: 1; py: 1; color: "#ffffff" } }
        }
    }
}
