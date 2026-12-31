import QtQuick

// Two clean-ups in one card. "twins": files that are exactly the same, and how much room that takes. "spring": big files nobody
// touched for months. Nothing is ticked by itself, and only what you tick goes to the Trash (Ctrl+Z brings it back).
Dialog {
    id: s
    property var bw
    property string mode: "twins"
    property string dir: ""
    property bool busy: false
    property real p: 0
    property string f: ""
    property var proc: null
    property var found: []                         // twins: groups; spring: files
    property real room: 0
    property int more: 0
    property int months: 6
    property var ticked: ({})
    property int run: 0
    readonly property bool twins: mode === "twins"
    title: twins ? "twins" : "spring cleaning"
    art: twins ? "bunny" : "hedgehog"
    artBody: twins ? Cute.pink : Cute.butter
    cardWidth: 720
    function show(m, d) {
        mode = m; dir = d; found = []; ticked = {}; room = 0; more = 0; p = 0; f = ""; busy = true; open = true; list.contentY = 0;
        let me = ++run;
        proc = Store.call([m === "twins" ? "twins" : "dusty", d, Store.settings.hidden ? "1" : "0"], r => {
            if (me !== s.run) return;
            s.busy = false; s.proc = null;
            if (!r.ok) { s.found = []; return; }
            s.found = m === "twins" ? r.groups : r.items; s.room = r.room || 0; s.more = r.more;
        }, l => { if (me === s.run && l.p !== undefined) { s.p = l.p; s.f = l.f || ""; } });
        Qt.callLater(() => keys.forceActiveFocus());
    }
    onClosed: { run++; if (proc) { proc.signal(15); proc = null; } busy = false; found = []; ticked = {}; }
    readonly property var rows: {
        if (twins) {
            let l = [];
            for (let i = 0; i < found.length; i++) { l.push({ g: i, s: found[i].s, n: found[i].files.length }); for (let x of found[i].files) l.push({ p: x.p, m: x.m, s: found[i].s, of: i }); }
            return l;
        }
        let lim = Date.now() - months * 30.44 * 86400000;
        return found.filter(x => x.m < lim);
    }
    readonly property var chosen: rows.filter(x => x.p && ticked[x.p])
    readonly property real gain: chosen.reduce((a, x) => a + x.s, 0)
    function lastOne(x) { return x.of !== undefined && !ticked[x.p] && found[x.of].files.filter(y => !ticked[y.p]).length < 2; }
    function tick(x) {
        if (lastOne(x)) { bw.say("one of them has to stay!", "awake"); return; }
        let t = Object.assign({}, ticked); if (t[x.p]) delete t[x.p]; else t[x.p] = true; ticked = t;
    }
    function oldestStay() { let t = {}; for (let g of found) for (let i = 1; i < g.files.length; i++) t[g.files[i].p] = true; ticked = t; }
    function go() { let l = chosen.map(x => x.p); if (!l.length) return; close(); Store.toTrash(l); }
    Item { id: keys; width: 1; height: 1; focus: true; Keys.onEscapePressed: s.close() }

    Item {
        width: parent.width; height: 34
        Text {
            anchors.verticalCenter: parent.verticalCenter; width: parent.width - (chips.visible ? chips.width + 12 : 0) - (keepB.visible ? keepB.width + 12 : 0); elide: Text.ElideMiddle; color: Cute.peach; font { family: Cute.font; pixelSize: 15 }
            text: (s.dir === Store.home ? "Home" : s.dir.replace(Store.home + "/", "~/")) + (s.busy ? "" : s.twins ? "  ·  " + Store.sizeOf(s.room) + " taken twice" : "  ·  " + Store.sizeOf(s.rows.reduce((a, x) => a + x.s, 0)))
        }
        Row {
            id: chips
            visible: !s.twins && !s.busy; anchors { right: parent.right; verticalCenter: parent.verticalCenter } spacing: 6
            Repeater { model: [[3, "3 months"], [6, "6 months"], [12, "a year"]]; Btn { required property var modelData; small: true; text: modelData[1]; primary: s.months === modelData[0]; onClicked: { s.months = modelData[0]; list.contentY = 0; } } }
        }
        Btn { id: keepB; visible: s.twins && !s.busy && s.found.length > 0; anchors { right: parent.right; verticalCenter: parent.verticalCenter } small: true; text: s.chosen.length ? "tick none" : "keep the oldest of each"; onClicked: { if (s.chosen.length) s.ticked = {}; else s.oldestStay(); } }
    }
    Item {
        width: parent.width; height: Math.max(200, Math.min(400, s.height - 330))
        PixBox { anchors.fill: parent; radius: 10; color: Cute.isLight ? Qt.tint("#ffffff", Qt.alpha(Cute.pink, 0.22)) : Cute.mantle; line: Qt.alpha(Cute.peach, 0.35) }
        Column {                                   // looking: two of them hop along the bar
            visible: s.busy; anchors.centerIn: parent; spacing: 14; width: parent.width * 0.6
            Item {
                width: parent.width; height: 44
                PixSprite { id: walker; art: s.twins ? "bunny" : "hedgehog"; c: 3; body: s.artBody; accent: Cute.accent; mood: "happy"; x: s.p > 0.01 ? (parent.width - width) * s.p : sway.v * (parent.width - width); y: 44 - height - (hopT.up ? 5 : 0); Behavior on x { NumberAnimation { duration: 160 } } }
                QtObject { id: sway; property real v: 0 }
                Timer { id: hopT; property bool up: false; property int n: 0; running: s.busy && s.open; repeat: true; interval: 160; onTriggered: { up = !up; n = (n + 1) % 40; sway.v = n < 20 ? n / 20 : 2 - n / 20; } }
            }
            Rectangle { width: parent.width; height: 8; color: Qt.alpha(Cute.wash, 0.15); Rectangle { width: parent.width * s.p; height: 8; color: Cute.pink } }
            Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: s.f; elide: Text.ElideMiddle; textFormat: Text.PlainText; color: Cute.subtext; font { family: Cute.ui; pixelSize: 14 } }
        }
        Column {
            visible: !s.busy && s.rows.length === 0; anchors.centerIn: parent; spacing: 12
            PixSprite { anchors.horizontalCenter: parent.horizontalCenter; art: s.art; c: 4; body: s.artBody; accent: Cute.accent; mood: "happy"; alive: s.open }
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: s.twins ? "no twins here, every file is one of a kind" : "nothing dusty here, all fresh!"; color: Cute.text; font { family: Cute.ui; pixelSize: 16 } }
        }
        ListView {
            id: list
            visible: !s.busy; anchors { fill: parent; margins: 8 } clip: true; boundsBehavior: Flickable.StopAtBounds
            model: s.rows
            delegate: Item {
                id: r
                required property var modelData
                readonly property bool head: modelData.g !== undefined
                readonly property bool on: !head && s.ticked[modelData.p] === true
                readonly property string nm: head ? Store.base(s.found[modelData.g] ? s.found[modelData.g].files[0].p : "") : Store.base(modelData.p)
                readonly property bool pic: /\.(png|jpe?g|gif|webp|bmp|svg)$/i.test(nm) && !Store.showcase
                width: list.width - 10; height: head ? 52 : s.twins ? 32 : 46
                Item {
                    visible: r.head || !s.twins; x: s.twins ? 8 : 40; width: 32; height: 32; y: r.head ? 14 : 7
                    FileIcon { visible: th.status !== Image.Ready; c: 2; kind: s.bw.kindOf(r.nm, false) }
                    Image { id: th; anchors.fill: parent; source: r.pic && parent.visible ? Store.url(r.head ? (s.found[r.modelData.g] ? s.found[r.modelData.g].files[0].p : "") : r.modelData.p) : ""; sourceSize { width: 64; height: 64 } fillMode: Image.PreserveAspectCrop; asynchronous: true }
                }
                Text { visible: r.head; x: 50; y: 20; width: parent.width - 220; elide: Text.ElideMiddle; textFormat: Text.PlainText; text: r.nm; color: Cute.text; font { family: Cute.ui; pixelSize: 16 } }
                Text { visible: r.head; anchors { right: parent.right; rightMargin: 8 } y: 21; text: r.head ? r.modelData.n + " × " + Store.sizeOf(r.modelData.s) : ""; color: Cute.peach; font { family: Cute.font; pixelSize: 14 } }
                PixBox { visible: !r.head && hov.containsMouse; anchors.fill: parent; radius: 6; color: Qt.alpha(Cute.pink, 0.14) }
                Item {
                    visible: !r.head; x: s.twins ? 14 : 8; anchors.verticalCenter: parent.verticalCenter; width: 20; height: 20; opacity: !r.head && s.lastOne(r.modelData) ? 0.4 : 1
                    PixBox { anchors.fill: parent; radius: 4; color: r.on ? Cute.pink : Cute.surface0; line: r.on ? Qt.darker(Cute.crust, 1.2) : Qt.alpha(Cute.peach, 0.7) }
                    Text { visible: r.on; anchors.centerIn: parent; text: String.fromCodePoint(0xF012C); color: Cute.crust; font { family: Cute.icons; pixelSize: 14 } }
                }
                Column {
                    visible: !r.head; x: s.twins ? 46 : 82; anchors.verticalCenter: parent.verticalCenter; width: parent.width - x - (s.twins ? 130 : 210)
                    Text { visible: !s.twins; width: parent.width; elide: Text.ElideMiddle; textFormat: Text.PlainText; text: r.nm; color: Cute.text; font { family: Cute.ui; pixelSize: 15 } }
                    Text { width: parent.width; elide: Text.ElideMiddle; textFormat: Text.PlainText; text: r.head ? "" : (s.twins ? r.modelData.p : Store.dir(r.modelData.p)).replace(Store.home, "~"); color: s.twins ? Cute.text : Cute.subtext; font { family: Cute.ui; pixelSize: s.twins ? 14 : 13 } }
                }
                Text { visible: !r.head; anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter } text: r.head ? "" : s.twins ? s.bw.whenOf(r.modelData.m) : Store.sizeOf(r.modelData.s); color: s.twins ? Cute.subtext : Cute.peach; font { family: Cute.ui; pixelSize: 14 } }
                Text { visible: !r.head && !s.twins; anchors { right: parent.right; rightMargin: 84; verticalCenter: parent.verticalCenter } text: r.head ? "" : s.ago(r.modelData.m); color: Cute.subtext; font { family: Cute.ui; pixelSize: 14 } }
                MouseArea { id: hov; anchors.fill: parent; hoverEnabled: true; enabled: !r.head; cursorShape: Qt.PointingHandCursor; onClicked: s.tick(r.modelData) }
            }
        }
        Item {                                     // pixel scrollbar
            visible: list.visible && list.contentHeight > list.height; anchors { right: parent.right; rightMargin: 6; top: parent.top; bottom: parent.bottom; topMargin: 8; bottomMargin: 8 } width: 8
            Rectangle { anchors.fill: parent; color: Qt.alpha(Cute.shade, 0.4) }
            Rectangle { width: 8; color: Cute.pink; height: Math.max(24, parent.height * list.height / Math.max(1, list.contentHeight)); y: (parent.height - height) * Math.max(0, Math.min(1, list.contentY / Math.max(1, list.contentHeight - list.height))) }
            MouseArea { anchors { fill: parent; leftMargin: -6 } function to(y) { list.contentY = Math.max(0, Math.min(1, y / height)) * (list.contentHeight - list.height); } onPressed: m => to(m.y); onPositionChanged: m => { if (pressed) to(m.y); } }
        }
    }
    function ago(ms) { let m = Math.floor((Date.now() - ms) / 86400000 / 30.44); return m >= 24 ? Math.floor(m / 12) + " years ago" : m >= 12 ? "a year ago" : m + " months ago"; }
    Item {
        width: parent.width; height: 40
        Text { anchors.verticalCenter: parent.verticalCenter; text: s.chosen.length ? Store.things(s.chosen.length) + ", " + Store.sizeOf(s.gain) + " back" : s.more > 0 && !s.busy ? "and " + s.more + " smaller ones" : ""; color: Cute.text; font { family: Cute.ui; pixelSize: 15 } }
        Row {
            anchors.right: parent.right; spacing: 10
            Btn { text: s.busy ? "stop" : "done"; onClicked: s.close() }
            Btn { visible: !s.busy && s.rows.length > 0; text: "move to Trash"; primary: true; on: s.chosen.length > 0; onClicked: s.go() }
        }
    }
}
