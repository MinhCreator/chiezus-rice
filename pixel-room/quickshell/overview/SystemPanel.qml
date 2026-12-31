// System (Super+B): the ghost is the battery. Bell = notifications. The five big keys at the bottom: lock, sleep, log out, restart, turn off
// (L S O R P). The last three want to be held for a second (mouse or key), so nothing closes by accident.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Networking
import Quickshell.Bluetooth
import Quickshell.Services.UPower
import Quickshell.Services.Pipewire
import Quickshell.Services.Mpris

CutePanel {
    id: w
    panel: "system"
    bodyW: 400
    bodyH: page === "home" ? 268 + stack.height + 92 : 506

    readonly property var bat: UPower.displayDevice
    readonly property real charge: Panels.force.charge !== undefined ? Number(Panels.force.charge) : bat && bat.ready ? bat.percentage : 0
    readonly property bool plugged: Panels.force.plug !== undefined ? Panels.force.plug === "1" : !UPower.onBattery
    readonly property bool eating: plugged && charge < 0.995 && (Panels.force.plug === "1" || !!bat && bat.state === UPowerDeviceState.Charging)
    readonly property PwNode out: Pipewire.defaultAudioSink
    readonly property var bt: Bluetooth.defaultAdapter
    property string page: "home"         // home, notes, time, edit
    property alias drawer: editor.tab
    onPageChanged: { act = ""; calm(); }
    property int beat: 0
    Timer { running: w.shown; repeat: true; interval: 120; onTriggered: w.beat++ }
    function turn(p) { page = page === p ? "home" : p; Cute.click(); }
    keys.Keys.onPressed: e => { if (e.key === Qt.Key_C && !e.modifiers) { turn("edit"); e.accepted = true; return; }
        if (page !== "home" || e.modifiers || e.isAutoRepeat) return;
        let i = [Qt.Key_L, Qt.Key_S, Qt.Key_O, Qt.Key_R, Qt.Key_P].indexOf(e.key);
        if (i >= 0) { typed = e.key; offDown(i); e.accepted = true; } else letGo(); }
    keys.Keys.onReleased: e => { if (!e.isAutoRepeat && typed && e.key === typed) { typed = 0; letGo(); e.accepted = true; } }
    Connections { target: w.keys; function onActiveFocusChanged() { if (w.typed && !w.keys.activeFocus) { w.typed = 0; w.letGo(); } } }     // the keyboard went elsewhere: never go on by itself
    onOpenChanged: if (!open) { typed = 0; calm(); }
    esc: () => { if (page !== "home") { turn("home"); return true; } if (armed && !going) { letGo(); return true; } return false; }
    property real light: 0.5
    property string over: ""            // the name of the button you point at
    property string act: ""             // what the ghost acts out: the power key you point at
    // ---- the power keys
    readonly property var offs: [
        { act: "lock", label: "lock", icon: "󰌾", tint: Cute.butter, says: "locked tight!", cmd: "$HOME/.local/bin/cute-lock" },
        { act: "suspend", label: "sleep", icon: "󰒲", tint: Cute.mauve, says: "nap time...", cmd: "systemctl suspend" },
        { act: "exit", label: "log out", icon: "󰍃", tint: Cute.peach, says: "bye bye!", cmd: "hyprctl dispatch 'hl.dsp.exit()'", ask: true },
        { act: "reboot", label: "restart", icon: "󰜉", tint: Cute.mint, says: "brb!", cmd: "systemctl reboot", ask: true },
        { act: "poweroff", label: "turn off", icon: "󰐥", tint: Cute.accent, says: "goodnight!", cmd: "systemctl poweroff", ask: true }]
    property string armed: ""           // the key being held
    property real left_: 1              // 1 = just pressed, 0 = it goes
    property int typed: 0               // held on the keyboard: which key
    property bool going: false          // held long enough: the last notes, then goodbye
    property string hint: ""            // tapped instead of held: that key says "hold"
    function calm() { fall.stop(); tune.running = false; armed = ""; if (!going) left_ = 1; }
    function offDown(i) {
        if (going) return;
        let o = offs[i]; hint = "";
        if (!o.ask) { offKeys.itemAt(i).nudge(); Cute.sfx("ok"); close(); run("sh", "-c", o.cmd); return; }
        calm(); armed = o.act; boo.tell(o.says); fall.restart(); tune.what = o.act; tune.running = Cute.sfxVolume > 0;
    }
    function letGo() {
        if (!armed || going) return;
        if (left_ > 0.7) { hint = armed; unhint.restart(); }
        calm(); Cute.sfx("letgo");
    }
    function goodbye() { going = true; tune.running = false; Cute.sfx("bye-" + armed); bye.restart(); }
    NumberAnimation { id: fall; target: w; property: "left_"; from: 1; to: 0; duration: 1000; onFinished: w.goodbye() }
    Timer { id: bye; interval: 420; onTriggered: { let o = w.offs.find(x => x.act === w.armed); w.going = false; w.calm(); w.close(); if (o) w.run("sh", "-c", o.cmd); } }
    Timer { id: unhint; interval: 1200; onTriggered: w.hint = "" }
    Process { id: tune; property string what: "reboot"; command: ["pw-play", "-P", '{"application.id":"cute-sfx","application.name":"cute-sfx","media.role":"event"}', "--volume=" + Cute.sfxVolume.toFixed(3), Cute.sfxDir + "hold-" + what + ".wav"] }     // stops when you let go
    onActChanged: { let o = offs.find(x => x.act === act); if (o && !armed) boo.tell(o.says); }
    readonly property string doing: armed || act
    readonly property var notes: Notes.list
    PwObjectTracker { objects: [w.out, w.mic] }
    readonly property PwNode mic: Pipewire.defaultAudioSource
    readonly property var song: { let l = Mpris.players.values; return l.find(p => p.isPlaying) || l.find(p => p.trackTitle) || null; }
    // ---- everything that can be a button. go: does something and the panel steps aside; the others switch
    readonly property string who: ["ghost", "cat", "frog"].indexOf(Cute.pref("sysWho")) >= 0 ? Cute.pref("sysWho") : "ghost"
    readonly property var hidden: Cute.pref("sysHide") || []
    function shows(id) { return hidden.indexOf(id) < 0; }
    readonly property string bin: Quickshell.env("HOME") + "/.local/bin/"
    readonly property bool air: !Networking.wifiEnabled && !(bt && bt.enabled)
    readonly property var defs: ({
        wifi: { name: "wi-fi", label: "Wi-Fi", icon: "󰤨", none: "󰤮", tint: Cute.mint }, bt: { name: "blue", label: "Bluetooth", icon: "󰂯", none: "󰂲", tint: Cute.mauve },
        air: { name: "plane", label: "airplane mode", icon: "󰀝", tint: Cute.peach }, night: { name: "night", label: "night light", icon: "󰖔", tint: Cute.peach },
        awake: { name: "awake", label: "stay awake", icon: "󰅶", tint: Cute.butter }, dnd: { name: "quiet", label: "quiet, no pop-ups", icon: "󰂛", tint: Cute.accent },
        show: { name: "show", label: "showcase mode (Super+R)", icon: "󰎁", tint: Cute.mint }, theme: { name: "light", label: "light mode", icon: "󰖨", tint: Cute.butter },
        mic: { name: "mic", label: "microphone", icon: "󰍬", none: "󰍭", tint: Cute.mauve }, focus: { name: "focus", label: "focus mode", icon: "󰽥", tint: Cute.mauve, go: [bin + "focus-mode"] },
        shot: { name: "photo", label: "screenshot", icon: "󰄀", tint: Cute.pink, go: [bin + "cute-cam", "photo"] }, film: { name: "film", label: "record the screen", icon: "󰑋", tint: Cute.accent, go: [bin + "cute-cam", "video"] },
        pick: { name: "colour", label: "pick a colour", icon: "󰈊", tint: Cute.mint, go: [bin + "cute-cam", "color"] }, wall: { name: "walls", label: "wallpapers", icon: "󰸉", tint: Cute.peach, go: [bin + "cute-wall", "pick"] },
        notes: { name: "notes", label: "my notes", icon: "󰎞", tint: Cute.butter, ipc: ["tools", "toggle", "notes"] }, timer: { name: "timer", label: "timer", icon: "󰔛", tint: Cute.peach, ipc: ["tools", "toggle", "timer"] },
        calc: { name: "maths", label: "calculator", icon: "󰃬", tint: Cute.mint, ipc: ["tools", "toggle", "calculator"] }, files: { name: "files", label: "files", icon: "󰉋", tint: Cute.mauve, go: [bin + "burrow"] },
        time: { name: "time", label: "screen time", icon: "󰄨", tint: Cute.butter, page: "time" },
        lock: { name: "lock", label: "lock", icon: "󰌾", tint: Cute.pink, go: [bin + "cute-lock"] }, shop: { name: "room", label: "settings workshop", icon: "󰒓", tint: Cute.pink, ipc: ["workshop", "toggle", ""] }
    })
    readonly property var pieces: ({ buttons: { name: "buttons", icon: "󰕰", tint: Cute.mint }, light: { name: "brightness", icon: "󰃠", tint: Cute.butter }, sound: { name: "sound", icon: "󰕾", tint: Cute.accent },
        mic: { name: "microphone", icon: "󰍬", tint: Cute.mauve }, music: { name: "music", icon: "󰝚", tint: Cute.peach }, power: { name: "power mode", icon: "󱐋", tint: Cute.pink } })
    function lit(id) {
        switch (id) {
            case "wifi": return Networking.wifiEnabled; case "bt": return !!bt && bt.enabled; case "air": return air; case "night": return Cute.night; case "awake": return Cute.awake;
            case "dnd": return Cute.dnd; case "show": return Showcase.on; case "theme": return Cute.isLight; case "mic": return !!mic && !!mic.audio && !mic.audio.muted;
        }
        return false;
    }
    function press(id) {
        let d = defs[id], on = lit(id);
        if (d.page) { over = ""; turn(d.page); return; }
        if (d.go || d.ipc) { close(); later.cmd = d.go || ["qs", "-c", "overview", "ipc", "call"].concat(d.ipc); later.restart(); return; }
        switch (id) {
            case "wifi": Networking.wifiEnabled = !on; break;
            case "bt": if (bt) bt.enabled = !on; break;
            case "air": {
                let was = on ? (Panels.radios[0] || Panels.radios[1] ? Panels.radios : [true, true]) : [false, false];
                if (!on) Panels.radios = [Networking.wifiEnabled, !!bt && bt.enabled];
                Networking.wifiEnabled = was[0]; if (bt) bt.enabled = was[1]; break; }
            case "night": run(bin + "cute-set", "night", "toggle"); break;
            case "awake": run(bin + "cute-set", "awake", on ? "off" : "on"); break;
            case "dnd": run(bin + "cute-set", "dnd", on ? "off" : "on"); break;
            case "show": run(bin + "cute-showcase", "toggle"); break;
            case "theme": run(bin + "theme-toggle"); break;
            case "mic": if (mic && mic.audio) mic.audio.muted = on; break;
        }
    }
    Timer { id: later; property var cmd: []; interval: 90; onTriggered: Quickshell.execDetached(cmd) }      // (the panel lets go of the keyboard first)
    // how warm the processor is, looked at every 4 seconds while this is open
    property int heat: 0
    property bool hot: false
    onHeatChanged: hot = heat >= (hot ? 78 : 86)
    Process {
        id: warm
        command: ["sh", "-c", "for h in /sys/class/hwmon/hwmon*; do case $(cat $h/name) in k10temp|coretemp|zenpower) cat $h/temp1_input; break;; esac; done"]
        stdout: StdioCollector { onStreamFinished: w.heat = Panels.force.hot !== undefined ? Number(Panels.force.hot) : Math.round((parseInt(text) || 0) / 1000) }
    }
    Timer { running: w.shown; repeat: true; interval: 4000; triggeredOnStart: true; onTriggered: if (!warm.running) warm.running = true }
    SystemClock { id: clock; precision: SystemClock.Hours }
    scene: [
        Canvas {                                // planks, sloping roof, cobwebs, a round window
            anchors.fill: parent; renderStrategy: Canvas.Immediate
            readonly property string key: [width, height, Cute.base, Cute.shade].join()
            onKeyChanged: requestPaint()
            onPaint: {
                let g = getContext("2d"), W = width, H = height, wood = Cute.isLight ? Cute.milk : Qt.tint(Cute.base, Qt.alpha(Cute.k("#8a5a6a"), 0.25)), beam = String(Cute.isLight ? Cute.milkDeep : Qt.tint(Cute.shade, Qt.alpha(Cute.k("#6a3f4a"), 0.4)));
                g.clearRect(0, 0, W, H); g.fillStyle = String(wood); g.fillRect(0, 0, W, H);
                g.fillStyle = String(Cute.isLight ? Cute.k("#fbbdd0") : Qt.darker(wood, 1.12)); for (let x = 0, i = 0; x < W; x += 48, i++) { g.fillRect(x, 0, 3, H); for (let y = (i * 70) % 130 + 40; y < H; y += 150) g.fillRect(x + 20, y, 4, 4); }
                g.fillStyle = beam; for (let i = 0; i < 16; i++) { g.fillRect(0, i * 12, 96 - i * 6, 12); g.fillRect(W - 96 + i * 6, i * 12, 96 - i * 6, 12); }
                g.fillStyle = "rgba(255,255,255,0.18)"; for (let i = 0; i < 9; i++) { g.fillRect(100 + i * 6, 8 + i * 6, 4, 2); g.fillRect(100, 8 + i * 8, 2, 4); g.fillRect(W - 104 - i * 6, 8 + i * 6, 4, 2); }
                let cx = W / 2, cy = 112;
                for (let y = -14; y < 14; y++) for (let x = -14; x < 14; x++) { let d = Math.hypot(x + 0.5, y + 0.5); if (d > 13.5) continue; g.fillStyle = d > 11.5 ? beam : String(Qt.tint("#1f2a5a", Qt.alpha(Cute.shade, 0.3))); g.fillRect(cx + x * 6, cy + y * 6, 6, 6); }
                g.fillStyle = beam; g.fillRect(cx - 3, cy - 72, 6, 144); g.fillRect(cx - 72, cy - 3, 144, 6);
                g.fillStyle = "#fff0c2"; g.fillRect(cx + 24, cy - 48, 12, 12); g.fillStyle = "#ffffff"; g.fillRect(cx - 48, cy - 30, 4, 4); g.fillRect(cx - 30, cy + 36, 4, 4); g.fillRect(cx + 40, cy + 20, 4, 4);
            }
        },
        Repeater {                              // dust in the moonlight
            model: 6
            Rectangle {
                required property int index
                property real t: index / 6
                NumberAnimation on t { running: w.shown; loops: Animation.Infinite; from: index / 6; to: index / 6 + 1; duration: 9000 }
                x: Math.round((40 + ((index * 0.618) % 1) * (w.bodyW - 40) + Math.sin(t * 12 + index) * 12) / 4) * 4; y: Math.round((w.bodyH + 20 - (t % 1) * (w.bodyH)) / 4) * 4
                width: 4; height: 4; color: Cute.butter; opacity: 0.35
            }
        }
    ]

    function run(...a) { Quickshell.execDetached(a); }
    function span(s) { let h = Math.floor(s / 3600), m = Math.round(s % 3600 / 60); return (h ? h + " h " : "") + m + " min"; }
    function ago(t) { let m = Math.floor((Date.now() - t) / 60000); return m < 1 ? "now" : m < 60 ? m + " min" : m < 1440 ? Math.floor(m / 60) + " h" : Math.floor(m / 1440) + " d"; }

    // the screen is on the AMD backlight (the nvidia one does nothing); Serpantinum's own number is kept in step
    Process { running: true; command: ["sh", "-c", "brightnessctl -m -d \"$(ls /sys/class/backlight | grep -m1 ^amdgpu)\" | cut -d, -f4"]; stdout: StdioCollector { onStreamFinished: { let v = parseInt(text); if (v >= 0) w.light = v / 100; } } }
    Timer { id: litSoon; interval: 60; onTriggered: w.run("sh", "-c", 'brightnessctl -q -d "$(ls /sys/class/backlight | grep -m1 ^amdgpu)" set "$1%"; true', "sh", String(Math.round(w.light * 100))) }

    component Round: Item {                 // switch; its name shows under the row while you point at it
        id: t
        property string icon
        property string label
        property bool on
        property bool act: false            // does something, instead of being on or off
        property color tint: w.tint
        signal tapped()
        width: 50; height: 50
        transform: Hop { press: tm.pressed }
        PixBox { anchors.fill: parent; radius: 16; color: t.on ? t.tint : Cute.isLight ? (tm.containsMouse ? "#ffffff" : Cute.k("#fff0f5")) : Qt.alpha(Cute.wash, tm.containsMouse ? 0.16 : 0.08) }
        PixIcon { anchors.centerIn: parent; anchors.verticalCenterOffset: tm.pressed ? 2 : 0; icon: t.icon; size: 28; color: t.on ? Cute.crust : Cute.text }
        MouseArea { id: tm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onContainsMouseChanged: w.over = containsMouse ? t.label + (t.act ? "" : t.on ? " · on" : " · off") : ""; onClicked: { Cute.sfx(t.act ? "tap" : t.on ? "off" : "on"); w.over = t.label; t.tapped(); } }
    }
    component Page: Item {
        property string name
        property int side: 0
        readonly property bool on: w.page === name
        width: w.bodyW; height: w.bodyH
        x: on ? 0 : side * 60; opacity: on ? 1 : 0; visible: opacity > 0; enabled: on
        Behavior on x { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: 180 } }
    }

    Page {
        name: "home"
        PixSprite {
            id: cat
            readonly property string own: Cute.pref("sysHue")
            readonly property bool boo_: w.who === "ghost"
            readonly property color hue: w.charge <= 0.2 && !w.plugged ? Cute.accent : own !== "auto" && Cute[own] ? Cute[own] : w.plugged ? Cute.mint : Cute.pink
            art: w.who; c: 10; wide: w.charge >= 0.95 ? 2 : w.charge >= 0.75 ? 1 : 0; x: 100 - wide * 10 + (shiver ? (w.beat % 2 ? 2 : -2) : 0); y: 178 - height + (w.doing === "reboot" || w.doing === "exit" ? (w.beat % 4 < 2 ? -5 : 5) : bob ? 5 : 0)
            property bool bob: false
            readonly property bool shiver: w.charge <= 0.15 && !w.plugged
            transformOrigin: Item.Center
            RotationAnimation on rotation { id: spin; running: false; from: 0; to: 360; duration: 650; easing.type: Easing.OutBack }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { spin.restart(); boo.show(); Cute.sfx("tap"); } }
            Timer { running: w.shown; repeat: true; interval: 800; onTriggered: cat.bob = !cat.bob }
            level: w.armed === "poweroff" ? w.charge * w.left_ : w.armed === "reboot" ? w.charge * (1 - w.left_) : w.charge; look: w.look; alive: w.shown; body: hue
            mood: w.doing === "poweroff" || w.doing === "suspend" ? "sleepy" : w.doing ? "happy" : w.hot ? "sleepy" : w.eating ? (w.beat % 6 < 3 ? "happy" : "awake") : w.plugged ? "happy" : w.charge <= 0.2 ? "sleepy" : "awake"
            CatHat { visible: Panels.party(clock.date); kind: "party"; c: 5; x: cat.width / 2 - 65; y: cat.boo_ ? -36 : -16 }
            Rectangle { visible: w.eating && w.beat % 6 < 3; x: cat.width / 2 - 10; y: cat.boo_ ? 90 : 80; width: 20; height: 20; color: Cute.crust }      // nom
            Repeater { model: w.hot ? 3 : 0; Rectangle { required property int index; readonly property int f: (w.beat + index * 5) % 14; x: [20, cat.width - 30, cat.width - 50][index]; y: 40 + f * 5; width: 10; height: 10; opacity: f > 10 ? 0.4 : 0.9; color: "#9fd8ff" } }      // phew
        }
        Item {                              // "boo!" bubble after a click
            id: boo
            x: Math.min(262, 338 - width); y: 6; z: 5; width: Math.max(70, bubble.implicitWidth + 24); height: 34
            opacity: 0; visible: opacity > 0
            property string said: "boo!"
            function tell(t) { said = t; fade.restart(); }
            function show() { said = ({ ghost: ["boo!", "hehe", "eep!", "wooo"], cat: ["meow!", "purr", "mrrp?", "nya!"], frog: ["ribbit!", "hehe", "croak", "hop!"] })[w.who][Math.floor(Math.random() * 4)]; fade.restart(); }
            SequentialAnimation { id: fade; NumberAnimation { target: boo; property: "opacity"; to: 1; duration: 120 } PauseAnimation { duration: 900 } NumberAnimation { target: boo; property: "opacity"; to: 0; duration: 300 } }
            PixBox { anchors.fill: parent; radius: 8; u: 4; color: "#fff6fa" }
            Rectangle { x: 6; y: parent.height; width: 8; height: 4; color: "#fff6fa" }
            Text { id: bubble; anchors.centerIn: parent; text: boo.said; color: Cute.k("#3a2a35"); font { family: Cute.font; pixelSize: 16 } }
        }
        Connections { target: w
            function onEatingChanged() { if (w.eating) { boo.tell("nom nom!"); Cute.sfx("nom"); } else if (w.plugged && w.charge > 0.98) boo.tell("so full!"); }
            function onHotChanged() { if (w.hot) boo.tell("phew, hot!"); } }
        Repeater {                          // dinner: bits of electricity fly in from the charger and disappear in its mouth
            model: w.eating ? 5 : 0
            PixSprite {
                id: bite
                required property int index
                property real t: index / 5
                NumberAnimation on t { running: w.shown; loops: Animation.Infinite; from: bite.index / 5; to: bite.index / 5 + 1; duration: 3000 }
                readonly property real f: t % 1
                art: "bolt"; c: f > 0.85 ? 2 : 4; accent: index % 2 ? Cute.butter : Cute.peach; body: accent
                x: Math.round((-16 + f * 206) / 4) * 4; y: Math.round((206 - Math.sin(f * Math.PI / 2) * 112 - Math.sin(f * Math.PI) * 14) / 4) * 4
                opacity: f > 0.96 ? 0 : 1
            }
        }
        Item {                              // the plug they come out of
            visible: w.eating; x: -24; y: 194; width: 40; height: 32
            Rectangle { y: 8; width: 12; height: 16; color: Cute.surface1 } Rectangle { x: 12; width: 16; height: 32; color: Cute.crust } Rectangle { x: 14; y: 2; width: 12; height: 28; color: Cute.mauve }
            Rectangle { x: 28; y: 6; width: 10; height: 4; color: Cute.butter } Rectangle { x: 28; y: 22; width: 10; height: 4; color: Cute.butter }
        }
        Canvas {                            // too warm: it fans itself, two drawings
            visible: w.hot
            property bool up: w.beat % 4 < 2
            x: 304 + cat.wide * 10; y: up ? 92 : 104; width: 40; height: 44
            onUpChanged: requestPaint()
            Component.onCompleted: requestPaint()
            onPaint: {
                let g = getContext("2d"), R = up ? ["..aaaa..", ".awawaa.", "aawawawa", "awawawaa", ".aaaaaa.", "...oo...", "...oo...", "...oo..."] : ["........", ".aaaaaa.", "awawawaa", "aawawawa", "..aaaa..", "...oo...", "..oo....", "..oo...."];
                g.clearRect(0, 0, width, height);
                for (let y = 0; y < 8; y++) for (let x = 0; x < 8; x++) { let k = R[y][x]; if (k === ".") continue; g.fillStyle = String(k === "a" ? Cute.accent : k === "w" ? "#fff6fa" : Cute.butter); g.fillRect(x * 5, y * 5, 5, 5); }
            }
        }
        Repeater {                          // sparks rising around the ghost while it charges
            model: w.plugged && w.charge < 0.995 ? 6 : 0
            Rectangle {
                required property int index
                property real t: index / 6
                NumberAnimation on t { running: w.shown; loops: Animation.Infinite; from: index / 6; to: index / 6 + 1; duration: 2400 }
                readonly property real f: t % 1
                x: Math.round(((index % 2 ? 330 : 86) + Math.sin(f * 9 + index) * 8) / 4) * 4
                y: Math.round((180 - f * 160) / 4) * 4
                width: index % 3 ? 4 : 8; height: width; color: Cute.butter
                opacity: Math.sin(f * Math.PI)
            }
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter; y: 190; spacing: 8
            PixIcon { visible: w.plugged; anchors.verticalCenter: parent.verticalCenter; icon: "󱐋"; color: cat.hue; size: 26 }
            Text { text: Math.round(w.charge * 100) + "%"; color: Cute.text; font { family: Cute.font; pixelSize: 41 } }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter; y: 236
            color: Cute.subtext; font { family: Cute.font; pixelSize: 15 }
            text: (!w.bat || !w.bat.ready ? "" : w.charge > 0.99 && w.plugged ? "all full!" : w.bat.state === UPowerDeviceState.Charging ? (w.bat.timeToFull ? "full in " + w.span(w.bat.timeToFull) : "charging") : w.plugged ? "plugged in" : w.bat.timeToEmpty ? w.span(w.bat.timeToEmpty) + " left" : "on battery") + (w.hot ? " · " + w.heat + "°, so hot!" : "")
        }
        CuteIcon { y: w.shows("face") ? 62 : 0; size: 52; icon: "󰏫"; color: Cute.isLight ? Cute.k("#fff0f5") : Qt.alpha(Cute.wash, 0.07); onTapped: w.turn("edit") }       // make it yours
        Item {
            visible: w.shows("face")
            width: 52; height: 52
            PixBox { anchors.fill: parent; radius: 16; color: Cute.surface0 }
            Image { x: 6; y: 6; width: 40; height: 40; source: Cute.avatar ? "file://" + Cute.avatar : ""; sourceSize { width: 80; height: 80 } fillMode: Image.PreserveAspectCrop; asynchronous: true }
        }
        Column {
            x: 348; spacing: 10
            CuteIcon { visible: w.shows("bell"); size: 52; icon: Cute.dnd ? "󰂛" : "󰂚"; color: Cute.isLight ? Cute.k("#fff0f5") : Qt.alpha(Cute.wash, 0.07); onTapped: w.turn("notes")
                Rectangle { visible: w.notes.length > 0; anchors { right: parent.right; top: parent.top } width: 22; height: 20; color: Cute.accent; Text { anchors.centerIn: parent; text: w.notes.length > 9 ? "9+" : w.notes.length; color: Cute.crust; font { family: Cute.font; pixelSize: 12 } } } }
        }
        Item {                              // a paper plane flies through the attic when airplane mode goes on
            id: plane
            property real t: -1
            readonly property bool air: w.air
            onAirChanged: if (air && w.shown) fly.restart()
            NumberAnimation on t { id: fly; running: false; from: 0; to: 1; duration: 1800; easing.type: Easing.InOutSine; onFinished: plane.t = -1 }
            visible: t >= 0
            x: Math.round((-50 + t * (w.bodyW + 100)) / 4) * 4; y: Math.round((150 - Math.sin(t * Math.PI) * 90 + Math.sin(t * 18) * 6) / 4) * 4
            Canvas {
                width: 36; height: 30
                Component.onCompleted: requestPaint()
                onPaint: { let g = getContext("2d"), R = ["....ww", "..wwww", "wwwwwm", "..mmmm", "....mm"]; for (let y = 0; y < 5; y++) for (let x = 0; x < 6; x++) { let k = R[y][x]; if (k === ".") continue; g.fillStyle = k === "w" ? "#fff6fa" : String(Cute.peach); g.fillRect(x * 6, y * 6, 6, 6); } }
            }
            Repeater { model: 4; Rectangle { required property int index; x: -12 - index * 12; y: 12 + Math.round(Math.sin(plane.t * 18 - index) * 2) * 2; width: 6; height: 2; color: "#fff6fa"; opacity: 0.6 - index * 0.14 } }
        }
        Column {                            // the pieces, in your order
            id: stack
            y: 268; width: parent.width; spacing: 12
            Repeater {
                model: { let all = Object.keys(w.pieces), l = (Cute.pref("sysParts") || []).filter((x, i, a) => w.pieces[x] && a.indexOf(x) === i); return l.concat(all.filter(x => l.indexOf(x) < 0)).filter(x => w.shows(x)); }
                Loader {
                    required property string modelData
                    width: 400
                    sourceComponent: ({ buttons: pButtons, light: pLight, sound: pSound, mic: pMic, music: pMusic, power: pPower })[modelData]
                }
            }
        }
        PixIcon { visible: w.doing === "lock"; x: 306; y: 120 + (w.beat % 6 < 3 ? 0 : 4); icon: "󰌾"; size: 32; color: Cute.butter }     // holds up a padlock
        Item {                              // the power keys: a little keyboard on the attic floor
            y: 268 + stack.height + 14; width: 400; height: 78
            PixBox { anchors.fill: parent; radius: 14; u: 4; color: Cute.isLight ? Cute.candy(Cute.pink, 0.42) : Cute.crust }
            Repeater { model: 4; Rectangle { required property int index; x: index % 2 ? 390 : 6; y: index > 1 ? 68 : 6; width: 4; height: 4; color: Cute.isLight ? Cute.milkLine : Cute.surface1 } }
            Repeater {
                id: offKeys
                model: w.offs
                Item {
                    id: ok
                    required property var modelData
                    required property int index
                    readonly property bool sure: w.armed === modelData.act
                    readonly property bool down: sure || om.pressed || dip.running
                    function nudge() { dip.restart(); }
                    Timer { id: dip; interval: 110 }
                    x: 14 + index * 75; y: 8; width: 72; height: 62
                    PixBox { y: 6; width: 72; height: 56; radius: 12; u: 4; color: Qt.darker(ok.modelData.tint, Cute.isLight ? 1.25 : 1.7) }     // the side of the key
                    PixBox {
                        y: ok.down ? 4 : 0; width: 72; height: 56; radius: 12; u: 4
                        color: ok.sure ? (Cute.isLight ? Cute.candy(ok.modelData.tint, 0.45) : Qt.darker(ok.modelData.tint, 1.4)) : om.containsMouse ? ok.modelData.tint : Cute.isLight ? "#fff6fa" : Cute.surface0
                        Repeater { model: ok.sure ? 12 : 0; Rectangle { required property int index; x: 4; y: 48 - index * 4; width: 64; height: 4; visible: index < Math.ceil((1 - w.left_) * 12); color: ok.modelData.tint } }      // it fills up
                        PixIcon { anchors.horizontalCenter: parent.horizontalCenter; y: 8; icon: ok.modelData.icon; size: 26; color: ok.sure || om.containsMouse ? Cute.k("#3a1f2b") : Cute.isLight ? Qt.darker(ok.modelData.tint, 1.15) : ok.modelData.tint }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; y: 35; text: w.hint === ok.modelData.act ? "hold" : ok.modelData.label; color: ok.sure || om.containsMouse ? Cute.k("#3a1f2b") : Cute.text; font { family: Cute.font; pixelSize: 15 } }
                    }
                    MouseArea { id: om; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onContainsMouseChanged: w.act = containsMouse ? ok.modelData.act : (w.act === ok.modelData.act ? "" : w.act)
                        onPressed: if (ok.modelData.ask) w.offDown(ok.index)
                        onReleased: { if (ok.modelData.ask) w.letGo(); else if (containsMouse) w.offDown(ok.index); }
                        onPositionChanged: if (pressed && !containsMouse) w.letGo()         // slide off the key to change your mind
                        onCanceled: w.letGo() }
                }
            }
        }
        Component { id: pButtons
            Item {
                id: bs
                readonly property var ids: (Cute.pref("sysButtons") || []).filter((x, i, a) => w.defs[x] && a.indexOf(x) === i).slice(0, 14)
                readonly property int cols: Math.max(1, ids.length <= 7 ? ids.length : Math.ceil(ids.length / 2))       // more than 7: two even rows
                width: 400; height: ids.length ? Math.ceil(ids.length / 7) * 58 + 12 : 0
                Repeater {
                    model: bs.ids
                    Round {
                        required property string modelData
                        required property int index
                        readonly property var d: w.defs[modelData]
                        readonly property int row: Math.floor(index / bs.cols)
                        readonly property int mates: Math.min(bs.cols, bs.ids.length - row * bs.cols)
                        x: Math.round((400 - mates * 50 - (mates - 1) * 8.3) / 2 + index % bs.cols * 58.3); y: row * 58
                        on: w.lit(modelData); icon: on || !d.none ? d.icon : d.none; label: d.label; tint: d.tint; act: !!(d.go || d.ipc || d.page); onTapped: w.press(modelData)
                    }
                }
                Text { anchors.horizontalCenter: parent.horizontalCenter; y: parent.height - 8; text: w.over; color: Cute.subtext; font { family: Cute.font; pixelSize: 13 } }
            } }
        Component { id: pLight; CuteSlider { width: 400; icon: "󰃠"; tint: Cute.butter; least: 0.02; value: w.light; onMoved: v => { w.light = v; if (!litSoon.running) litSoon.start(); } } }
        Component { id: pSound; CuteSlider {
            width: 400; icon: off ? "󰝟" : "󰕾"; tint: Cute.accent
            value: w.out && w.out.audio ? w.out.audio.volume : 0; off: !!w.out && !!w.out.audio && w.out.audio.muted
            onMoved: v => { if (w.out && w.out.audio) { w.out.audio.volume = v; if (v > 0) w.out.audio.muted = false; } }
            onIconTapped: if (w.out && w.out.audio) w.out.audio.muted = !w.out.audio.muted
        } }
        Component { id: pMic; CuteSlider {
            width: 400; icon: off ? "󰍭" : "󰍬"; tint: Cute.mauve
            value: w.mic && w.mic.audio ? w.mic.audio.volume : 0; off: !!w.mic && !!w.mic.audio && w.mic.audio.muted
            onMoved: v => { if (w.mic && w.mic.audio) { w.mic.audio.volume = v; if (v > 0) w.mic.audio.muted = false; } }
            onIconTapped: if (w.mic && w.mic.audio) w.mic.audio.muted = !w.mic.audio.muted
        } }
        Component { id: pMusic; Item {
            width: 400; height: 52
            PixBox { anchors.fill: parent; radius: 14; color: Cute.isLight ? Cute.k("#fff0f5") : Qt.alpha(Cute.wash, 0.07) }
            Rectangle { x: 8; y: 8; width: 36; height: 36; color: Cute.surface1
                PixSprite { anchors.centerIn: parent; art: "note"; c: 3; accent: Cute.peach; visible: art_.status !== Image.Ready }
                Image { id: art_; anchors.fill: parent; source: w.song ? w.song.trackArtUrl || "" : ""; sourceSize { width: 18; height: 18 } smooth: false; asynchronous: true; fillMode: Image.PreserveAspectCrop } }
            Text { x: 54; y: 7; width: 210; elide: Text.ElideRight; textFormat: Text.PlainText; text: w.song ? w.song.trackTitle || "something" : "nothing playing"; color: Cute.text; font { family: Cute.soft; pixelSize: 15; weight: Font.DemiBold } }
            Text { x: 54; y: 27; width: 210; elide: Text.ElideRight; textFormat: Text.PlainText; text: w.song ? w.song.trackArtist || "" : "put on a song you like"; color: Cute.subtext; font { family: Cute.soft; pixelSize: 12 } }
            MouseArea { width: 270; height: 52; cursorShape: Qt.PointingHandCursor; onClicked: Panels.open("music") }
            Row { x: 276; y: 6
                CuteIcon { size: 40; icon: "󰒮"; usable: !!w.song && w.song.canGoPrevious; onTapped: w.song.previous() }
                CuteIcon { size: 40; icon: w.song && w.song.isPlaying ? "󰏤" : "󰐊"; usable: !!w.song; onTapped: w.song.togglePlaying() }
                CuteIcon { size: 40; icon: "󰒭"; usable: !!w.song && w.song.canGoNext; onTapped: w.song.next() } }
        } }
        Component { id: pPower; Item { width: 400; height: 30
            Row {
                anchors.horizontalCenter: parent.horizontalCenter; spacing: 6
                Repeater {
                    model: [{ p: PowerProfile.PowerSaver, t: "saver" }, { p: PowerProfile.Balanced, t: "balanced" }, { p: PowerProfile.Performance, t: "fast" }].filter(x => x.p !== PowerProfile.Performance || PowerProfiles.hasPerformanceProfile)
                    CuteChip { required property var modelData; text: modelData.t; tint: w.tint; on: PowerProfiles.profile === modelData.p; onTapped: PowerProfiles.profile = modelData.p }
                }
            } } }
    }

    Page {
        name: "edit"; side: 1
        SysEdit { id: editor; width: 400; height: 506; cat: w.defs; pieces: w.pieces; tint: w.tint; alive: w.shown; onBack: w.turn("home") }
    }
    Page {                                  // screen time (ScreenTime.qml): today's apps as pixel bars, and the week
        name: "time"; side: 1
        readonly property var day: w.page === "time" ? ScreenTime.today() : ({})
        readonly property var apps: ScreenTime.top(day, 6)
        readonly property var wk: w.page === "time" ? ScreenTime.week() : []
        readonly property real most: Math.max(1, ...wk.map(x => x.secs))
        readonly property var hues: [Cute.pink, Cute.mint, Cute.butter, Cute.mauve, Cute.peach, Cute.accent]
        id: tp
        CuteIcon { size: 44; icon: "󰅁"; onTapped: w.turn("home") }
        Text { x: 54; y: 8; text: "screen time"; color: Cute.text; font { family: Cute.font; pixelSize: 21 } }
        Text { anchors.right: parent.right; y: 12; text: "today " + w.span(ScreenTime.total(tp.day)); color: Cute.subtext; font { family: Cute.font; pixelSize: 15 } }
        Text { visible: !tp.apps.length; anchors.horizontalCenter: parent.horizontalCenter; y: 140; text: "nothing counted yet today ♡"; color: Cute.subtext; font { family: Cute.font; pixelSize: 15 } }
        Column {
            y: 62; width: parent.width; spacing: 8
            Repeater {
                model: tp.apps
                Item {
                    id: ar
                    required property var modelData
                    required property int index
                    width: parent.width; height: 34
                    Image { y: 3; width: 28; height: 28; source: ScreenTime.icon(ar.modelData.id); sourceSize { width: 56; height: 56 } smooth: false; asynchronous: true }
                    Text { x: 38; y: 0; width: 200; elide: Text.ElideRight; text: ScreenTime.name(ar.modelData.id).toLowerCase(); color: Cute.text; font { family: Cute.font; pixelSize: 14 } }
                    Text { anchors.right: parent.right; y: 0; text: w.span(ar.modelData.secs); color: Cute.subtext; font { family: Cute.font; pixelSize: 13 } }
                    Row {                   // the bar, in 8 px blocks
                        x: 38; y: 20; spacing: 2
                        Repeater {
                            model: Math.min(33, Math.max(1, Math.round(ar.modelData.secs / tp.apps[0].secs * 33)))
                            Rectangle { width: 8; height: 10; color: tp.hues[ar.index % 6] }
                        }
                    }
                }
            }
        }
        Text { x: 0; y: 326; text: "this week"; color: Cute.text; font { family: Cute.font; pixelSize: 17 } }
        Row {
            x: 6; y: 352; spacing: 20
            Repeater {
                model: tp.wk
                Item {
                    id: wd
                    required property var modelData
                    required property int index
                    width: 36; height: 146
                    readonly property int blocks: modelData.secs ? Math.min(10, Math.max(1, Math.round(modelData.secs / tp.most * 10))) : 0   // capped: for a moment `most` is still old (1), which asked for ~85,000 blocks and froze the panel for 6 s
                    Column {
                        anchors.bottom: lbl.top; anchors.bottomMargin: 4; anchors.horizontalCenter: parent.horizontalCenter; spacing: 2
                        Repeater { model: wd.blocks; Rectangle { width: 24; height: 8; color: wd.index === 6 ? Cute.pink : Cute.mauve } }
                    }
                    Text { id: lbl; anchors.bottom: hrs.top; anchors.horizontalCenter: parent.horizontalCenter; text: wd.modelData.label; color: wd.index === 6 ? Cute.pink : Cute.subtext; font { family: Cute.font; pixelSize: 12 } }
                    Text { id: hrs; anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter; text: wd.modelData.secs >= 3600 ? (wd.modelData.secs / 3600).toFixed(1) + "h" : Math.round(wd.modelData.secs / 60) + "m"; color: Cute.subtext; font { family: Cute.font; pixelSize: 11 } }
                }
            }
        }
    }

    Page {
        name: "notes"; side: 1
        CuteIcon { size: 44; icon: "󰅁"; onTapped: w.turn("home") }
        Text { x: 54; y: 8; text: "notifications"; color: Cute.text; font { family: Cute.font; pixelSize: 21 } }
        CuteChip { visible: w.notes.length > 0; anchors.right: parent.right; y: 8; text: "clear all"; onTapped: Notes.clear() }
        PixSprite { visible: w.notes.length === 0; art: "ghost"; c: 7; x: 130; y: 160; body: Cute.pink; mood: "happy" }
        Text { visible: w.notes.length === 0; anchors.horizontalCenter: parent.horizontalCenter; y: 312; text: "all caught up!"; color: Cute.subtext; font { family: Cute.font; pixelSize: 17 } }
        ListView {
            id: nl
            y: 58; width: parent.width; height: parent.height - 58
            clip: true; spacing: 8; boundsBehavior: Flickable.StopAtBounds
            model: ScriptModel { values: w.notes; objectProp: "uid" }
            removeDisplaced: Transition { NumberAnimation { property: "y"; duration: 160 } }
            delegate: Item {
                id: n
                required property var modelData
                width: nl.width; height: Math.max(58, tx.height + 20)
                PixBox { anchors.fill: parent; radius: 12; color: Qt.alpha(n.modelData.urgent ? Cute.accent : Cute.text, n.modelData.urgent ? 0.22 : nm.containsMouse ? 0.11 : 0.06) }
                MouseArea { id: nm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { w.close(); Notes.activate(n.modelData.uid); } }
                Rectangle {
                    x: 10; y: 10; width: 38; height: 38; color: Cute.surface1
                    Text { anchors.centerIn: parent; visible: pic.status !== Image.Ready; text: (n.modelData.app || "?").charAt(0).toLowerCase(); color: w.tint; font { family: Cute.font; pixelSize: 18 } }
                    Image { id: pic; anchors.fill: parent; asynchronous: true; sourceSize { width: 76; height: 76 } fillMode: Image.PreserveAspectCrop
                        source: { let i = String(n.modelData.icon || ""); return !i ? "" : i.startsWith("image:") ? i : i.startsWith("/") ? "file://" + i : i.startsWith("file:") ? i : Quickshell.iconPath(i, true); } }
                }
                Column {
                    id: tx
                    x: 58; y: 10; width: parent.width - 94
                    Text { width: parent.width; elide: Text.ElideRight; text: n.modelData.title || n.modelData.app; textFormat: Text.PlainText; color: Cute.text; font { family: Cute.soft; pixelSize: 15; weight: Font.DemiBold } }
                    Text { visible: text !== ""; width: parent.width; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight; text: n.modelData.body; textFormat: Text.PlainText; color: Cute.subtext; font { family: Cute.soft; pixelSize: 13 } }
                    Text { width: parent.width; elide: Text.ElideRight; text: n.modelData.app + " · " + w.ago(n.modelData.time); textFormat: Text.PlainText; color: Qt.alpha(Cute.subtext, 0.65); font { family: Cute.soft; pixelSize: 12 } }
                }
                CuteIcon { anchors { right: parent.right; rightMargin: 4 } y: 4; size: 30; icon: "󰅖"; opacity: nm.containsMouse || hv.hovered ? 1 : 0.35; onTapped: { Notes.dismiss(n.modelData.uid); } HoverHandler { id: hv } }
            }
        }
    }
}
