// The evening check-in: "how was today?" Pick a mascot, say what happened if you like, and it becomes a new
// Emotion Logbook entry (through ~/.local/bin/cute-mood, from the logbook's own templates). Shows once an evening
// (from 20:30, not in focus mode); "later" asks again in an hour, "not today" skips today. Super+Shift+E opens it any time.
import QtQuick
import Quickshell
import Quickshell.Io
import "pixelui" // PIXEL

Pop {
    id: m
    title: "how was today?"
    cardWidth: 700; ears: pick ? colour(pick) : Cute.k("#ffc8e6")
    art: pick ? artOf(pick) : "moodunsure"; artBody: pick ? colour(pick) : "#ffc8e6"
    readonly property string bin: Quickshell.env("HOME") + "/.local/bin/cute-mood"
    readonly property var feelings: [
        { n: "Happy", c: "#f5dfa8" }, { n: "Sad", c: "#9fc4ff" }, { n: "Angry", c: "#ff8fb1" }, { n: "Scared", c: "#c9a0ff" },
        { n: "Surprised", c: "#ffb38f" }, { n: "Disgusted", c: "#8fdccd" }, { n: "Not Sure", c: "#ffc8e6" }]
    readonly property var asks: ({ "Happy": "yay! what made you smile?", "Sad": "aw. what made it heavy?", "Angry": "what got on your nerves?",
        "Scared": "what felt scary?", "Surprised": "ooh, what happened?!", "Disgusted": "ew, what was it?", "Not Sure": "that's okay. anything on your mind?" })
    readonly property var week: {               // this week's days, monday first
        let t = new Date(), mon = new Date(t.getFullYear(), t.getMonth(), t.getDate() - (t.getDay() + 6) % 7), a = [];
        for (let i = 0; i < 7; i++) a.push(Qt.formatDate(new Date(mon.getFullYear(), mon.getMonth(), mon.getDate() + i), "yyyy-MM-dd"));
        return a;
    }
    property string pick: ""
    property string said: ""            // a line after saving
    property bool more: false           // open the entry in Obsidian after saving
    function show() { pick = ""; said = ""; what.text = ""; tab = 0; ym = Qt.formatDate(new Date(), "yyyy-MM"); at = Qt.formatDate(new Date(), "yyyy-MM-dd"); open = true; what.forceActiveFocus(); load(); }

    // the month and days tabs: my logbook entries (cute-mood month; make-believe in showcase mode)
    property int tab: 0                         // 0 today · 1 month · 2 days
    readonly property var tabNames: ["today", "month", "days"]
    property int beat: 0                        // bumps when a tab or a month shows up: its squares, bars and cards pop in again
    onTabChanged: beat++
    onEntriesChanged: beat++
    property int cheer: 0                       // saved! the picked mochi jumps and hearts float up

    function turn(d) { tab = (tab + d + 3) % 3; Cute.sfx("tick", 0.6); if (tab === 0) what.forceActiveFocus(); else keys.forceActiveFocus(); }
    property string ym: ""                      // the month shown, "2026-12"
    property string at: ""                      // the day the cursor is on, "2026-12-16"
    property var entries: []                    // { f, d, t, text, open }, oldest first
    property int sel: 0                         // the card picked in the days tab
    function load() { lister.command = [bin, "month", ym]; lister.running = true; }
    Connections { target: Showcase; function onOnChanged() { if (m.open) m.load(); } }
    Process {
        id: lister
        stdout: StdioCollector { onStreamFinished: { try { let j = JSON.parse(text); if (j.month === m.ym) m.entries = j.entries || []; } catch (e) { m.entries = []; } } }
    }
    function colour(n) { let x = feelings.find(y => y.n === n); return x ? x.c : Cute.k("#d9c2cf"); }
    function artOf(n) { return "mood" + String(n).toLowerCase().replace("not sure", "unsure"); }
    readonly property var byDay: { let o = {}; for (let e of entries) (o[e.d] = o[e.d] || []).push(e); return o; }
    readonly property var counts: { let o = {}; for (let e of entries) o[e.f] = (o[e.f] || 0) + 1; return feelings.filter(x => o[x.n]).map(x => ({ n: x.n, c: x.c, k: o[x.n] })).sort((p, q) => q.k - p.k); }
    readonly property var newest: entries.slice().reverse()
    function shift(months) {
        let p = ym.split("-").map(Number), d = new Date(p[0], p[1] - 1 + months, 1);
        ym = Qt.formatDate(d, "yyyy-MM"); at = ym + "-01"; entries = []; sel = 0; load(); Cute.sfx("tick", 0.6);
    }
    function move(days) {                       // the cursor, inside this month
        let p = at.split("-").map(Number), d = new Date(p[0], p[1] - 1, p[2] + days);
        if (Qt.formatDate(d, "yyyy-MM") === ym) { at = Qt.formatDate(d, "yyyy-MM-dd"); Cute.sfx("tick", 0.4); }
    }
    function openDay(d) {                       // month -> that day's first card
        let i = newest.findIndex(e => e.d === d); if (i < 0) return;
        sel = i; tab = 2; keys.forceActiveFocus(); Cute.sfx("ok"); list.positionViewAtIndex(i, ListView.Beginning);
    }
    function openEntry(i) { let e = newest[i]; if (e && e.open) Quickshell.execDetached(["xdg-open", e.open]); }
    function run(a, done) { job.command = [bin].concat(a); job.then = done || null; job.running = true; }
    function save(andOpen) {
        if (!pick || job.running) return;
        more = andOpen;
        run(["write", pick, what.text], out => {
            let r = {}; try { r = JSON.parse(out); } catch (e) {}
            if (!r.ok) { m.said = "couldn't save it: " + (r.err || "something went wrong"); return; }
            if (m.more) Quickshell.execDetached(["xdg-open", r.open]);
            m.said = "saved in your logbook ♡"; Cute.sfx("ok"); m.cheer++; m.load(); bye.interval = 1800; bye.restart();
        });
    }
    Process {
        id: job
        property var then: null
        stdout: StdioCollector { onStreamFinished: if (job.then) job.then(text.trim()) }
    }
    Timer { id: bye; interval: 900; onTriggered: m.close() }

    Item {
        width: parent.width; height: m.tab === 0 ? col.y + col.height + 4 : m.tab === 1 ? 50 + Math.max(monthGrid.y + monthGrid.height, monthSide.height) + 22 : 50 + Math.min(390, Math.max(160, list.contentHeight + 4)) + 22       // each tab hugs what it shows
        Behavior on height { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
        Item {                                          // drifting hearts and sparkles, very faint
            anchors.fill: parent; clip: true
            Repeater {
                model: [{ a: "heart", x: 0.08 }, { a: "sparkle", x: 0.3 }, { a: "heart", x: 0.52 }, { a: "sparkle", x: 0.71 }, { a: "heart", x: 0.92 }]
                Item {
                    required property var modelData
                    required property int index
                    x: parent.width * modelData.x; width: 1; height: parent.height
                    MoodFloaty { going: m.open; art: parent.modelData.a; lane: parent.index; span: parent.height; anchors.horizontalCenter: parent.horizontalCenter; y: parent.height }
                }
            }
        }
        PixSprite {                                     // a little heart under the tab you're on (hidden: the tab chip shows it)
            id: tabHeart
            visible: false
            art: "heart"; c: 2; accent: Cute.accent
            y: 33
            x: chips.itemAt(m.tab) ? 24 + chips.itemAt(m.tab).x + chips.itemAt(m.tab).width / 2 - width / 2 : 24
            Behavior on x { NumberAnimation { duration: 280; easing.type: Easing.OutBack } }
            SequentialAnimation on y {
                running: m.open; loops: Animation.Infinite
                NumberAnimation { from: 33; to: 30; duration: 600; easing.type: Easing.InOutSine }
                NumberAnimation { from: 30; to: 33; duration: 600; easing.type: Easing.InOutSine }
            }
        }
        Row {                                           // today · month · days   (Tab / Shift+Tab)
            x: 24; y: 2; spacing: 8
            Repeater {
                id: chips
                model: m.tabNames
                CuteChip { required property string modelData; required property int index; text: modelData; on: m.tab === index
                    onTapped: { m.tab = index; if (index === 0) what.forceActiveFocus(); else keys.forceActiveFocus(); } }
            }
        }
        Text { anchors.right: parent.right; anchors.rightMargin: 24; y: 10; visible: Showcase.on && m.tab > 0; text: "showcase: make-believe moods"; color: Qt.alpha(m.theme.cSub, 0.75); font { family: m.theme.font; pixelSize: 12 } }
        Item {                                          // keys for the month and days tabs
            id: keys
            Keys.onPressed: e => {
                let k = e.key, done = true;
                if (k === Qt.Key_Escape) m.close();
                else if (k === Qt.Key_Tab || k === Qt.Key_Backtab) m.turn(k === Qt.Key_Tab ? 1 : -1);
                else if (k === Qt.Key_BracketLeft || k === Qt.Key_PageUp) m.shift(-1);
                else if (k === Qt.Key_BracketRight || k === Qt.Key_PageDown) m.shift(1);
                else if (m.tab === 1 && (k === Qt.Key_Left || k === Qt.Key_H)) m.move(-1);
                else if (m.tab === 1 && (k === Qt.Key_Right || k === Qt.Key_L)) m.move(1);
                else if (m.tab === 1 && (k === Qt.Key_Up || k === Qt.Key_K)) m.move(-7);
                else if (m.tab === 1 && (k === Qt.Key_Down || k === Qt.Key_J)) m.move(7);
                else if (m.tab === 1 && (k === Qt.Key_Return || k === Qt.Key_Enter)) m.openDay(m.at);
                else if (m.tab === 2 && (k === Qt.Key_Up || k === Qt.Key_K)) { m.sel = Math.max(0, m.sel - 1); list.positionViewAtIndex(m.sel, ListView.Contain); }
                else if (m.tab === 2 && (k === Qt.Key_Down || k === Qt.Key_J)) { m.sel = Math.min(m.newest.length - 1, m.sel + 1); list.positionViewAtIndex(m.sel, ListView.Contain); }
                else if (m.tab === 2 && (k === Qt.Key_Return || k === Qt.Key_Enter)) m.openEntry(m.sel);
                else done = false;
                e.accepted = done;
            }
        }
        Column {
            id: col
            opacity: m.tab === 0 ? 1 : 0; visible: opacity > 0       // fades and slides in
            Behavior on opacity { NumberAnimation { duration: 170 } }
            transform: Translate { id: colShift; y: m.tab === 0 ? 0 : 16; Behavior on y { NumberAnimation { duration: 260; easing.type: Easing.OutBack } } }
            x: 24; y: 50; width: parent.width - 48
            spacing: 16
            Row {                                       // the kitty mochis, one per feeling
                spacing: 10
                Repeater {
                    model: m.feelings
                    Item {
                        id: f
                        required property var modelData
                        required property int index
                        readonly property bool on: m.pick === modelData.n
                        onOnChanged: if (on) { squish.restart(); hearts.go(); }
                        Connections { target: m; function onCheerChanged() { if (f.on) { jump.restart(); hearts.go(); } } }
                        width: Math.floor((col.width - 60) / 7); height: 112      // seven across, always inside the card
                        opacity: m.pick && !f.on && !fm.containsMouse ? 0.6 : 1
                        Behavior on opacity { NumberAnimation { duration: 160 } }
                        transform: Translate { y: f.on ? -6 : 0; Behavior on y { NumberAnimation { duration: 200; easing.type: Easing.OutBack } } }
                        PxRect { x: 0; y: 5; width: parent.width; height: parent.height; radius: 14; color: Cute.isLight ? (f.on ? Cute.k("#d9688f") : Cute.milkLine) : Qt.alpha(Cute.k("#140812"), f.on ? 0.5 : 0.3) }
                        PxRect {
                            anchors.fill: parent; radius: 14
                            color: f.on ? f.modelData.c : Cute.isLight ? Cute.candy(f.modelData.c, fm.containsMouse ? 0.55 : 0.34) : Qt.tint(m.theme.cCard, Qt.alpha(f.modelData.c, (fm.containsMouse ? 0.5 : 0.32) * (Cute.room ? 0.4 : 1)))
                            border.width: 3; border.color: f.on ? Cute.k("#3a1f2b") : f.modelData.c
                            Behavior on color { ColorAnimation { duration: 140 } }
                            Rectangle { x: 6; y: 4; width: parent.width - 12; height: 3; color: "#ffffff"; opacity: f.on ? 0.5 : 0.18 }      // a little shine on top
                        }
                        PixSprite {                         // a kitty mochi with that feeling (pixel/make.py "mood...")
                            id: mochi
                            art: m.artOf(f.modelData.n)
                            c: 4; body: f.modelData.c
                            anchors.horizontalCenter: parent.horizontalCenter; y: 10 - (f.on ? 6 : fm.containsMouse ? 3 : 0)
                            Behavior on y { NumberAnimation { duration: 160; easing.type: Easing.OutBack } }
                            property real bob: 0
                            transform: [
                                Translate { y: mochi.bob },
                                Scale { id: sq; origin.x: mochi.width / 2; origin.y: mochi.height; xScale: 1; yScale: 1 }
                            ]
                            SequentialAnimation on bob {    // a slow wave along the row; the picked one hops
                                running: m.open && m.tab === 0; loops: Animation.Infinite
                                PauseAnimation { duration: f.index * 130 }
                                NumberAnimation { to: f.on ? -8 : -3; duration: f.on ? 200 : 480; easing.type: Easing.OutQuad }
                                NumberAnimation { to: 0; duration: f.on ? 320 : 480; easing.type: f.on ? Easing.OutBounce : Easing.InOutQuad }
                                PauseAnimation { duration: (6 - f.index) * 130 + 300 }
                            }
                            SequentialAnimation {           // picked: squash, then spring back
                                id: squish
                                ParallelAnimation { NumberAnimation { target: sq; property: "xScale"; to: 1.22; duration: 90 } NumberAnimation { target: sq; property: "yScale"; to: 0.8; duration: 90 } }
                                ParallelAnimation { NumberAnimation { target: sq; property: "xScale"; to: 1; duration: 520; easing.type: Easing.OutElastic } NumberAnimation { target: sq; property: "yScale"; to: 1; duration: 520; easing.type: Easing.OutElastic } }
                            }
                            SequentialAnimation {           // saved: a big happy jump
                                id: jump
                                NumberAnimation { target: mochi; property: "bob"; to: -22; duration: 220; easing.type: Easing.OutQuad }
                                NumberAnimation { target: mochi; property: "bob"; to: 0; duration: 420; easing.type: Easing.OutBounce }
                            }
                        }
                        MoodBurst { id: hearts; anchors.horizontalCenter: parent.horizontalCenter; y: 6; tint: Qt.darker(f.modelData.c, 1.15) }
                        Text { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 8 } text: f.modelData.n.toLowerCase()
                            color: f.on ? Cute.k("#3a1f2b") : m.theme.cText; font { family: m.theme.font; pixelSize: 13 } }
                        MouseArea { id: fm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { m.pick = f.modelData.n; what.forceActiveFocus(); Cute.sfx("tick", 0.7); } }
                    }
                }
            }
            PxRect {                                    // what happened (optional)
                width: parent.width; height: 92; radius: 12
                color: Cute.isLight ? "#fff6fa" : "#fff3e2"; border.width: 3; border.color: Cute.isLight ? Cute.rim : Cute.k("#3a1f2b")
                FontMetrics { id: lines; font: what.font }
                Repeater {                              // notebook lines
                    model: 3
                    Rectangle { required property int index; x: 12; width: parent.width - 24; height: 2; color: Qt.alpha(Cute.k("#ff8fb1"), 0.28)
                        y: 12 + lines.lineSpacing * (index + 1) + 1 }
                }
                Flickable {
                    anchors { fill: parent; margins: 12 } clip: true
                    contentHeight: what.contentHeight
                    TextEdit {
                        id: what
                        width: parent.width; wrapMode: TextEdit.Wrap
                        color: Cute.k("#3a1f2b"); selectionColor: Cute.k("#ff8fb1")
                        font { family: m.theme.font; pixelSize: 15 }
                        Keys.onPressed: e => {
                            if (e.key === Qt.Key_Escape) { m.close(); e.accepted = true; }
                            else if (e.key === Qt.Key_Tab || e.key === Qt.Key_Backtab) { m.turn(e.key === Qt.Key_Tab ? 1 : -1); e.accepted = true; }
                            else if ((e.key === Qt.Key_Return || e.key === Qt.Key_Enter) && !(e.modifiers & Qt.ShiftModifier)) { m.save(!!(e.modifiers & Qt.ControlModifier)); e.accepted = true; }
                            else if (e.key >= Qt.Key_1 && e.key <= Qt.Key_7 && !what.text) { m.pick = m.feelings[e.key - Qt.Key_1].n; e.accepted = true; }
                        }
                    }
                    Text { visible: !what.text; text: m.pick ? m.asks[m.pick] : "what happened?"; color: Qt.alpha(Cute.k("#3a1f2b"), 0.45); font: what.font }
                }
            }
            Item {
                width: parent.width; height: 40
                Text { anchors.verticalCenter: parent.verticalCenter; text: m.said
                    color: m.said ? m.theme.cAccent : Qt.alpha(m.theme.cSub, 0.75); font { family: m.theme.font; pixelSize: 12 } }
                Row {
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    spacing: 8
                    Repeater {
                        model: [{ t: "not today", c: Cute.isLight ? Cute.k("#fff0f5") : Cute.k("#d9c2cf"), a: () => { m.run(["done"]); m.close(); } },
                                { t: "later", c: "#8fdccd", a: () => { m.run(["snooze", "60"]); m.close(); } },
                                { t: "write more", c: "#c9a0ff", a: () => m.save(true) },
                                { t: "save", c: Cute.k("#ff8fb1"), a: () => m.save(false) }]
                        PxRect {
                            id: b
                            required property var modelData
                            readonly property bool needsPick: modelData.t === "save" || modelData.t === "write more"
                            width: bt.width + 28; height: 36; radius: 12
                            color: bm.containsMouse ? Qt.lighter(modelData.c, 1.08) : modelData.c
                            border.width: 2; border.color: Cute.k("#3a1f2b")
                            transform: Translate { y: bm.pressed ? 2 : bm.containsMouse ? -2 : 0; Behavior on y { NumberAnimation { duration: 90 } } }
                            opacity: needsPick && !m.pick ? 0.4 : 1
                            Text { id: bt; anchors.centerIn: parent; text: b.modelData.t; color: Cute.k("#3a1f2b"); font { family: m.theme.font; pixelSize: 14; styleName: "Medium" } }
                            MouseArea { id: bm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: b.modelData.a() }
                        }
                    }
                }
            }
            Row {                                       // this week: a tiny mochi for each day I logged
                id: weekRow
                spacing: 10
                Text { anchors.verticalCenter: parent.verticalCenter; width: 74; text: "this week"; color: m.theme.cText; font { family: m.theme.font; pixelSize: 13 } }
                Repeater {
                    model: m.week
                    Column {
                        id: wd
                        required property string modelData
                        required property int index
                        readonly property var got: m.byDay[modelData] || []
                        readonly property bool now: modelData === Qt.formatDate(new Date(), "yyyy-MM-dd")
                        spacing: 12                     // the shelf plank sits in this gap (drawn on the room canvas)
                        Item {
                            width: 44; height: 40
                            PxRect { visible: wd.got.length > 0; anchors.fill: parent; radius: 10; color: Qt.darker(m.colour(wd.got.length ? wd.got[wd.got.length - 1].f : "Happy"), 1.45) }       // the lip
                            PxRect { width: parent.width; height: parent.height - (wd.got.length ? 4 : 0); radius: 10      // a logged day: its mood; an empty one: just an outline on the shelf
                                color: wd.got.length ? m.colour(wd.got[wd.got.length - 1].f) : "transparent"
                                border.width: wd.now ? 3 : wd.got.length ? 0 : 2
                                border.color: wd.now ? m.theme.cAccent : Qt.alpha(m.theme.cText, wd.modelData > Qt.formatDate(new Date(), "yyyy-MM-dd") ? 0.22 : 0.4) }
                            PixSprite {
                                id: wm
                                visible: wd.got.length > 0
                                anchors.horizontalCenter: parent.horizontalCenter; y: Math.round((parent.height - 4 - height) / 2)
                                art: wd.got.length ? m.artOf(wd.got[wd.got.length - 1].f) : "moodunsure"; c: 2
                                body: wd.got.length ? m.colour(wd.got[wd.got.length - 1].f) : Cute.k("#ffc8e6")
                                scale: 0
                                SequentialAnimation {
                                    id: wpop
                                    PauseAnimation { duration: 200 + wd.index * 60 }
                                    NumberAnimation { target: wm; property: "scale"; from: 0.2; to: 1; duration: 320; easing.type: Easing.OutBack; easing.overshoot: 2.4 }
                                }
                                onVisibleChanged: if (visible) wpop.restart()
                                Connections { target: m; function onBeatChanged() { if (wm.visible && m.tab === 0) wpop.restart(); } }
                            }

                        }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: ["m", "t", "w", "t", "f", "s", "s"][wd.index]
                            color: wd.now ? m.theme.cAccent : Qt.alpha(m.theme.cText, 0.75); font { family: m.theme.font; pixelSize: 12; bold: wd.now } }
                    }
                }
            }
        }

        Item {                                          // month: one pixel square a day, split when a day has more than one
            id: monthTab
            opacity: m.tab === 1 ? 1 : 0; visible: opacity > 0       // fades and slides in
            Behavior on opacity { NumberAnimation { duration: 170 } }
            transform: Translate { y: m.tab === 1 ? 0 : 16; Behavior on y { NumberAnimation { duration: 260; easing.type: Easing.OutBack } } }
            x: 24; y: 50; width: parent.width - 48; height: 390
            readonly property int cell: 58
            readonly property int gap: 6
            readonly property var p: m.ym ? m.ym.split("-").map(Number) : [2026, 1]
            readonly property int lead: (new Date(p[0], p[1] - 1, 1).getDay() + 6) % 7
            readonly property int count: new Date(p[0], p[1], 0).getDate()
            readonly property string today: Qt.formatDate(new Date(), "yyyy-MM-dd")
            Row {
                y: 0; spacing: monthTab.gap
                Repeater { model: ["mon", "tue", "wed", "thu", "fri", "sat", "sun"]
                    Text { required property string modelData; width: monthTab.cell; horizontalAlignment: Text.AlignHCenter; text: modelData; color: modelData[0] === "s" ? m.theme.cAccent : Qt.alpha(m.theme.cSub, 0.8); font { family: m.theme.font; pixelSize: 12 } } }
            }
            Grid {
                id: monthGrid
                y: 22; columns: 7; spacing: monthTab.gap
                Repeater {
                    model: monthTab.lead + monthTab.count
                    Item {
                        id: day
                        required property int index
                        readonly property int n: index - monthTab.lead + 1
                        readonly property string iso: m.ym + "-" + String(n).padStart(2, "0")
                        readonly property var list: n > 0 ? (m.byDay[iso] || []) : []
                        readonly property bool cur: n > 0 && m.at === iso
                        width: monthTab.cell; height: monthTab.cell
                        scale: 0
                        SequentialAnimation {           // pop in, one after another
                            id: popIn
                            PauseAnimation { duration: day.index * 16 }
                            NumberAnimation { target: day; property: "scale"; from: 0.2; to: 1; duration: 300; easing.type: Easing.OutBack; easing.overshoot: 2.2 }
                        }
                        Component.onCompleted: popIn.start()
                        Connections { target: m; function onBeatChanged() { if (m.tab === 1) popIn.restart(); } }
                        opacity: n > 0 ? 1 : 0          // the days before the 1st keep their place (a Grid skips hidden ones)
                        enabled: n > 0
                        readonly property bool now: day.iso === monthTab.today
                        PxRect {                        // a little tile: solid, with a darker lip, so the wallpaper hearts stay behind it
                            anchors.fill: parent; radius: 10
                            color: Cute.isLight ? Cute.milkLine : Qt.tint(m.theme.cCard, Qt.alpha(Cute.k("#1a0c16"), 0.35))
                        }
                        PxRect {
                            width: parent.width; height: parent.height - 4; radius: 10
                            opacity: day.iso > monthTab.today ? 0.5 : 1
                            color: day.now && !day.list.length ? Qt.tint(m.theme.cCard, Qt.alpha(m.theme.cAccent, 0.45)) : Cute.isLight ? Cute.k("#ffeaf1") : Qt.tint(m.theme.cCard, Qt.alpha("#ffffff", 0.1))
                        }
                        Row {                           // the feelings of that day, side by side
                            x: 0; y: 0; width: parent.width; height: parent.height - 4
                            Repeater {
                                model: day.list
                                PxRect { required property var modelData; width: day.width / day.list.length; height: day.height - 4; radius: day.list.length > 1 ? 4 : 10; color: m.colour(modelData.f) }
                            }
                        }
                        PixSprite {                     // that day's mochi face
                            visible: day.list.length > 0
                            art: day.list.length ? m.artOf(day.list[0].f) : "moodunsure"; c: 2; body: day.list.length ? m.colour(day.list[0].f) : "#ffc8e6"
                            x: Math.round(parent.width - width - 4); y: Math.round(parent.height - height - 6)
                        }
                        PxRect {
                            id: ring
                            anchors.fill: parent; radius: 10; color: "transparent"; border.width: day.cur ? 3 : 0; border.color: m.theme.cAccent
                            SequentialAnimation on scale {  // the cursor breathes
                                running: day.cur && m.open; loops: Animation.Infinite
                                NumberAnimation { from: 1; to: 1.09; duration: 520; easing.type: Easing.InOutSine }
                                NumberAnimation { from: 1.09; to: 1; duration: 520; easing.type: Easing.InOutSine }
                                onRunningChanged: if (!running) ring.scale = 1
                            }
                        }
                        Text { x: 6; y: 3; text: day.n; color: day.list.length ? Cute.k("#3a1f2b") : day.now ? m.theme.cText : Qt.alpha(m.theme.cText, 0.6); font { family: m.theme.font; pixelSize: 12; bold: day.now } }
                        MouseArea { anchors.fill: parent; hoverEnabled: true; cursorShape: day.list.length ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onEntered: m.at = day.iso; onClicked: m.openDay(day.iso) }
                    }
                }
            }
            Column {                                    // the month, and what it mostly felt like
                id: monthSide
                x: 7 * monthTab.cell + 6 * monthTab.gap + 22; y: 0; width: parent.width - x; spacing: 12
                Row {
                    spacing: 8
                    CuteChip { text: "‹"; onTapped: m.shift(-1) }
                    Text { anchors.verticalCenter: parent.verticalCenter; width: 92; horizontalAlignment: Text.AlignHCenter
                        text: m.ym ? Qt.formatDate(new Date(monthTab.p[0], monthTab.p[1] - 1, 1), "MMMM yyyy").toLowerCase() : ""; color: m.theme.cText; font { family: m.theme.font; pixelSize: 15 } }
                    CuteChip { text: "›"; onTapped: m.shift(1) }
                }
                Item {
                    width: parent.width; height: 96
                    PixSprite {                         // the month's mochi (a sleepy one when nothing's logged); click to pet it
                        id: boss
                        anchors.horizontalCenter: parent.horizontalCenter; y: 14
                        art: m.counts.length ? m.artOf(m.counts[0].n) : "moodunsure"; c: 4; body: m.counts.length ? m.counts[0].c : "#ffc8e6"
                        opacity: m.counts.length ? 1 : 0.55
                        property real bob: 0
                        transform: [ Translate { y: boss.bob }, Scale { id: bsq; origin.x: boss.width / 2; origin.y: boss.height } ]
                        SequentialAnimation on bob {
                            running: m.open && m.tab === 1; loops: Animation.Infinite
                            NumberAnimation { to: -6; duration: 650; easing.type: Easing.InOutSine }
                            NumberAnimation { to: 0; duration: 650; easing.type: Easing.InOutSine }
                        }
                        SequentialAnimation {
                            id: pet
                            ParallelAnimation { NumberAnimation { target: bsq; property: "xScale"; to: 1.25; duration: 90 } NumberAnimation { target: bsq; property: "yScale"; to: 0.78; duration: 90 } }
                            ParallelAnimation { NumberAnimation { target: bsq; property: "xScale"; to: 1; duration: 560; easing.type: Easing.OutElastic } NumberAnimation { target: bsq; property: "yScale"; to: 1; duration: 560; easing.type: Easing.OutElastic } }
                        }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { pet.restart(); petHearts.go(); Cute.sfx("tick", 0.7); } }
                    }
                    MoodBurst { id: petHearts; anchors.horizontalCenter: parent.horizontalCenter; y: 16 }
                    Text {                              // zzz for an empty month
                        id: zzz
                        visible: !m.counts.length && !lister.running
                        x: parent.width / 2 + 34; text: "z z"; color: m.theme.cSub; font { family: m.theme.font; pixelSize: 13 }
                        SequentialAnimation on y {
                            running: zzz.visible && m.open; loops: Animation.Infinite
                            NumberAnimation { from: 20; to: 4; duration: 1400 }
                        }
                        SequentialAnimation on opacity {
                            running: zzz.visible && m.open; loops: Animation.Infinite
                            NumberAnimation { from: 1; to: 0; duration: 1400 }
                        }
                    }
                }
                Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; color: m.theme.cText; font { family: m.theme.font; pixelSize: 14 }
                    text: m.counts.length ? "mostly " + m.counts[0].n.toLowerCase() : lister.running ? "" : "nothing logged yet" }
                Column {
                    spacing: 6
                    Repeater {
                        model: m.counts
                        Row {                           // a mini mochi, a bar that grows, and the count
                            id: bar
                            required property var modelData
                            required property int index
                            spacing: 6
                            PixSprite { anchors.verticalCenter: parent.verticalCenter; art: m.artOf(bar.modelData.n); c: 1; body: bar.modelData.c }
                            PxRect {
                                id: fill
                                anchors.verticalCenter: parent.verticalCenter
                                height: 12; radius: 4; color: bar.modelData.c; width: 0
                                readonly property real goal: 8 + 80 * bar.modelData.k / Math.max(1, m.counts.length ? m.counts[0].k : 1)
                                SequentialAnimation {
                                    id: grow
                                    PauseAnimation { duration: 220 + bar.index * 80 }
                                    NumberAnimation { target: fill; property: "width"; from: 0; to: fill.goal; duration: 460; easing.type: Easing.OutBack }
                                }
                                Component.onCompleted: grow.start()
                                Connections { target: m; function onBeatChanged() { if (m.tab === 1) grow.restart(); } }
                            }
                            Text { anchors.verticalCenter: parent.verticalCenter; text: bar.modelData.k + " " + bar.modelData.n.toLowerCase(); color: m.theme.cText; font { family: m.theme.font; pixelSize: 13 } }
                        }
                    }
                }
            }
        }

        Item {                                          // days: the whole month, newest first
            opacity: m.tab === 2 ? 1 : 0; visible: opacity > 0       // fades and slides in
            Behavior on opacity { NumberAnimation { duration: 170 } }
            transform: Translate { y: m.tab === 2 ? 0 : 16; Behavior on y { NumberAnimation { duration: 260; easing.type: Easing.OutBack } } }
            x: 24; y: 50; width: parent.width - 48; height: 390
            Column {                                    // nothing this month: a sleepy mochi
                id: sleepy
                visible: !m.newest.length && !lister.running
                anchors.centerIn: parent; spacing: 10
                PixSprite {
                    anchors.horizontalCenter: parent.horizontalCenter; art: "moodunsure"; c: 4; body: "#ffc8e6"; opacity: 0.6
                    SequentialAnimation on scale {
                        running: sleepy.visible && m.open; loops: Animation.Infinite
                        NumberAnimation { from: 1; to: 1.06; duration: 1300; easing.type: Easing.InOutSine }
                        NumberAnimation { from: 1.06; to: 1; duration: 1300; easing.type: Easing.InOutSine }
                    }
                }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: "nothing logged this month… z z"; color: m.theme.cSub; font { family: m.theme.font; pixelSize: 14 } }
            }
            ListView {
                id: list
                width: parent.width; height: Math.min(390, contentHeight + 4)
                clip: true; spacing: 8; boundsBehavior: Flickable.StopAtBounds
                model: m.newest
                delegate: Item {
                    id: card
                    required property var modelData
                    required property int index
                    readonly property bool on: m.sel === index
                    width: list.width; height: Math.max(70, words.implicitHeight + 48)
                    opacity: 0
                    transform: Translate { id: slide; x: 0 }
                    SequentialAnimation {               // slide in from the right, one after another
                        id: arrive
                        PropertyAction { target: card; property: "opacity"; value: 0 }
                        PauseAnimation { duration: Math.min(card.index, 8) * 50 }
                        ParallelAnimation {
                            NumberAnimation { target: card; property: "opacity"; to: 1; duration: 220 }
                            NumberAnimation { target: slide; property: "x"; from: 40; to: 0; duration: 380; easing.type: Easing.OutBack }
                        }
                    }
                    Component.onCompleted: arrive.start()
                    Connections { target: m; function onBeatChanged() { if (m.tab === 2) arrive.restart(); } }
                    readonly property color hue: m.colour(card.modelData.f)
                    PxRect { anchors.fill: parent; radius: 12; color: Cute.isLight ? Cute.milkLine : Qt.tint(m.theme.cCard, Qt.alpha(Cute.k("#1a0c16"), 0.4)) }        // the lip
                    PxRect { width: parent.width; height: parent.height - 4; radius: 12
                        color: card.on ? Qt.tint(Qt.lighter(m.theme.cCard, 1.18), Qt.alpha(m.theme.cAccent, 0.2)) : Qt.lighter(m.theme.cCard, cm.containsMouse ? 1.26 : 1.16)      // one clean shade: the stamp carries the colour
                        border.width: card.on ? 3 : 0; border.color: m.theme.cAccent
                        Behavior on color { ColorAnimation { duration: 140 } } }
                    PxRect { x: 10; y: Math.round((parent.height - 4 - height) / 2); width: 44; height: 44; radius: 10; color: card.hue }      // the stamp
                    PixSprite {
                        id: tiny
                        x: 16; y: Math.round((parent.height - 4 - height) / 2); art: m.artOf(card.modelData.f); c: 2; body: card.hue
                        property real bob: 0
                        transform: Translate { y: tiny.bob }
                        SequentialAnimation on bob {    // the picked card's mochi hops
                            running: card.on && m.open && m.tab === 2; loops: Animation.Infinite
                            NumberAnimation { to: -5; duration: 200; easing.type: Easing.OutQuad }
                            NumberAnimation { to: 0; duration: 300; easing.type: Easing.OutBounce }
                            PauseAnimation { duration: 400 }
                            onRunningChanged: if (!running) tiny.bob = 0
                        }
                    }
                    Text {
                        x: 68; y: 10
                        text: Qt.formatDate(new Date(card.modelData.d + "T12:00"), "dddd d").toLowerCase()
                        color: m.theme.cText; font { family: m.theme.font; pixelSize: 14; bold: true }
                    }
                    Text {
                        anchors { right: parent.right; rightMargin: 16 } y: 11
                        text: card.modelData.t || ""
                        color: Qt.alpha(m.theme.cSub, 0.8); font { family: m.theme.font; pixelSize: 12 }
                    }
                    Text {
                        id: words
                        x: 68; y: 32; width: parent.width - 84
                        text: card.modelData.text || "(no words, just the feeling)"; wrapMode: Text.Wrap; maximumLineCount: 3; elide: Text.ElideRight
                        color: card.modelData.text ? m.theme.cText : Qt.alpha(m.theme.cSub, 0.7); font { family: m.theme.font; pixelSize: 13 }
                    }
                    MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true; cursorShape: card.modelData.open ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: { m.sel = card.index; m.openEntry(card.index); } }
                }
            }
        }
    }

    back: [
        Canvas {                    // a cozy bedroom: heart wallpaper that takes the colour of the picked feeling, a wooden floor and a rug
            id: room
            readonly property bool lit: Cute.isLight; onLitChanged: requestPaint(); readonly property color tinted: Cute.base; onTintedChanged: requestPaint()      // repaint on light/dark switch
            readonly property string mood: m.pick; onMoodChanged: requestPaint()
            readonly property bool up: m.open; onUpChanged: Qt.callLater(requestPaint)
            readonly property int tabNow: m.tab; onTabNowChanged: requestPaint()
            anchors.fill: parent; renderStrategy: Canvas.Immediate
            Connections { target: weekRow; function onYChanged() { room.requestPaint(); } }
            Connections { target: colShift; function onYChanged() { room.requestPaint(); } }     // the page slides in: keep the floor and shelf under it
            Connections { target: m; function onOpenChanged() { if (m.open) settle.restart(); } }
            Timer { id: settle; interval: 450; onTriggered: room.requestPaint() }                 // once the pop-in has landed
            onPaint: {
                let g = getContext("2d"), W = width, H = height; g.clearRect(0, 0, W, H);
                let hue = m.pick ? m.colour(m.pick) : Cute.k("#c98bb5");
                let wall = Cute.isLight ? Cute.milk : Qt.tint(Cute.room && (!m.pick || Qt.color(hue).hslHue > 0.04 && Qt.color(hue).hslHue < 0.25) ? Cute.oak : hue, Qt.alpha(Cute.shade, 0.66));      // butter or peach over navy goes grey, so indigo there
                let wood = Cute.isLight ? Cute.floorLight : Qt.tint(Cute.oak, Qt.alpha(Cute.shade, 0.64));
                let D = m.tab === 0 ? Math.round((weekRow.mapToItem(room, 0, 0).y - 10) / 4) * 4 : H + 1;     // the floor, under this week's strip
                g.fillStyle = String(wall); g.fillRect(0, 0, W, Math.min(D, H));
                // wallpaper: little pixel hearts and four-point stars, staggered
                g.fillStyle = String(Cute.isLight ? Qt.tint(Cute.milkLit, Qt.alpha(hue, m.pick ? 0.3 : 0)) : Qt.lighter(wall, 1.16));
                for (let y = 8, r = 0; y < D - 20; y += 44, r++) for (let x = (r % 2) * 44 + 10; x < W - 10; x += 88) {
                    if ((x / 44 + r) % 3 === 0) { g.fillRect(x + 4, y, 4, 12); g.fillRect(x, y + 4, 12, 4); }       // star
                    else { g.fillRect(x, y, 4, 4); g.fillRect(x + 8, y, 4, 4); g.fillRect(x - 2, y + 2, 16, 4); g.fillRect(x, y + 6, 12, 4); g.fillRect(x + 4, y + 10, 4, 2); }      // heart
                }
                if (D < H) {
                    g.fillStyle = String(Cute.isLight ? Cute.milkLine : Qt.darker(wall, 1.35)); g.fillRect(0, D - 6, W, 6);                 // skirting board
                    g.fillStyle = String(wood); g.fillRect(0, D, W, H - D);
                    g.fillStyle = String(Qt.lighter(wood, 1.18)); g.fillRect(0, D, W, 4);
                    g.fillStyle = String(Cute.isLight ? Cute.milkLine : Qt.darker(wood, 1.14)); for (let y = D + 22, r = 0; y < H; y += 22, r++) { g.fillRect(0, y, W, 3); for (let x = 70 + r % 2 * 110; x < W; x += 220) g.fillRect(x, y - 22, 3, 22); }
                    let o = weekRow.mapToItem(room, 0, 0), sx = Math.round((o.x + 74) / 4) * 4, sw = Math.round((7 * 54 + 16) / 4) * 4, sy = Math.round((o.y + 40) / 4) * 4;     // a little shelf the week sits on
                    let plank = Qt.lighter(wood, 1.32);
                    g.fillStyle = String(Cute.isLight ? Cute.milkLine : Qt.darker(wood, 1.35)); g.fillRect(sx + 16, sy + 8, 8, 12); g.fillRect(sx + sw - 24, sy + 8, 8, 12);   // brackets
                    g.fillStyle = String(Cute.isLight ? Cute.milkLine : Qt.darker(wood, 1.5)); g.fillRect(sx, sy + 8, sw, 4);                                                    // its shadow
                    g.fillStyle = String(plank); g.fillRect(sx, sy, sw, 8);
                    g.fillStyle = String(Qt.lighter(plank, 1.15)); g.fillRect(sx, sy, sw, 2);                                                     // top edge catches the light
                }
                for (let j = 0; j < 6; j++) { let k = Math.round(6 - Math.sqrt(36 - (5.5 - j) * (5.5 - j))) * 4; for (let y of [j * 4, H - 4 - j * 4]) { g.clearRect(0, y, k, 4); g.clearRect(W - k, y, k, 4); } }
            }
        }
    ]
}
