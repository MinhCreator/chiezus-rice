// Equalizer page of the music panel: a mixing desk. On top a little screen where your sound is a row of hills and an animal hops along
// to the music (each preset has its own), ten faders with hearts that glide in a wave, and the presets as cassettes on a shelf.
// The sound itself is my own ~/.local/bin/cute-eq (PipeWire filter-chain); `beat`, `levels` and `go` come from the music panel.
import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: q
    property color tint: Cute.mauve
    property bool go: false             // music is playing and you can see this page
    property int beat: 0                // goes up by one on every beat
    property bool calm: false
    property var levels: null           // ten loudnesses 0..1, or null
    signal back()                       // the "lyrics" button: show the lyrics again
    property var eq: ({})
    property int held: 0                // column being dragged
    property bool quick: false          // moved by hand: straight there, no wave
    property var b: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
    readonly property string script: Quickshell.env("HOME") + "/.local/bin/cute-eq"
    readonly property var names: ["31", "63", "125", "250", "500", "1k", "2k", "4k", "8k", "16k"]
    readonly property var hues: [Cute.accent, Cute.accent, Cute.pink, Cute.pink, Cute.mauve, Cute.mauve, Cute.mint, Cute.mint, Cute.butter, Cute.peach]
    readonly property var tapes: [      // name, colour of the cassette, who lives on the hills, its colour
        ["Flat", Cute.mauve, "penguin", "#7d8fe0"], ["Bass", "#9fc4ff", "whale", "#8fc0ff"], ["Treble", Cute.mint, "chick", "#fbd45f"], ["Vocal", Cute.pink, "frog", "#8fd9a0"],
        ["Pop", Cute.butter, "bunny", "#ffb3cd"], ["Rock", Cute.accent, "hedgehog", "#e0a07a"], ["Jazz", Cute.peach, "owl", "#b99cf0"], ["Classic", Cute.frog, "axo", "#ffa9c6"]]
    readonly property var tape: tapes.find(t => t[0] === eq.preset) || ["Custom", tint, "cat", "#fbe0a8"]
    function run(cmd) { Quickshell.execDetached(["bash", "-c", cmd, "eq", script]); }
    function set(i, v) { v = Math.max(-12, Math.min(12, Math.round(v))); if (b[i] === v) return; let was = Math.round((b[i] + 12) / 3), l = b.slice(); l[i] = v; quick = true; b = l; quick = false; let to = Math.round((v + 12) / 3); if (to !== was) Cute.sfx("e" + to); }      // higher = a higher note
    function save() { run(b.map((v, i) => 'bash "$1" set_band ' + (i + 1) + " " + v).join("; ") + '; bash "$1" apply'); }
    function preset(n) { run('bash "$1" preset ' + n); }
    onVisibleChanged: if (visible) { for (let i = 0; i < 10; i++) cols.itemAt(i).rise(); pet.come(); tune.restart(); } else tune.stop()
    onBChanged: if (visible && !quick) tune.restart()
    Timer { id: tune; interval: 80; onTriggered: Cute.sfx("eq-" + q.tape[0].toLowerCase()) }      // the hearts' little run (sounds/make.py), just after the click

    FileView {
        id: state
        path: Quickshell.env("CUTE_EQ_FILE") || Quickshell.env("HOME") + "/.config/cute/eq.json"
        watchChanges: true; printErrors: false
        onFileChanged: reload()
        onLoaded: try { let j = JSON.parse(text()); q.eq = j; if (!q.held && !j.pending && !later.running) { let l = q.names.map((n, i) => Number(j["b" + (i + 1)]) || 0); if (l.join() !== q.b.join()) q.b = l; } } catch (e) {}
        onLoadFailed: q.run('bash "$1" get')
    }

    PixBox { anchors.fill: parent; radius: 20; color: Qt.tint(Cute.base, Qt.alpha(Cute.surface0, 0.45)) }
    Text { x: 22; y: 14; text: "equalizer"; color: Cute.text; font { family: Cute.font; pixelSize: 21 } }
    CuteChip { id: toLyrics; anchors { right: parent.right; rightMargin: 16 } y: 12; text: "lyrics"; tint: q.tint; onTapped: q.back() }
    Text { anchors { right: toLyrics.left; rightMargin: 14 } y: 18; text: q.eq.preset === "Custom" ? "my own" : (q.eq.preset || "").toLowerCase(); color: q.tint; font { family: Cute.font; pixelSize: 17 } }

    // ---- the little screen: the hills are your sound
    PixBox { x: 14; y: 46; width: 376; height: 104; radius: 12; u: 4; color: Cute.isLight ? Cute.rim : Cute.crust }
    Item {
        id: sky
        x: 20; y: 52; width: 364; height: 92; clip: true
        readonly property color hue: q.tape[1]
        property color hi: Cute.isLight ? Cute.candy(hue, 0.42) : Qt.tint(Qt.tint(Cute.shade, Qt.alpha("#1f2a5a", 0.55)), Qt.alpha(hue, 0.1))
        property color low: Cute.isLight ? Cute.candy(hue, 0.16) : Qt.tint(Qt.tint(Cute.base, Qt.alpha("#5a4a9a", 0.6)), Qt.alpha(hue, 0.22))
        Behavior on hi { ColorAnimation { duration: 500 } } Behavior on low { ColorAnimation { duration: 500 } }
        Repeater { model: 6; Rectangle { required property int index; y: index * 16; width: 364; height: 16; color: Qt.tint(sky.hi, Qt.alpha(sky.low, index / 5)) } }
        Repeater { model: Cute.isLight ? 0 : 14; Rectangle { required property int index; x: Math.round(((index * 0.618 + 0.05) % 1) * 90) * 4; y: 4 + index * 5 % 11 * 4; width: index % 4 ? 2 : 4; height: width; color: "#fff6fa"; opacity: (index + q.beat) % 3 ? 0.75 : 0.25 } }
        Repeater { model: Cute.isLight ? 2 : 0; PixSprite { required property int index; art: "cloud"; c: 2; body: "#ffffff"; accent: "#ffffff"; x: 60 + index * 190 + q.beat % 8 * 2; y: 4 + index * 6; opacity: 0.9 } }
        PixSprite { x: 324; y: 8; art: Cute.isLight ? "sun" : "moon"; c: Cute.isLight ? 2 : 3; body: Cute.isLight ? "#ffcf5c" : "#fff0c2"; accent: Cute.isLight ? "#ffcf5c" : "#fff0c2" }

        PixSprite {                     // who lives here: ducks behind the hills when the tape changes, and the next one pops up
            id: pet
            property string who: "penguin"
            property color coat: "#7d8fe0"
            property int step: 24       // where on the hills, in cells of 4
            property int way: 1
            property int hop: 0
            property real duck: 1       // 1 = hidden behind the hills
            property int ground: 40
            art: who; body: coat; accent: who === "chick" || who === "penguin" ? "#ff9f5c" : "#ff8fb1"; c: 2; alive: q.go; mood: pop.running ? "happy" : "awake"
            x: step * 4 - Math.round(width / 4) * 2; y: 92 - ground - height + 4 - hop + Math.round(duck * 30) * 2
            function come() { swap.restart(); }
            function seat() { ground = hills.at(step) * 4; }
            Connections { target: q; function onTapeChanged() { if (q.visible && q.tape[2] !== pet.who) swap.restart(); } function onBeatChanged() { if (q.go) pet.skip(); } }
            function skip() { if (swap.running) return; if (step > 80) way = -1; else if (step < 10) way = 1; step += way * (q.calm ? 1 : 2); seat(); hop = q.calm ? 2 : 8; fall.restart(); }
            Timer { id: fall; interval: 120; onTriggered: pet.hop = 0 }
            SequentialAnimation {
                id: swap
                NumberAnimation { target: pet; property: "duck"; to: 1; duration: pet.duck < 1 ? 180 : 0; easing.type: Easing.InQuad }
                ScriptAction { script: { pet.who = q.tape[2]; pet.coat = q.tape[3]; } }
                PauseAnimation { duration: 260 }
                ScriptAction { script: Cute.sfx("hop", 0.6) }
                NumberAnimation { target: pet; property: "duck"; to: 0; duration: 380; easing.type: Easing.OutBack; easing.overshoot: 2.6 }
                ScriptAction { script: pop.restart() }
            }
            Timer { id: pop; interval: 900 }
        }
        Canvas {
            id: hills
            anchors.fill: parent; renderStrategy: Canvas.Immediate
            property var h: []          // 91 heights in cells of 4
            property string was: ""
            function at(i) { return h[Math.max(0, Math.min(90, i))] ?? 10; }
            function look() {           // smooth hills through the ten faders, a little higher where the music is loud
                if (!q.visible) return;
                let p = [], l = []; for (let i = 0; i < 10; i++) { let c = cols.itemAt(i); p.push((c ? c.f : 0) + (q.go && !q.calm && q.levels ? (q.levels[i] || 0) * 3.5 : 0)); }
                for (let i = 0; i <= 90; i++) { let t = Math.max(0, Math.min(8.999, i / 9 - 0.5)), k = Math.floor(t), s = (1 - Math.cos((t - k) * Math.PI)) / 2; l.push(Math.max(1, Math.round(3 + (p[k] + (p[k + 1] - p[k]) * s + 12) / 24 * 12))); }
                let key = l.join(); if (key === was) return; was = key; h = l; pet.seat(); requestPaint();
            }
            readonly property string paints: [Cute.isLight, Cute.base].concat(q.hues).join(); onPaintsChanged: requestPaint()
            Connections { target: q; function onLevelsChanged() { hills.look(); } function onGoChanged() { hills.look(); } }
            onPaint: {
                let g = getContext("2d"), L = Cute.isLight; g.clearRect(0, 0, width, height);
                for (let i = 0; i <= 90; i++) {
                    let c = q.hues[Math.min(9, Math.floor(i / 9.1))], n = h[i], y = 92 - n * 4;
                    g.fillStyle = String(L ? Cute.candy(c, 0.62) : Qt.darker(c, 1.16)); g.fillRect(i * 4, y, 4, n * 4);
                    g.fillStyle = String(L ? Cute.candy(c, 0.85) : c); g.fillRect(i * 4, y, 4, 4); if ((i * 7) % 5 === 0) g.fillRect(i * 4, y + 4, 4, 4);
                    if ((i * 11) % 17 === 0 && n > 3) { g.fillStyle = "#fff6fa"; g.fillRect(i * 4, y + 12, 4, 4); }       // little flowers
                }
            }
        }
    }

    // ---- the desk with ten faders
    PixBox { x: 10; y: 154; width: 384; height: 194; radius: 12; u: 4; color: Cute.isLight ? Cute.candy(q.tint, 0.2) : Qt.tint(Cute.shade, Qt.alpha(Cute.mauve, 0.1)) }
    Row {
        x: 17; y: 161
        Repeater {
            id: cols
            model: 10
            Item {
                id: col
                required property int index
                readonly property int v: q.b[index]
                property real f: -12                                // where the heart is right now, on its way to v
                readonly property int n: Math.round(Math.max(-12, Math.min(12, f)))
                readonly property int loud: q.go && q.levels ? Math.round((q.levels[index] || 0) * 24) : 0
                readonly property color hue: q.hues[index]
                width: 37; height: 184
                onVChanged: if (q.quick) { glide.stop(); near.restart(); } else if (q.visible) glide.restart()
                onFChanged: hills.look()
                function rise() { near.stop(); f = -12; glide.restart(); }
                NumberAnimation { id: near; target: col; property: "f"; to: col.v; duration: 90 }
                SequentialAnimation {
                    id: glide
                    PauseAnimation { duration: 40 + col.index * 38 }
                    NumberAnimation { target: col; property: "f"; to: col.v; duration: 480; easing.type: Easing.OutBack; easing.overshoot: 1.8 }
                    ScriptAction { script: twinkle.restart() }
                }
                Repeater {
                    model: 25           // +12 at the top, -12 at the bottom
                    Rectangle {
                        required property int index
                        readonly property int at: 12 - index
                        readonly property bool lit: at > 0 ? at <= col.n : at < 0 && at >= col.n
                        x: 9; y: index * 6; width: 19; height: 4
                        color: lit ? col.hue : at === 0 ? Cute.overlay0 : 24 - index < col.loud ? Qt.alpha(col.hue, Cute.isLight ? 0.4 : 0.3) : Cute.isLight ? Qt.alpha("#ffffff", cm.containsMouse ? 1 : 0.8) : Qt.alpha(Cute.wash, cm.containsMouse ? 0.12 : 0.07)
                    }
                }
                Item {                  // the handle: a cap with a heart on it
                    y: Math.round((12 - Math.max(-12, Math.min(12, col.f))) * 3) * 2 + 2; x: 18
                    Rectangle { x: -14; y: -1; width: 29; height: 6; color: Qt.alpha(Cute.crust, 0.35) }
                    Rectangle { x: -14; y: -3; width: 29; height: 6; color: "#fff6fa" }
                    PixSprite { art: "heart"; c: q.held === col.index + 1 ? 4 : cm.containsMouse ? 3 : 2; body: col.hue; accent: col.hue; x: -Math.floor(width / 2); y: -Math.floor(height / 2) }
                    PixSprite { visible: twinkle.running; art: "sparkle"; c: 1; body: Cute.butter; accent: Cute.butter; x: 8; y: -14 }
                    Timer { id: twinkle; interval: 280 }
                }
                Text { anchors.horizontalCenter: parent.horizontalCenter; y: 151; text: q.names[col.index]; color: Cute.isLight ? Cute.text : Cute.subtext; font { family: Cute.font; pixelSize: 15 } }
                Text { anchors.horizontalCenter: parent.horizontalCenter; y: 167; text: (col.n > 0 ? "+" : "") + col.n; color: !col.n ? Qt.alpha(Cute.subtext, 0.6) : Cute.isLight ? Qt.darker(col.hue, 1.25) : col.hue; font { family: Cute.font; pixelSize: 15 } }
                MouseArea {
                    id: cm
                    width: parent.width; height: 151; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; preventStealing: true
                    function at(y) { return 12 - Math.floor(y / 6); }
                    onPressed: e => { q.held = col.index + 1; q.set(col.index, at(e.y)); }
                    onPositionChanged: e => { if (pressed) q.set(col.index, at(e.y)); }
                    onReleased: { q.save(); q.held = 0; Cute.sfx("tap", 0.6); }
                    onCanceled: q.held = 0
                    onDoubleClicked: { q.set(col.index, 0); q.save(); }
                    onWheel: e => { q.set(col.index, col.v + (e.angleDelta.y > 0 ? 1 : -1)); later.restart(); }
                }
            }
        }
    }
    Timer { id: later; interval: 350; onTriggered: q.save() }

    // ---- the presets: cassettes on two shelves; the one that plays stands up and its reels turn
    property int reel: 0
    Timer { running: q.go; repeat: true; interval: q.calm ? 420 : 210; onTriggered: q.reel++ }
    Repeater { model: 2; Item { required property int index; x: 14; y: 392 + index * 50; Rectangle { width: 376; height: 4; color: Cute.isLight ? Cute.milkLine : Qt.tint(Cute.shade, Qt.alpha(Cute.oak, 0.55)) } Rectangle { y: 4; width: 376; height: 2; color: Cute.isLight ? Cute.milkDeep : Qt.tint(Cute.shade, Qt.alpha(Cute.oak, 0.3)) } } }
    Grid {
        x: 22; y: 356
        columns: 4; columnSpacing: 8; rowSpacing: 14
        Repeater {
            model: 8
            Item {
                id: pre
                required property int index
                readonly property var t: q.tapes[index]
                readonly property bool on: q.eq.preset === t[0]
                property int up: on ? 6 : 0
                Behavior on up { NumberAnimation { duration: 220; easing.type: Easing.OutBack; easing.overshoot: 3 } }
                width: 84; height: 36
                transform: Hop { press: pm.pressed; high: 6 }
                PixBox {
                    y: -Math.round(pre.up / 2) * 2; width: 84; height: 36; radius: 6; u: 3
                    color: Cute.isLight ? Cute.candy(pre.t[1], pre.on ? 1 : pm.containsMouse ? 0.75 : 0.58) : pre.on ? pre.t[1] : Qt.darker(pre.t[1], pm.containsMouse ? 1.03 : 1.12)
                    line: !pre.on ? "transparent" : Cute.isLight ? Cute.rim : "#fff6fa"
                    Rectangle { x: 8; y: 5; width: 68; height: 16; color: pre.on ? "#ffffff" : Cute.isLight ? "#fff6fa" : Qt.tint(pre.t[1], Qt.alpha("#fff6fa", 0.62)) }
                    Text { x: 8; y: 5; width: 68; height: 16; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: pre.t[0].toLowerCase(); color: "#3a1f2b"; font { family: Cute.font; pixelSize: 15 } }
                    Rectangle { x: 20; y: 23; width: 44; height: 10; color: "#3a1f2b" }
                    Rectangle { x: 34; y: 26; width: 16; height: 4; color: pre.on ? "#8a5a6e" : "#5d3a4a" }
                    Repeater { model: 2; Item { required property int index; readonly property bool odd: pre.on && q.reel % 2 === 1; x: 23 + index * 29; y: 23
                        Rectangle { visible: !parent.odd; x: 3; y: 1; width: 3; height: 8; color: "#fff6fa" } Rectangle { visible: !parent.odd; y: 4; width: 9; height: 2; color: "#fff6fa" }
                        Repeater { model: parent.odd ? 5 : 0; Rectangle { required property int index; x: [0, 6, 3, 0, 6][index]; y: [1, 1, 4, 7, 7][index]; width: 3; height: 2; color: "#fff6fa" } } } }
                }
                MouseArea { id: pm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { Cute.sfx("tape"); q.preset(pre.t[0]); } }
            }
        }
    }
}
