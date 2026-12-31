// "make it yours", the ghost's dress-up corner: what the system panel (Super+B) shows. Buttons stand on shelves (the rest is in the toy chest), sliders are drawers, the ghost picks a portrait and a paint jar.
// Everything is saved at once in me.json (Cute.pref): sysButtons, sysParts, sysHide, sysHue, sysWho.
import QtQuick
import Quickshell

Item {
    id: e
    property var cat: ({})              // every button there is: id -> { icon, name, tint }
    property var pieces: ({})           // every slider / row: id -> { icon, name, tint }
    property color tint: Cute.pink
    property string tab: "buttons"
    property bool alive: true
    signal back()
    readonly property int most: 14
    function clean(l, all) { return (l || []).filter((x, i, a) => all[x] && a.indexOf(x) === i); }
    property var btns: clean(Cute.pref("sysButtons"), cat)
    property var parts: { let l = clean(Cute.pref("sysParts"), pieces); return l.concat(Object.keys(pieces).filter(x => l.indexOf(x) < 0)); }
    readonly property var hide: Cute.pref("sysHide") || []
    readonly property var rest: Object.keys(cat).filter(x => btns.indexOf(x) < 0)
    function moved(l, from, to) { let r = l.slice(), x = r.splice(from, 1)[0]; r.splice(to, 0, x); return r; }
    function saveBtns(l) { btns = l; Cute.setPref("sysButtons", l); }
    function add(id) { if (btns.length >= most) { full.restart(); Cute.sfx("bad"); return; } Cute.sfx("on"); helper.say(["ooh, nice!", "good one!", "yay!"][btns.length % 3]); saveBtns(btns.concat([id])); }
    function drop(id) { Cute.sfx("off"); helper.say("back in the box!"); saveBtns(btns.filter(x => x !== id)); }
    function flip(id) { let on = hide.indexOf(id) >= 0; Cute.sfx(on ? "on" : "off"); helper.say(on ? "there it is!" : "tucked away!"); Cute.setPref("sysHide", on ? hide.filter(x => x !== id) : hide.concat([id])); }
    function reset() { for (let k of ["sysButtons", "sysParts", "sysHide", "sysHue", "sysWho"]) Cute.setPref(k, Cute.meDefaults[k]); btns = clean(Cute.pref("sysButtons"), cat); parts = Cute.pref("sysParts").slice(); Cute.sfx("ok"); helper.say("all tidy again!"); }
    Timer { id: full; interval: 2200; onRunningChanged: if (running) helper.say("it's full!") }
    // the furniture's colours
    readonly property color wall: Cute.isLight ? Cute.milk : Qt.tint(Cute.base, Qt.alpha(Cute.mauve, 0.05))
    readonly property color wood: Cute.isLight ? (Cute.room ? "#93bdf8" : "#ff9dbf") : Qt.tint(Cute.surface1, Qt.alpha(Cute.mauve, 0.34))
    readonly property color edge: Cute.isLight ? (Cute.room ? "#6b9deb" : "#f27ba6") : Qt.tint(Cute.surface0, Qt.alpha(Cute.mauve, 0.16))
    readonly property color deep: Cute.isLight ? Cute.k("#ffd9e6") : Qt.tint(Cute.crust, Qt.alpha(Cute.mauve, 0.03))
    readonly property color sign: Cute.isLight ? "#ffffff" : "#fff6fa"
    readonly property color ink: Cute.k("#3a1f2b")
    readonly property string who: ["ghost", "cat", "frog"].indexOf(Cute.pref("sysWho")) >= 0 ? Cute.pref("sysWho") : "ghost"
    readonly property color hue: { let h = Cute.pref("sysHue"); return h !== "auto" && Cute[h] ? Cute[h] : Cute.pink; }
    property int tick: 0
    Timer { running: e.alive && e.visible; repeat: true; interval: 450; onTriggered: e.tick++ }

    Item {                              // the room: heart wallpaper, floor, a string of lights
        x: -12; y: -10; width: parent.width + 24; height: parent.height + 20
        PixBox { anchors.fill: parent; radius: 22; color: e.wall }
        Canvas {
            anchors.fill: parent; renderStrategy: Canvas.Immediate
            readonly property string key: [width, height, e.wall, e.edge].join()
            onKeyChanged: requestPaint()
            onPaint: {
                let g = getContext("2d"), W = width, H = height; g.clearRect(0, 0, W, H);
                g.fillStyle = String(Cute.isLight ? Cute.milkLit : Qt.lighter(e.wall, 1.13));
                for (let y = 26, k = 0; y < H - 70; y += 40, k++) for (let x = 20 + k % 2 * 28; x < W - 20; x += 56) { g.fillRect(x, y, 4, 4); g.fillRect(x + 8, y, 4, 4); g.fillRect(x - 2, y + 4, 16, 4); g.fillRect(x + 2, y + 8, 8, 4); g.fillRect(x + 4, y + 12, 4, 2); }
                g.fillStyle = String(e.edge); g.fillRect(4, H - 34, W - 8, 4);
                g.fillStyle = String(e.deep); g.fillRect(4, H - 30, W - 8, 18);
            }
        }
    }
    Repeater {                          // fairy lights on the rope that carries the flags
        model: 23
        Rectangle { required property int index; readonly property int sag: Math.round(Math.sin(index / 22 * Math.PI) * 3) * 2; x: index * 18; y: 50 + sag; width: 18; height: 2; color: Qt.alpha(Cute.text, 0.35)
            Rectangle { visible: index % 2 === 1 && (index < 5 || index > 17); x: 6; y: 2; width: 6; height: 8; color: [Cute.butter, Cute.mint, Cute.pink, Cute.mauve][(index >> 1) % 4]; opacity: (e.tick + index) % 4 < 2 ? 1 : 0.4 } }
    }
    CuteIcon { size: 44; y: -2; icon: "󰅁"; onTapped: e.back() }
    Item {                              // the helper: whoever lives in your panel, with a paintbrush
        id: helper
        x: 48; y: 4
        property string said: ""
        property bool glad: false
        property bool jump: false
        function say(t) { said = t; glad = true; jump = true; land.restart(); quiet.restart(); }
        Timer { id: land; interval: 140; onTriggered: helper.jump = false }
        Timer { id: quiet; interval: 2200; onTriggered: { helper.said = ""; helper.glad = false; } }
        PixSprite { id: hs; y: 38 - height - (helper.jump ? 6 : e.tick % 4 < 2 ? 0 : 2); art: e.who; c: 2; body: e.hue; alive: e.alive && e.visible; mood: helper.glad || board.held || shelf.held ? "happy" : "awake"; look: 1
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { Cute.sfx("tap"); helper.say({ ghost: "boo!", cat: "meow!", frog: "ribbit!" }[e.who]); } } }
        Item { x: 40; y: helper.glad ? 8 : 14      // paintbrush
            Rectangle { x: 2; y: 8; width: 4; height: 16; color: Cute.butter } Rectangle { y: 4; width: 8; height: 4; color: Cute.mauve } Rectangle { y: -4; width: 8; height: 8; color: Cute.accent } Rectangle { x: 2; y: -8; width: 4; height: 4; color: Cute.accent } }
        PixBox { x: 58; y: 4; width: speech.implicitWidth + 24; height: 32; radius: 10; u: 4; color: e.sign
            Rectangle { x: -4; y: 14; width: 4; height: 8; color: e.sign }
            Text { id: speech; anchors.centerIn: parent; text: board.held || shelf.held ? "where to?" : helper.said || "make it yours!"; color: e.ink; font { family: Cute.font; pixelSize: 17 } } }
    }
    CuteChip { anchors.right: parent.right; y: 8; text: "start over"; onTapped: e.reset() }
    Row { y: 56; anchors.horizontalCenter: parent.horizontalCenter; spacing: 10      // flags on the rope
        Repeater { model: ["buttons", "sliders", "ghost"]
            Item { id: fl; required property string modelData; required property int index; readonly property bool on: e.tab === modelData
                width: 84; height: 32
                transform: Hop { press: fm.pressed; high: 4 }
                PixBox { anchors.fill: parent; anchors.topMargin: fl.on ? 0 : 2; radius: 8; u: 4; color: fl.on ? [Cute.mint, Cute.butter, Cute.pink][fl.index] : Cute.isLight ? "#ffffff" : e.edge }
                Rectangle { x: 14; y: -6; width: 6; height: 12; color: Cute.butter } Rectangle { x: 64; y: -6; width: 6; height: 12; color: Cute.butter }
                Text { anchors.centerIn: parent; anchors.verticalCenterOffset: 2; text: fl.modelData; color: fl.on ? Cute.crust : Cute.text; font { family: Cute.font; pixelSize: 15 } }
                MouseArea { id: fm; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { Cute.click(); e.tab = fl.modelData; } } } } }
    component Heart: PixSprite { art: "heart"; c: 2; body: Cute.accent; accent: Cute.accent }

    component Tile: Item {              // a button and its name
        id: t
        property var it: ({})
        property bool lit: true
        property bool up: false
        property bool onWood: false
        width: 57; height: 66
        PixBox { x: 5; y: t.up ? -4 : 0; width: 46; height: 46; radius: 14; color: t.lit ? t.it.tint || e.tint : Cute.isLight ? "#ffffff" : Qt.tint(e.wall, Qt.alpha("#ffffff", 0.13)); line: t.up ? Cute.text : "transparent"
            PixIcon { anchors.centerIn: parent; icon: t.it.icon || ""; size: 26; color: t.lit ? Cute.crust : Cute.text } }
        Text { anchors.horizontalCenter: parent.horizontalCenter; y: 48; text: t.it.name || ""; color: t.onWood ? (Cute.isLight ? e.ink : "#fff6fa") : Cute.isLight ? Cute.text : "#f3e0ee"; visible: !t.up; font { family: Cute.font; pixelSize: 12 } }
    }

    // ---- buttons
    Item {
        visible: e.tab === "buttons"
        y: 92; width: parent.width
        Item {
            id: board
            objectName: "board"
            y: 12; width: 400; height: 134
            property string held: ""
            Repeater { model: 2; Item { required property int index; y: index * 66 + 46; x: -4      // two shelves
                Rectangle { width: 408; height: 16; color: e.wood } Rectangle { width: 408; height: 2; color: Qt.lighter(e.wood, 1.15) } Rectangle { y: 16; width: 408; height: 4; color: e.edge }
                Repeater { model: [2, 402]; Rectangle { required property int modelData; x: modelData; y: 2; width: 4; height: 4; color: Cute.butter } } } }
            Repeater { model: e.most; Rectangle { required property int index; visible: index >= e.btns.length; x: index % 7 * 57 + 22; y: Math.floor(index / 7) * 66 + 34; width: 12; height: 12; color: Cute.isLight ? Qt.alpha(Cute.rest, 0.7) : Qt.alpha(Cute.text, 0.12) } }
            Repeater {
                model: ScriptModel { values: e.btns }
                Tile {
                    id: b
                    required property string modelData
                    required property int index
                    it: e.cat[modelData] || ({}); onWood: true; up: board.held === modelData; z: up ? 5 : 0
                    property real gx: 0
                    property real gy: 0
                    x: up ? gx : index % 7 * 57; y: up ? gy : Math.floor(index / 7) * 66
                    Behavior on x { enabled: !b.up; NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                    Behavior on y { enabled: !b.up; NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                }
            }
            MouseArea {                 // one for the whole board, so a tile can change places while you hold it
                anchors.fill: parent
                cursorShape: board.held ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                property string on: ""
                property real sx: 0
                property real sy: 0
                function slot(x, y) { return Math.max(0, Math.min(1, Math.floor(y / 66))) * 7 + Math.max(0, Math.min(6, Math.floor(x / 57))); }
                function place(m) { for (let i = 0; i < board.children.length; i++) { let k = board.children[i]; if (k.modelData === board.held && k.gx !== undefined) { k.gx = m.x - 28; k.gy = m.y - 24; } } }
                onPressed: m => { on = e.btns[slot(m.x, m.y)] || ""; sx = m.x; sy = m.y; }
                onPositionChanged: m => {
                    if (!on) return;
                    if (!board.held) { if (Math.hypot(m.x - sx, m.y - sy) < 8) return; board.held = on; Cute.sfx("tick"); }
                    place(m);
                    let to = Math.min(slot(m.x, m.y), e.btns.length - 1), from = e.btns.indexOf(on);
                    if (to !== from) { e.btns = e.moved(e.btns, from, to); Cute.sfx("tick"); }
                }
                onReleased: { if (board.held) { board.held = ""; e.saveBtns(e.btns); } else if (on) e.drop(on); on = ""; }
                onCanceled: { board.held = ""; on = ""; }
            }
        }
        Item {                          // the toy chest
            x: -6; y: 160; width: 412; height: 254
            PixBox { y: 14; width: parent.width; height: parent.height - 14; radius: 14; u: 4; color: e.wood; line: e.edge }
            PixBox { x: 6; y: 28; width: parent.width - 12; height: parent.height - 40; radius: 10; u: 4; color: e.deep }
            Repeater { model: [[0, 14], [388, 14], [0, 230], [388, 230]]; PixBox { required property var modelData; x: modelData[0]; y: modelData[1]; width: 24; height: 24; radius: 8; u: 4; color: Cute.butter; Rectangle { anchors.centerIn: parent; width: 4; height: 4; color: e.ink } } }
            PixBox { anchors.horizontalCenter: parent.horizontalCenter; width: chestT.implicitWidth + 52; height: 28; radius: 8; u: 4; color: e.sign
                Heart { x: 8; y: 7 } Heart { x: parent.width - 22; y: 7 }
                Text { id: chestT; anchors.centerIn: parent; text: "toy chest"; color: e.ink; font { family: Cute.font; pixelSize: 14 } } }
        }
        Grid {
            objectName: "more"
            y: 194; columns: 7
            Repeater { model: e.rest
                Tile { id: m; required property string modelData; it: e.cat[modelData] || ({}); lit: false
                    transform: Hop { press: mm.pressed }
                    MouseArea { id: mm; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: e.add(m.modelData) } } }
        }
    }

    // ---- sliders and rows
    Item {
        id: shelf
        objectName: "shelf"
        visible: e.tab === "sliders"
        y: 92; width: parent.width; height: 24 + e.parts.length * 58
        property string held: ""
        property real gy: 0
        PixBox { x: -8; y: 20; width: 416; height: e.parts.length * 58 + 4; radius: 14; u: 4; color: e.wood; line: e.edge }      // the dresser
        Repeater { model: [10, 366]; Rectangle { required property int modelData; x: modelData; y: 24 + e.parts.length * 58; width: 24; height: 24; color: e.edge } }
        Repeater {
            model: ScriptModel { values: e.parts }
            Item {
                id: p
                required property string modelData
                required property int index
                readonly property var it: e.pieces[modelData] || ({})
                readonly property bool on: e.hide.indexOf(modelData) < 0
                readonly property bool up: shelf.held === modelData
                width: 400; height: 50; z: up ? 5 : 0
                y: up ? shelf.gy : 26 + index * 58
                Behavior on y { enabled: !p.up; NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                PixBox { anchors.fill: parent; radius: 10; u: 4; color: p.up ? Qt.tint(e.deep, Qt.alpha(e.tint, 0.35)) : p.on ? (Cute.isLight ? "#fff6fa" : Qt.tint(e.deep, Qt.alpha(e.wood, 0.45))) : e.deep; line: p.up ? e.tint : e.edge }
                Repeater { model: 2; Rectangle { required property int index; x: 16; y: 18 + index * 8; width: 14; height: 4; color: Cute.butter; opacity: p.on ? 1 : 0.45 } }      // handle
                PixIcon { x: 42; anchors.verticalCenter: parent.verticalCenter; icon: p.it.icon || ""; size: 24; color: p.on ? p.it.tint || e.tint : Cute.subtext; opacity: p.on ? 1 : 0.5 }
                Text { x: 82; anchors.verticalCenter: parent.verticalCenter; text: p.it.name || ""; color: p.on ? Cute.text : Cute.subtext; opacity: p.on ? 1 : 0.6; font { family: Cute.font; pixelSize: 17 } }
                PixBox { x: 326; y: 11; width: 56; height: 28; radius: 10; color: p.on ? p.it.tint || e.tint : Cute.isLight ? Qt.alpha(Cute.rest, 0.7) : Qt.alpha(Cute.text, 0.14)
                    PixSprite { art: "heart"; c: 3; body: p.on || Cute.isLight ? "#ffffff" : Cute.subtext; accent: body; x: p.on ? 30 : 5; y: 4; Behavior on x { NumberAnimation { duration: 120 } } } }
            }
        }
        MouseArea {
            y: 26; width: 400; height: e.parts.length * 58
            cursorShape: shelf.held ? Qt.ClosedHandCursor : Qt.PointingHandCursor
            property string on: ""
            property real sy: 0
            function slot(y) { return Math.max(0, Math.min(e.parts.length - 1, Math.floor(y / 58))); }
            onPressed: m => { on = e.parts[slot(m.y)]; sy = m.y; }
            onPositionChanged: m => {
                if (!shelf.held) { if (!on || Math.abs(m.y - sy) < 8) return; shelf.held = on; Cute.sfx("tick"); }
                shelf.gy = Math.max(20, Math.min(height, m.y)) ;
                let to = slot(m.y), from = e.parts.indexOf(on);
                if (to !== from) { e.parts = e.moved(e.parts, from, to); Cute.sfx("tick"); }
            }
            onReleased: { if (shelf.held) { shelf.held = ""; Cute.setPref("sysParts", e.parts); } else if (on) e.flip(on); on = ""; }
            onCanceled: { shelf.held = ""; on = ""; }
        }
    }

    // ---- who lives here, and in what colour
    Item {
        visible: e.tab === "ghost"
        y: 108; width: parent.width
        readonly property string who: Cute.pref("sysWho")
        readonly property string hue: Cute.pref("sysHue")
        id: g
        Text { text: "who shows your battery?"; color: Cute.text; font { family: Cute.font; pixelSize: 14 } }
        Row { y: 30; spacing: 14
            Repeater { model: ["ghost", "cat", "frog"]
                Item { id: ch; required property string modelData; readonly property bool on: g.who === modelData; width: 124; height: 122
                    transform: Hop { press: cm.pressed }
                    Rectangle { x: 60; y: -6; width: 4; height: 4; color: Cute.butter }                                  // nail and string
                    Repeater { model: 6; Rectangle { required property int index; x: 60 - index * 6; y: -2 + index * 2; width: 6; height: 2; color: Qt.alpha(Cute.text, 0.5) } } Repeater { model: 6; Rectangle { required property int index; x: 60 + index * 6; y: -2 + index * 2; width: 6; height: 2; color: Qt.alpha(Cute.text, 0.5) } }
                    PixBox { y: 10; width: 124; height: 108; radius: 10; u: 4; color: ch.on ? Cute.butter : e.wood; line: ch.on ? e.ink : e.edge }
                    Rectangle { x: 10; y: 20; width: 104; height: 88; color: ch.on ? (Cute.isLight ? Cute.k("#ffe4ec") : Qt.tint("#3a2f6e", Qt.alpha(Cute.mauve, 0.25))) : e.deep }
                    Repeater { model: ch.on ? [[22, 30], [96, 36], [30, 60], [100, 66]] : []; Rectangle { required property var modelData; required property int index; x: modelData[0]; y: modelData[1]; width: 4; height: 4; color: Cute.isLight ? Cute.accent : Cute.butter; opacity: (e.tick + index) % 3 ? 0.9 : 0.25 } }
                    PixSprite { anchors.horizontalCenter: parent.horizontalCenter; y: 104 - height - (ch.on && e.tick % 2 ? 4 : 0); art: ch.modelData; c: 4; body: g.hue === "auto" ? Cute.pink : Cute[g.hue]; mood: ch.on ? "happy" : "awake"; alive: e.alive && g.visible }
                    PixSprite { visible: ch.on; art: "bow"; c: 3; body: Cute.accent; accent: Cute.pink; x: 62 - width / 2; y: 4 }
                    MouseArea { id: cm; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { Cute.sfx("on"); Cute.setPref("sysWho", ch.modelData); helper.say({ ghost: "boo! it's me", cat: "meow! hi", frog: "ribbit! hello" }[ch.modelData]); } } } } }
        Text { y: 180; text: "its colour"; color: Cute.text; font { family: Cute.font; pixelSize: 14 } }
        Rectangle { x: -4; y: 262; width: 408; height: 8; color: e.wood } Rectangle { x: -4; y: 270; width: 408; height: 4; color: e.edge }      // the paint shelf
        Row { y: 202; spacing: 11
            Repeater { model: ["auto", "pink", "accent", "peach", "butter", "mint", "mauve"]
                Item { id: sw; required property string modelData; required property int index; readonly property bool on: g.hue === modelData; width: 47; height: 60
                    transform: Hop { press: sm.pressed }
                    Item { y: sw.on ? -4 : 0; width: 47; height: 60; Behavior on y { NumberAnimation { duration: 100 } }
                        PixBox { y: 12; width: 47; height: 48; radius: 10; u: 4; color: Cute.isLight ? "#ffffff" : Qt.tint(e.wall, Qt.alpha("#ffffff", 0.22)) }        // glass
                        Rectangle { visible: sw.index > 0; x: 4; y: 24; width: 39; height: 32; color: sw.index ? Cute[sw.modelData] : "transparent" }
                        Row { visible: !sw.index; x: 4; y: 24; Repeater { model: [Cute.pink, Cute.mint, Cute.accent]; Rectangle { required property color modelData; width: 13; height: 32; color: modelData } } }
                        Rectangle { x: 8; y: 16; width: 4; height: 28; color: "#ffffff"; opacity: 0.55 }
                        PixBox { x: 4; y: 4; width: 39; height: 12; radius: 4; u: 4; color: sw.on ? Cute.butter : e.edge }                                                    // lid
                        Rectangle { visible: sw.on; x: 15; y: 32; width: 18; height: 18; color: "#ffffff" } Heart { visible: sw.on; x: 17; y: 34 }
                    }
                    MouseArea { id: sm; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { Cute.sfx("tick"); Cute.setPref("sysHue", sw.modelData); helper.say(sw.index ? "so pretty!" : "surprise me!"); } } } } }
        Text { y: 298; text: "around it"; color: Cute.text; font { family: Cute.font; pixelSize: 14 } }
        Row { y: 324; spacing: 8
            Repeater { model: [["face", "my picture"], ["bell", "notifications"]]
                CuteChip { required property var modelData; text: modelData[1]; on: e.hide.indexOf(modelData[0]) < 0; tint: e.tint; onTapped: e.flip(modelData[0]) } } }
    }
}
