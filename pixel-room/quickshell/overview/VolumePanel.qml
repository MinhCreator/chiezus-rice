// Volume (Super+V): turn the dial around the bunny; its ears and the little bars follow whatever is playing.
// Below: where sound comes out, the microphone, and apps that are playing.  Keys: ← → volume · M mute · T next station · Esc
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire

CutePanel {
    id: w
    panel: "volume"
    bodyW: 400
    bodyH: 404 + (mic ? 62 : 0) + Math.min(3, apps.length) * 62

    readonly property var nodes: Pipewire.nodes.values
    readonly property var outs: nodes.filter(n => !n.isStream && n.isSink && n.audio && n.name !== "cute_eq")      // the equalizer follows the output by itself
    readonly property var mics: nodes.filter(n => !n.isStream && !n.isSink && n.audio && !String(n.name).endsWith(".monitor") && n.properties["device.class"] !== "monitor")
    readonly property var apps: nodes.filter(n => n.isStream && n.audio && (n.type & PwNodeType.AudioOutStream) === PwNodeType.AudioOutStream
        && !/^(org\.)?(cute-sfx)/.test((n.properties["application.id"] || "") + (n.properties["application.name"] || "")) && !/^cute_eq/.test(n.name))
    readonly property PwNode out: Pipewire.defaultAudioSink
    readonly property PwNode mic: Pipewire.defaultAudioSource
    readonly property real vol: out && out.audio ? Math.min(1, out.audio.volume) : 0
    readonly property bool off: !!out && !!out.audio && out.audio.muted
    PwObjectTracker { objects: w.nodes }
    scene: [
        Canvas {                                // wallpaper with little hearts, a shelf
            anchors.fill: parent; renderStrategy: Canvas.Immediate
            readonly property string key: [width, height, Cute.base].join()
            onKeyChanged: requestPaint()
            onPaint: {
                let g = getContext("2d"), W = width, H = height, wall = Cute.isLight ? Cute.milk : Qt.tint(Cute.base, Qt.alpha(Cute.pink, 0.08));
                g.clearRect(0, 0, W, H); g.fillStyle = String(wall); g.fillRect(0, 0, W, H);
                g.fillStyle = String(Cute.isLight ? Cute.milkLit : Qt.lighter(wall, 1.12));
                for (let y = 12, r = 0; y < H; y += 36, r++) for (let x = 12 + r % 2 * 24; x < W; x += 48) { g.fillRect(x, y, 4, 4); g.fillRect(x + 8, y, 4, 4); g.fillRect(x - 2, y + 4, 16, 4); g.fillRect(x + 2, y + 8, 8, 4); g.fillRect(x + 4, y + 12, 4, 2); }
                g.fillStyle = String(Cute.isLight ? Cute.milkDeep : Qt.tint(Cute.oak, Qt.alpha(Cute.shade, 0.55))); g.fillRect(0, 298, W, 10);
                g.fillStyle = String(Qt.alpha(Cute.shade, 0.5)); g.fillRect(0, 308, W, 6);
            }
        },
        Item {                                  // the radio around the dial
            x: 36; y: 26; width: 376; height: 272
            PixBox { anchors.fill: parent; radius: 30; u: 6; color: Cute.isLight ? Cute.k("#ff9dbf") : Qt.tint(Cute.surface0, Qt.alpha(Cute.pink, 0.15)); line: Cute.crust }
            PixBox { x: 12; y: 12; width: parent.width - 24; height: parent.height - 24; radius: 22; u: 6; color: Cute.isLight ? Cute.k("#fff3f7") : Qt.darker(Cute.surface0, 1.1) }      // light: a lilac screen (darker() of near-white was grey)
            Repeater {                          // speaker holes, they shake with the sound
                model: 2
                Grid {
                    required property int index
                    x: index ? 318 : 24; y: 66; columns: 3; spacing: 6
                    Repeater { model: 18; Rectangle { required property int index; width: 6; height: 6; color: Cute.crust; transform: Translate { y: w.beat > 0.2 && index % 2 ? -2 : 0 } } }
                }
            }
            Repeater { model: 2; PixBox { required property int index; x: index ? 314 : 30; y: 222; width: 32; height: 32; radius: 16; u: 4; color: Cute.surface1; line: Cute.crust; Rectangle { anchors.centerIn: parent; width: 4; height: 12; color: Cute.text; rotation: index ? 45 : -30 } } }
            Repeater { model: 2; Rectangle { required property int index; x: index ? 300 : 40; y: parent.height; width: 36; height: 10; color: Cute.crust } }
            Repeater {                          // little music notes drift up out of the speakers while sound plays
                model: 6
                PixSprite {
                    id: nt
                    required property int index
                    art: index % 3 === 2 ? "love" : "note"; c: 2; body: [Cute.accent, Cute.butter, Cute.mint, Cute.mauve, Cute.pink, Cute.peach][index]; accent: body
                    readonly property real sx: (index % 2 ? 330 : 36) + (index % 3) * 6
                    property real t: 0
                    x: sx + Math.round(Math.sin(t * 6 + index) * 3) * 2; y: 160 - t * 150
                    opacity: w.beat > 0.08 ? (t < 0.15 ? t / 0.15 : 1 - t) : 0
                    Behavior on opacity { NumberAnimation { duration: 200 } }
                    NumberAnimation on t { running: w.shown && !w.off; loops: Animation.Infinite; from: 0; to: 1; duration: 2600 + nt.index * 230 }
                }
            }
        }
    ]
    PwNodePeakMonitor { id: peak; node: w.out; enabled: w.open && !!w.out }
    // the little bars under the number: cava, 13 bars, while the panel is open
    property var eq: []
    Process {
        running: w.open
        command: ["sh", "-c", "c=${XDG_RUNTIME_DIR:-/tmp}/cava-bar-13.conf; sed \"s/^bars = .*/bars = 13/\" \"$1\" > \"$c\" && exec cava -p \"$c\"", "sh", Quickshell.env("HOME") + "/.config/quickshell/overview/cava-bar.conf"]
        stdout: SplitParser { onRead: line => { let a = line.split(";").filter(x => x !== ""); if (a.length >= 13) w.eq = a.slice(0, 13).map(x => Math.min(1, Number(x) / 100)); } }
        onRunningChanged: if (!running) w.eq = []
    }
    PwNodePeakMonitor { id: micPeak; node: w.mic; enabled: w.open && !!w.mic }
    property real beat: w.off ? 0 : Math.min(1, peak.peak * 1.4)
    Behavior on beat { NumberAnimation { duration: 90 } }

    function nice(n) {
        let s = n ? n.properties["device.description"] || n.description || n.name || "" : "";
        if (n && (n.name === "cute_eq")) return "equalizer";
        if (/HD Audio|Analog Stereo/.test(s) && /pci/.test(n.name)) return n.isSink ? "laptop speakers" : "laptop microphone";
        return s.replace(/ (Analog Stereo|Digital Stereo.*|Mono)$/, "");
    }
    function face(n) { let t = (nice(n) + " " + (n ? n.name : "")).toLowerCase(); return /pod|head|ear|bud|bluez/.test(t) ? "󰋋" : /hdmi|displayport/.test(t) ? "󰍹" : /equalizer/.test(t) ? "󰺢" : "󰓃"; }
    function set(n, v) { if (!n || !n.audio) return; n.audio.volume = v; if (v > 0) n.audio.muted = false; }
    function mute(n) { if (n && n.audio) n.audio.muted = !n.audio.muted; }
    readonly property bool loud: Panels.force.loud === "1" || !off && vol >= 0.85          // too loud for a bunny
    SystemClock { id: clock; precision: SystemClock.Hours }
    property int notch: -1
    function dialTo(v) { v = Math.max(0, Math.min(1, v)); let n = Math.round(v * 10); if (n !== notch) { if (notch >= 0) Cute.sfx("tick"); notch = n; } set(out, v); }

    keys.Keys.onPressed: e => {
        e.accepted = true;
        if (Vim.key(e, false) === Qt.Key_Right || Vim.key(e, false) === Qt.Key_Up) w.dialTo(w.vol + 0.05);
        else if (Vim.key(e, false) === Qt.Key_Left || Vim.key(e, false) === Qt.Key_Down) w.dialTo(w.vol - 0.05);
        else if (Vim.key(e, false) === Qt.Key_M) { Cute.click(); w.mute(w.out); }
        else if (Vim.key(e, false) === Qt.Key_T) tuner.tune((w.outs.indexOf(w.out) + 1) % Math.max(1, w.outs.length));
        else e.accepted = false;
    }

    Item {
        id: dial
        readonly property color hue: w.off ? Cute.overlay0 : w.tint
        anchors.horizontalCenter: parent.horizontalCenter
        y: 4; width: 294; height: 276
        Canvas {                        // the ring, one block at a time
            width: 294; height: 276
            readonly property string key: [Math.round(w.vol * 60), dial.hue, Cute.surface0].join()
            onKeyChanged: requestPaint()
            onPaint: {
                let g = getContext("2d"), c = 6, lit = Math.round(w.vol * 60) / 60, on = String(dial.hue), edge = String(Qt.lighter(dial.hue, 1.15)), off = String(Cute.isLight ? Cute.k("#fbc6d7") : Cute.surface0);
                g.clearRect(0, 0, width, height);
                for (let y = 0; y < 46; y++)
                    for (let x = 0; x < 49; x++) {
                        let dx = x - 24, dy = y - 23, d = Math.hypot(dx, dy);
                        if (d < 18.6 || d > 22.4) continue;
                        let a = (Math.atan2(dy, dx) * 180 / Math.PI - 135 + 720) % 360;
                        if (a > 270) continue;
                        g.fillStyle = a / 270 <= lit ? (d > 21.2 ? edge : on) : off;
                        g.fillRect(x * c, y * c, c, c);
                    }
            }
        }
        PixSprite {
            readonly property real a: (135 + 270 * w.vol) * Math.PI / 180
            art: "heart"; c: dm.pressed ? 7 : 6; accent: Cute.isLight ? Cute.accent : Cute.text; body: Cute.accent
            x: Math.round((147 + Math.cos(a) * 123 - width / 2) / 2) * 2; y: Math.round((141 + Math.sin(a) * 123 - height / 2) / 2) * 2
        }
        MouseArea {
            id: dm
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            property bool turning: false
            function at(e) { let a = Math.atan2(e.y - 141, e.x - 147) * 180 / Math.PI - 135; a = (a + 720) % 360; return a > 315 ? 0 : Math.min(1, a / 270); }
            onPressed: e => { turning = Math.hypot(e.x - 147, e.y - 141) > 84; if (turning) w.dialTo(at(e)); else { Cute.click(); w.mute(w.out); } }
            onPositionChanged: e => { if (turning) { let v = at(e); if (Math.abs(v - w.vol) < 0.6) w.dialTo(v); } }
            onWheel: e => w.dialTo(w.vol + (e.angleDelta.y > 0 ? 0.05 : -0.05))
        }
        Item {                          // bunny: ears go up with the music and hang when muted
            x: 87; y: 104 - hop
            readonly property int hop: Math.round(w.beat * 2) * 6
            Repeater {
                model: [18, 72]
                PixSprite { required property int modelData; art: "ear"; c: 6; body: Cute.pink; x: modelData; y: w.off || w.loud ? -18 : -48 - Math.round(w.beat * 2) * 6 }
            }
            PixSprite { art: "bunny"; c: 6; body: Cute.pink; alive: w.shown; look: w.look; mood: w.off || w.loud ? "sleepy" : w.beat > 0.06 ? "happy" : "awake"
                CatHat { visible: Panels.party(clock.date); kind: "party"; c: 6; ox: 0; oy: -2 } }
            Repeater {                      // paws over its ears when it's too loud
                model: w.loud ? 2 : 0
                Item {
                    required property int index
                    x: index ? 84 : 6; y: -6; width: 30; height: 36
                    Rectangle { x: 6; width: 18; height: 36; color: ink } Rectangle { y: 6; width: 30; height: 24; color: ink }
                    readonly property color ink: Qt.tint(Qt.darker(Cute.pink, 2.1), Qt.alpha(Cute.crust, 0.35))
                    Rectangle { x: 6; y: 6; width: 18; height: 24; color: Cute.pink }
                    Repeater { model: 2; Rectangle { required property int index; x: 6 + index * 12; y: 6; width: 6; height: 6; color: Cute.accent } }
                    Rectangle { x: 12; y: 18; width: 6; height: 6; color: Cute.accent }
                }
            }
        }
        Text { anchors.horizontalCenter: parent.horizontalCenter; y: 206; text: w.off ? "muted" : Math.round(w.vol * 100) + "%"; color: Cute.text; font { family: Cute.font; pixelSize: 41 } }
        Row {                           // little bars that jump with the music
            anchors.horizontalCenter: parent.horizontalCenter; y: 254; height: 20; spacing: 4
            Repeater { model: 13; Rectangle { required property int index; width: 6; height: 4 + Math.round((w.off ? 0 : (w.eq[index] ?? 0)) * 4) * 4; y: 20 - height; color: index % 3 ? w.tint : Cute.mauve } }
        }
    }
    Text { id: dev; anchors.horizontalCenter: parent.horizontalCenter; y: 288; text: tuner.fuzz > 0.3 ? "kssshhh..." : w.nice(tuner.held ? w.outs[tuner.near] : w.out); color: Cute.subtext; font { family: Cute.font; pixelSize: 17 } textFormat: Text.PlainText }
    Item {                                  // the tuning band: every place sound can come out is a station. Drag the needle or press a station; between two there's only static
        id: tuner
        x: 8; y: 318; width: 384; height: 64
        readonly property int count: w.outs.length
        readonly property int here: Math.max(0, w.outs.indexOf(w.out))
        function at(i) { return Math.round((40 + (count > 1 ? i * 304 / (count - 1) : 152)) / 4) * 4; }
        property real needle: at(here)
        property bool held: false
        onHereChanged: if (!held) needle = at(here)
        onCountChanged: if (!held) needle = at(here)
        Behavior on needle { enabled: !tuner.held; NumberAnimation { duration: 380; easing.type: Easing.InOutCubic } }
        readonly property int near: { let b = 0; for (let i = 1; i < count; i++) if (Math.abs(at(i) - needle) < Math.abs(at(b) - needle)) b = i; return b; }
        readonly property real fuzz: count ? Math.min(1, Math.max(0, (Math.abs(at(near) - needle) - 10) / 40)) : 0       // 0 = clear, 1 = only static
        function tune(i) { if (!w.outs[i]) return; held = false; needle = at(i); if (w.outs[i] !== w.out) { Cute.sfx("static"); Pipewire.preferredDefaultAudioSink = w.outs[i]; settled.restart(); } }
        Connections { target: Panels; function onForceChanged() { tuner.held = Panels.force.needle !== undefined; tuner.needle = tuner.held ? Number(Panels.force.needle) : tuner.at(tuner.here); } }
        Timer { id: settled; interval: 420; onTriggered: Cute.sfx("on") }
        Timer { running: w.shown && tuner.fuzz > 0; repeat: true; interval: 70; property int n: 0; onTriggered: { snow.requestPaint(); if (tuner.held && n++ % 3 === 0) Cute.sfx("static", 0.7); } }
        PixBox { anchors.fill: parent; radius: 14; u: 4; color: Cute.isLight ? Cute.k("#fff0f5") : Cute.crust; line: Cute.isLight ? Cute.k("#ff9dbf") : Cute.surface1 }
        Repeater { model: 45; Rectangle { required property int index; x: 16 + index * 8; y: index % 5 ? 52 : 48; width: 2; height: index % 5 ? 6 : 10; color: Qt.alpha(Cute.text, index % 5 ? 0.25 : 0.5) } }
        Canvas {                            // static
            id: snow
            x: 8; y: 8; width: 92; height: 9; scale: 4; transformOrigin: Item.TopLeft; smooth: false; renderStrategy: Canvas.Immediate
            visible: tuner.fuzz > 0
            onPaint: { let g = getContext("2d"), c = [Cute.text, Cute.mauve, Cute.accent].map(String); g.clearRect(0, 0, 92, 9); for (let i = 0; i < 190 * tuner.fuzz; i++) { g.globalAlpha = 0.25 + Math.random() * 0.5; g.fillStyle = c[i % 7 ? 0 : 1 + i % 2]; g.fillRect(Math.floor(Math.random() * 92), Math.floor(Math.random() * 9), 1 + i % 2, 1); } g.globalAlpha = 1; }
        }
        Repeater {
            model: w.outs
            Item {
                id: o
                required property var modelData
                required property int index
                readonly property bool on: index === tuner.near && tuner.fuzz < 0.3
                x: tuner.at(index) - 20; y: 6; width: 40; height: 40
                PixBox { anchors.fill: parent; radius: 12; color: o.on ? w.tint : "transparent" }
                PixIcon { anchors.centerIn: parent; icon: w.face(o.modelData); size: 26; color: o.on ? Cute.crust : Cute.subtext; opacity: 1 - tuner.fuzz * 0.6 }
            }
        }
        Item {                              // the needle
            x: Math.round(tuner.needle / 2) * 2 - 4; y: -4; width: 8; height: 72
            Rectangle { x: 2; y: 6; width: 4; height: 6; color: Cute.accent } Rectangle { x: 2; y: 50; width: 4; height: 18; color: Cute.accent }
            Rectangle { width: 8; height: 8; color: Cute.accent } Rectangle { x: 2; y: 2; width: 2; height: 2; color: "#ffffff" }
        }
        MouseArea {
            anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor; preventStealing: true
            property real from: 0
            onPressed: e => from = e.x
            onPositionChanged: e => { if (!pressed || !tuner.held && Math.abs(e.x - from) < 6) return; tuner.held = true; tuner.needle = Math.max(20, Math.min(364, e.x - 4)); }
            onReleased: e => { let i = 0; for (let k = 1; k < tuner.count; k++) if (Math.abs(tuner.at(k) - e.x + 4) < Math.abs(tuner.at(i) - e.x + 4)) i = k; tuner.tune(i); }
            onCanceled: { tuner.held = false; tuner.needle = tuner.at(tuner.here); }
            onWheel: e => { let i = tuner.here + (e.angleDelta.y > 0 ? -1 : 1); if (i >= 0 && i < tuner.count) tuner.tune(i); }
        }
    }
    Column {
        y: 400; width: parent.width; spacing: 8
        CuteSlider {
            visible: !!w.mic
            width: parent.width - (w.mics.length > 1 ? 46 : 0)
            icon: off ? "󰍭" : "󰍬"; label: w.mic ? w.nice(w.mic).replace("laptop microphone", "laptop mic") + (/mic/.test(w.nice(w.mic)) ? "" : " mic") : ""
            value: w.mic && w.mic.audio ? w.mic.audio.volume : 0
            off: !!w.mic && !!w.mic.audio && w.mic.audio.muted
            tint: Cute.mauve
            onMoved: v => w.set(w.mic, v); onIconTapped: w.mute(w.mic)
            Row {                               // does it hear me? lights up as you talk
                anchors { right: parent.right; rightMargin: 60; top: parent.top; topMargin: 5 } spacing: 2
                Repeater { model: 10
                    Rectangle { required property int index; width: 4; height: 8
                        readonly property real lvl: w.mic && w.mic.audio && w.mic.audio.muted ? 0 : Math.min(1, micPeak.peak * 2.2)
                        color: index / 10 < lvl ? (index > 7 ? Cute.accent : index > 4 ? Cute.butter : Cute.mint) : Qt.alpha(Cute.text, 0.15) } } }
            CuteIcon { visible: w.mics.length > 1; size: 40; x: parent.width + 6; anchors.bottom: parent.bottom; color: Qt.alpha(Cute.wash, 0.07); icon: "󰓡"; onTapped: Pipewire.preferredDefaultAudioSource = w.mics[(w.mics.indexOf(w.mic) + 1) % w.mics.length] }
        }
        Repeater {
            model: w.apps.slice(0, 3)
            CuteSlider {
                required property var modelData
                width: parent.width
                icon: off ? "󰝟" : "󰎇"; tint: Cute.peach
                label: modelData.properties["application.name"] || modelData.description || modelData.name
                value: modelData.audio ? modelData.audio.volume : 0
                off: !!modelData.audio && modelData.audio.muted
                onMoved: v => w.set(modelData, v); onIconTapped: w.mute(modelData)
            }
        }
    }
}
