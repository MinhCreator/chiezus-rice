// The speed race of the network panel: your UFO against three friends with a known speed (Mbps), on a track that scrolls as fast as the
// internet is. Start lights, a download lap, an upload lap, then the podium. Everything stands still unless `on`.
import QtQuick

Item {
    id: r
    property string race: ""            // warm, down, up, done
    property real mbps: 0
    property real part: 0               // how much of this lap is done
    property var score: [0, 0, 0]       // down, up, delay
    property bool on: false
    property bool party: false
    property color hue: Cute.mint
    signal closed()
    readonly property bool going: race === "down" || race === "up"
    readonly property bool done: race === "done"
    readonly property var friends: [{ art: "cat", name: "cat", v: 200, body: Cute.butter, cart: Cute.mauve }, { art: "bunny", name: "bunny", v: 50, body: Cute.pink, cart: Cute.accent }, { art: "frog", name: "frog", v: 10, body: Cute.frog, cart: Cute.peach }]
    property real v: going ? mbps : 0
    Behavior on v { NumberAnimation { duration: 450; easing.type: Easing.OutQuad } }
    readonly property real pace: Math.min(1, Math.log10(1 + v) / 2.8)
    readonly property real ufoX: race === "warm" ? 64 : 130 + pace * 330
    property real run: 0                // how far we've flown, in pixels
    property int tick: 0
    Timer { running: r.on && (r.going || r.race === "warm" || r.done); repeat: true; interval: 33; onTriggered: { r.tick++; if (r.going) r.run += 5 + r.pace * 27; } }
    onRaceChanged: { if (race === "warm") { run = 0; shout.text = ""; } else if (race === "down") { Cute.sfx("yay", 0.6); shout.say("go go go!"); } else if (race === "up") shout.say("last lap!"); }
    clip: true

    component Racer: Item {             // a friend in a little rocket cart
        id: c
        property var who
        property bool moving: false
        property bool glad: true
        width: 84; height: 60
        Repeater { model: c.moving ? 3 : 0; Rectangle { required property int index; x: -8 - index * 8 - (r.tick + index) % 3 * 4; y: 42 + index % 2 * 4; width: 12 - index * 2; height: 8 - index * 2; color: index ? Cute.butter : Cute.peach } }
        Repeater { model: c.who.art === "bunny" ? [21, 48] : []; PixSprite { required property int modelData; art: "ear"; c: 3; body: Cute.pink; x: modelData; y: (r.tick % 8 < 4 ? -16 : -18) } }
        PixSprite { x: 12; y: c.moving && r.tick % 8 < 4 ? 2 : 0; art: c.who.art; c: 3; body: c.who.body; mood: c.glad ? "happy" : "awake"; look: 1 }
        PixBox { y: 34; width: 84; height: 22; radius: 8; u: 4; color: c.who.cart; line: Cute.crust }
        Rectangle { x: 68; y: 42; width: 8; height: 6; color: Cute.butter }
        Rectangle { x: 14; y: 42; width: 40; height: 4; color: "#ffffff"; opacity: 0.6 }
    }
    component Saucer: Item {
        width: 104; height: 68
        PixSprite { art: "ufo"; c: 4; body: Cute.mint; accent: Cute.butter; alive: r.on; mood: "happy"; look: 1
            CatHat { visible: r.party; kind: "party"; c: 4; ox: 3; oy: 1 } }
    }

    // ---- far away: planets drift past
    Repeater {
        model: 4
        Canvas {
            id: far
            required property int index
            readonly property color h: [Cute.mauve, Cute.peach, Cute.pink, Cute.mint][index]
            readonly property int n: [13, 9, 17, 11][index]
            visible: !r.done
            width: 76; height: 76; opacity: 0.38
            x: Math.round((((index * 230 + 60 - r.run * (0.10 + index * 0.03)) % 900 + 900) % 900 - 90) / 4) * 4; y: [30, 62, 14, 48][index]
            onHChanged: requestPaint(); Component.onCompleted: requestPaint()
            onPaint: { let g = getContext("2d"), R = n / 2; g.clearRect(0, 0, width, height);
                for (let y = 0; y < 19; y++) for (let x = 0; x < 19; x++) { let dx = x - 9, dy = y - 9, d = Math.hypot(dx, dy), t = (dx + dy * 1.3) / R, q = Math.hypot(dx / (R + 2.6), (dy + dx * 0.3) / 2.1), f = "";
                    if (d <= R) f = String(t < 0.35 ? (dy === 2 || dy === -3 ? Qt.darker(h, 1.2) : h) : Qt.darker(h, 1.4)); if (index % 2 && q > 0.78 && q < 1.12 && (d > R || dy + dx * 0.3 > 0)) f = String(Qt.lighter(h, 1.25));
                    if (f) { g.fillStyle = f; g.fillRect(x * 4, y * 4, 4, 4); } } }
        }
    }

    // ---- the crowd and the track
    Item {
        id: track
        visible: !r.done
        y: 148; width: parent.width; height: 272
        Item {                          // fans, jumping; they pass by with the track
            x: -Math.round(r.run % 192 / 4) * 4; y: -34
            Repeater { model: 20
                Item {
                    id: fan
                    required property int index
                    readonly property color h: [Cute.pink, Cute.butter, Cute.mauve, Cute.peach][index % 4]
                    readonly property bool up: (Math.floor(r.tick / 5) + index) % 3 === 0
                    x: index * 48; y: up ? -8 : 0
                    Rectangle { x: 4; width: 20; height: 16; color: Qt.tint(fan.h, Qt.alpha("#ffffff", 0.55)) } Rectangle { x: 8; y: 6; width: 4; height: 4; color: Cute.crust } Rectangle { x: 16; y: 6; width: 4; height: 4; color: Cute.crust }
                    Rectangle { y: 16; width: 28; height: 24; color: fan.h }
                    Rectangle { x: -4; y: fan.up ? 0 : 18; width: 4; height: 14; color: fan.h } Rectangle { x: 28; y: fan.up ? 0 : 18; width: 4; height: 14; color: fan.h }
                    Item { visible: fan.index % 4 === 1; x: 30; y: fan.up ? -20 : -2; Rectangle { width: 2; height: 24; color: "#ffffff" } Rectangle { x: 2; width: 18; height: 12; color: Cute.accent } Rectangle { x: 8; y: 4; width: 4; height: 4; color: "#ffffff" } }
                }
            }
        }
        Rectangle { width: parent.width; height: parent.height; color: Cute.isLight ? "#d9c8ff" : Qt.tint(Cute.shade, Qt.alpha("#27307a", 0.75)) }
        Repeater { model: 2; Item { required property int index; y: index ? 264 : 0; width: parent.width; height: 8; clip: true        // striped kerbs
            Rectangle { anchors.fill: parent; color: "#fff6fa" }
            Item { x: -Math.round(r.run % 64 / 4) * 4; Repeater { model: 13; Rectangle { required property int index; x: index * 64; width: 32; height: 8; color: Cute.accent } } } } }
        Repeater { model: 3; Item { required property int index; x: -Math.round(r.run % 96 / 4) * 4; y: 70 + index * 64
            Repeater { model: 9; Rectangle { required property int index; x: index * 96; width: 48; height: 4; color: Cute.isLight ? "#ffffff" : Cute.mauve; opacity: Cute.isLight ? 0.9 : 0.45 } } } }
        // the start line stays behind; the finish line comes in at the very end of the last lap
        Grid {
            columns: 3; y: 8
            x: r.race === "up" && r.part > 0.93 ? 640 - Math.round((r.part - 0.93) / 0.07 * 60) * 2 : 172 - Math.min(2000, r.run)
            visible: x > -40 && x < 720
            Repeater { model: 48; Rectangle { required property int index; width: 11; height: 16; color: (Math.floor(index / 3) + index % 3) % 2 ? "#fff6fa" : Cute.crust } }
        }
        Repeater {                      // speed lines
            model: r.going ? 14 : 0
            Rectangle {
                required property int index
                x: Math.round((((index * 137 - r.run * (1.3 + index % 3 * 0.35)) % 860 + 860) % 860 - 100) / 4) * 4; y: 16 + index * 18 % 244
                width: 12 + Math.round(r.pace * 20) * 4; height: 2; color: "#ffffff"; opacity: 0.12 + r.pace * 0.35
            }
        }
        Repeater {
            model: r.friends
            Racer {
                id: fr
                required property var modelData
                required property int index
                readonly property bool passed: r.going && r.v > modelData.v
                property bool was: false
                onPassedChanged: { if (passed && !was) { was = true; Cute.sfx("hop"); shout.say("you passed the " + modelData.name + "!"); } }
                Connections { target: r; function onRaceChanged() { fr.was = false; } }
                who: modelData; moving: r.going; glad: !passed
                property real at: r.going ? r.ufoX + (Math.log10(1 + modelData.v) - Math.log10(1 + r.v)) * 240 : 64
                Behavior on at { NumberAnimation { duration: 700; easing.type: Easing.OutCubic } }
                x: Math.round(Math.max(-140, Math.min(800, at)) / 4) * 4; y: [6, 134, 198][index]
                Text { x: 92; y: 38; text: fr.modelData.v; color: Cute.isLight ? Cute.text : "#fff6fa"; opacity: 0.8; font { family: Cute.font; pixelSize: 15 } }
            }
        }
        Item {                          // you, with a ribbon of light behind
            x: Math.round(me / 4) * 4; y: 66 + (r.tick % 16 < 8 ? 0 : 4)
            property real me: r.ufoX
            Behavior on me { NumberAnimation { duration: 500; easing.type: Easing.OutCubic } }
            Repeater {
                model: r.going ? 5 : 0
                Item { id: rib; required property int index; y: 26 + index * 6
                    Repeater { model: Math.min(14, 3 + Math.round(r.pace * 13)); Rectangle { required property int index; x: -index * 16 - 4; y: (Math.floor(r.tick / 3) + index) % 4 < 2 ? 0 : 4; width: 16; height: 6; opacity: 1 - index / 15; color: [Cute.accent, Cute.peach, Cute.butter, Cute.mint, Cute.mauve][rib.index] } } }
            }
            Saucer {}
        }
    }
    // ---- start lights
    Item {
        visible: r.race === "warm"
        x: 300; y: 172; width: 156; height: 60
        PixBox { anchors.fill: parent; radius: 14; u: 4; color: Cute.crust; line: "#fff6fa" }
        Repeater { model: 3; PixBox { required property int index; x: 16 + index * 44; y: 12; width: 36; height: 36; radius: 18; u: 4; color: index <= Math.floor(r.tick / 14) % 4 - 1 ? [Cute.accent, Cute.butter, Cute.mint][index] : Cute.surface1 } }
    }
    // ---- the numbers on top
    Item {
        visible: !r.done
        width: parent.width; height: 112
        Row { anchors.horizontalCenter: parent.horizontalCenter; y: 10; spacing: 10
            Text { id: big; text: r.race === "warm" ? "ready..." : r.v < 10 ? r.v.toFixed(1) : Math.round(r.v); color: "#ffffff"; style: Text.Outline; styleColor: Cute.isLight ? Cute.k("#c81956") : Cute.crust; font { family: Cute.font; pixelSize: 62 } }
            Text { visible: r.going; anchors.baseline: big.baseline; text: "Mbps"; color: Cute.isLight ? Cute.text : r.hue; font { family: Cute.font; pixelSize: 21 } }
        }
        Text { id: shout; anchors.horizontalCenter: parent.horizontalCenter; y: 76; color: Cute.isLight ? Cute.text : Cute.butter; font { family: Cute.font; pixelSize: 17 }
            function say(t) { text = t; } }
    }
    Item {                              // how far along: two laps, a tiny UFO, a flag
        visible: r.going
        x: 32; y: 20; width: 150; height: 40
        Repeater { model: 2; Item { required property int index; readonly property real f: index ? (r.race === "up" ? r.part : 0) : r.race === "up" ? 1 : r.part; y: index * 20
            Text { text: index ? "up" : "down"; color: Cute.isLight ? Cute.text : "#fff6fa"; font { family: Cute.font; pixelSize: 13 } }
            Repeater { model: 10; Rectangle { required property int index; x: 44 + index * 10; y: 4; width: 8; height: 8; color: index < Math.round(parent.f * 10) ? r.hue : Cute.isLight ? "#ffffff" : Qt.alpha("#ffffff", 0.18) } } } }
    }

    // ---- the podium
    Item {
        id: end
        visible: r.done
        anchors.fill: parent
        readonly property var order: r.friends.map(f => ({ me: false, f: f, v: f.v })).concat([{ me: true, f: null, v: r.score[0] }]).sort((a, b) => b.v - a.v)
        readonly property int place: order.findIndex(o => o.me)
        Row {
            anchors.horizontalCenter: parent.horizontalCenter; y: 18; spacing: 44
            Repeater {
                model: [["download", r.score[0], "Mbps", Cute.mint], ["upload", r.score[1], "Mbps", Cute.pink], ["delay", r.score[2], "ms", Cute.butter]]
                Column { required property var modelData
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData[0]; color: Cute.isLight ? Cute.text : "#fff6fa"; font { family: Cute.font; pixelSize: 15 } }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData[1] < 10 && modelData[2] !== "ms" ? modelData[1].toFixed(1) : Math.round(modelData[1]); color: Cute.isLight ? Qt.darker(modelData[3], 1.9) : modelData[3]; font { family: Cute.font; pixelSize: 41 } }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData[2]; color: Cute.isLight ? Cute.text : "#fff6fa"; opacity: 0.75; font { family: Cute.font; pixelSize: 13 } } }
            }
        }
        Text { anchors.horizontalCenter: parent.horizontalCenter; y: 116; color: Cute.isLight ? Cute.text : Cute.butter; font { family: Cute.font; pixelSize: 21 }
            text: ["you won! zooooom!", "second place, so fast!", "third place, nice!", "so close! good race"][end.place] }
        Repeater {                      // light behind the winner
            model: 3; Rectangle { required property int index; x: 356 - width / 2; y: 156; width: 260 - index * 72; height: 252; color: Cute.butter; opacity: Cute.isLight ? 0.3 : 0.07 } }
        Repeater {
            model: 3
            Item {
                id: st
                required property int index
                readonly property var o: end.order[index]
                readonly property int tall: [104, 72, 48][index]
                x: [276, 112, 440][index]; y: 408 - tall; width: 160; height: tall
                PixBox { anchors.fill: parent; anchors.bottomMargin: -20; radius: 10; u: 4; color: [Cute.butter, Cute.mauve, Cute.peach][st.index]; line: Cute.crust }
                Text { anchors.horizontalCenter: parent.horizontalCenter; y: 6; text: st.index + 1; color: Cute.crust; font { family: Cute.font; pixelSize: 31 } }
                readonly property int jump: st.o.me || st.index === 0 ? ([0, 4, 8, 12, 12, 8, 4, 0][Math.floor(r.tick / 2) % 8]) : 0
                Loader { active: end.visible; anchors.horizontalCenter: parent.horizontalCenter; y: (st.o.me ? -68 : -56) - st.jump; sourceComponent: st.o.me ? you : pal }
                Component { id: pal; Racer { who: st.o.f; glad: true } }
                Component { id: you; Saucer {} }
            }
        }
        Item { id: last; readonly property var o: end.order[3]; x: 612; y: 364      // the fourth one claps from the side
            Loader { active: end.visible; sourceComponent: last.o.me ? me4 : pal4 } Component { id: pal4; Racer { who: last.o.f; glad: true } } Component { id: me4; Saucer { scale: 0.75; transformOrigin: Item.TopLeft } } }
        Repeater {                      // confetti
            model: r.done ? 46 : 0
            Rectangle {
                required property int index
                readonly property real f: ((r.tick * (2.2 + index % 4 * 0.5) + index * 71) % 520) - 40
                x: Math.round(((index * 0.618 % 1) * 700 + Math.sin(f / 30 + index) * 10) / 4) * 4; y: Math.round(f / 4) * 4
                width: index % 3 ? 8 : 4; height: index % 3 ? 4 : 8; color: [Cute.accent, Cute.butter, Cute.mint, Cute.mauve, Cute.pink, Cute.peach][index % 6]
            }
        }
    }
    MouseArea { anchors.fill: parent; enabled: r.done; cursorShape: Qt.PointingHandCursor; onClicked: r.closed() }
}
