// Super+C: things you copied, on a corkboard: pictures are polaroids, words are sticky notes, links are tags.
// Enter or a click pastes it into the window you came from (Ctrl+C only copies), typing searches (all of the text, words in
// pictures, "today", the app it came from), arrows pick, Tab changes the tab, Ctrl+Space or Ctrl+click ticks several,
// Ctrl+E lays it on the table (CuteClipTable.qml), Ctrl+P pins, Ctrl+S sends it to my phone, Delete removes, Esc goes back.
// Notes can be dragged off the board. Who can't pin things up: CuteClipDoor.qml.
// ~/.local/bin/cute-clip does the remembering (cliphist) and the pasting; pinned ones never disappear by themselves.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "pixelui" // PIXEL

Pop {
    id: p
    title: "things I copied"
    cardWidth: 820; ears: Cute.peach
    property alias line: input
    property var all: []                    // { id, text, pinned, image, size, dim, t, app, words, name, drawer, soon, files, hay }
    property string page: "board"           // board | table (one of them, big) | door (who can pin things up)
    property string win: ""                 // the window you came from: that's where it goes
    property string winName: ""
    property var ticked: []                 // several at once, in the order you ticked them
    property string drawer: ""              // pinned: only this drawer
    readonly property var drawers: [...new Set(all.filter(c => c.pinned && c.drawer).map(c => c.drawer))].sort()
    readonly property int lid: want === "pinned" && drawers.length ? 40 : 0
    property real now: Date.now()
    Timer { running: p.open; repeat: true; interval: 15000; onTriggered: p.now = Date.now() }
    property var fresh: []                  // new since last time: the clip runs over and pins them up
    property int hung: 0
    property bool flying: false             // a note is being dragged to a window: the board steps aside
    f: open && !flying ? 1 : 0
    mask: open && !flying ? null : aside
    Region { id: aside }
    WlrLayershell.keyboardFocus: open && !flying ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand
    property var hits: []
    property bool loaded: false
    property int at: 0
    property string want: "all"             // all | pictures | words | links | pinned
    readonly property var tabs: ["all", "pictures", "words", "links", "pinned"]
    function turn(d) { drawer = ""; want = tabs[(tabs.indexOf(want) + d + tabs.length) % tabs.length]; Cute.sfx("tick", 0.6); }   // Tab / Shift+Tab
    property var places: ({})               // id -> { x, y, h }
    property real tall: 0
    property var falling: ({})              // ids that are dropping off the board
    property string took: ""                // the one you just copied
    readonly property var cur: hits[at] ?? null
    readonly property int colw: 187
    property int beat: 0
    Timer { running: p.open; repeat: true; interval: 480; onTriggered: p.beat++ }
    readonly property color cork: Qt.tint(Cute.oak, Qt.alpha(Cute.shade, 0.46))
    readonly property color wood: Qt.tint(Cute.oak, Qt.alpha(Cute.shade, 0.7))
    function isLink(c) { return !c.image && /^(https?:\/\/|www\.)\S+$/i.test(c.text.trim()); }
    function ago(t) {
        if (!t) return ""; let m = Math.round((now - t) / 60000), d = new Date(t), a = new Date(now), days = Math.round((new Date(a.getFullYear(), a.getMonth(), a.getDate()) - new Date(d.getFullYear(), d.getMonth(), d.getDate())) / 864e5);
        return m < 1 ? "just now" : m === 1 ? "a minute ago" : m < 60 ? m + " minutes ago" : days < 1 || m < 360 ? (Math.round(m / 60) === 1 ? "an hour ago" : Math.round(m / 60) + " hours ago") : days === 1 ? "yesterday" : days < 14 ? days + " days ago" : Math.round(days / 7) + " weeks ago";
    }
    function kindOf(c) { return c.image ? "picture" : c.files ? (c.files === 1 ? "a file" : c.files + " files") : hexOf(c) ? "colour" : isLink(c) ? "link" : "words"; }
    function about(c) {                     // when and where
        if (!c) return ""; let l = [c.name || kindOf(c)]; if (c.drawer) l.push("in " + c.drawer);
        if (c.t) l.push(ago(c.t) + (c.app ? ", from " + c.app : "")); if (c.soon) l.push("gone in " + left_(c)); return l.join("    ");
    }
    function left_(c) { let m = Math.max(1, Math.ceil((c.soon - now) / 60000)); return m === 1 ? "a minute" : m + " minutes"; }
    function worn(c) { let d = c.t && !c.pinned ? (now - c.t) / 864e5 : 0; return d > 7 ? 2 : d > 3 ? 1 : 0; }      // old notes curl up and fade
    function plain(t) { return t.toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, ""); }
    function onDay(c, w) {                  // "today", "yesterday", "week"
        let d = { today: 0, yesterday: 1, kemarin: 1, week: 6 }[w]; if (d === undefined || !c.t) return false;
        let a = new Date(now), n = Math.round((new Date(a.getFullYear(), a.getMonth(), a.getDate()) - new Date(c.t).setHours(0, 0, 0, 0)) / 864e5); return w === "week" ? n <= 6 : n === d;
    }
    function hexOf(c) { let m = c.image ? null : c.text.trim().match(/^#([0-9a-f]{3}|[0-9a-f]{6})$/i); return m ? m[0] : ""; }
    function picH(c) { let d = (c.dim || "").split(" x ").map(Number); return d.length === 2 && d[0] > 0 ? Math.round(Math.max(64, Math.min(150, 152 * d[1] / d[0]))) : 100; }
    function tallOf(c) { return c.image ? picH(c) + 36 + (c.name ? 16 : 0) : hexOf(c) ? 96 : isLink(c) ? 84 : 34 + 18 * Math.min(6, Math.max(2, Math.ceil(c.text.trim().length / 17))) + (c.name ? 18 : 0); }
    function lay() {                        // each one goes where the board is emptiest, a little crooked
        let top = [16, 30, 20, 26].map(y => y + lid), m = {};
        for (let c of hits) {
            let k = top.indexOf(Math.min(...top)), h = tallOf(c), s = 0; for (let ch of String(c.id)) s = (s * 31 + ch.charCodeAt(0)) % 997;
            m[c.id] = { x: 10 + k * colw + (s % 4) * 2, y: top[k], h: h, k: k, s: s }; top[k] += h + 16 + s % 3 * 4;
        }
        places = m; tall = hits.length ? Math.max(...top) : 0; hang();
    }
    property var shown: []                  // only what has been near the window is ever built: three hundred notes at once froze everything for half a second
    property var kept: ({})
    property bool strolling: false          // built because you scrolled there: it just hangs there already
    function near(q) { return !!q && q.y < board.contentY + 620 && q.y + q.h > board.contentY - 220; }
    function hang() {
        let more = false; for (let c of hits) if (!kept[c.id] && near(places[c.id])) { kept[c.id] = true; more = true; }
        let l = all.filter(c => kept[c.id]); if (more || l.length !== shown.length || l.some((c, i) => c !== shown[i])) shown = l;
    }
    function stroll() { strolling = true; hang(); strolling = false; }
    property var ready: ({})                // pictures that are on disk now, all fetched by one helper
    property var asked: []
    function fetch(id) { asked.push(id); Qt.callLater(fetchAll); }
    function fetchAll() { if (thumbs.running || !asked.length) return; thumbs.command = [tool, "thumbs", tmp].concat(asked); asked = []; thumbs.running = true; }
    Process { id: thumbs; stdout: SplitParser { onRead: id => { let r = Object.assign({}, p.ready); r[id] = true; p.ready = r; } } onExited: p.fetchAll() }
    function look() { let q = cur ? places[cur.id] : null; if (!q) return; let y = q.y < board.contentY + 10 ? Math.max(0, q.y - 30) : q.y + q.h > board.contentY + board.height - 10 ? q.y + q.h + 18 - board.height : board.contentY; glide.to = Math.max(0, Math.min(Math.max(0, tall - board.height), y)); if (Math.abs(glide.to - board.contentY) > 1200) { glide.stop(); board.contentY = glide.to + (glide.to > board.contentY ? -400 : 400); } if (glide.to !== board.contentY) glide.restart(); }
    function go(i) { if (!hits.length) return; at = Math.max(0, Math.min(hits.length - 1, i)); look(); }
    function step(dx, dy) {                 // the nearest one in that direction
        if (!cur) return; let a = places[cur.id], best = -1, d0 = 1e9;
        hits.forEach((c, i) => { let b = places[c.id], d = 1e9; if (dx && b.k === a.k + dx) d = Math.abs(b.y + b.h / 2 - a.y - a.h / 2); if (dy && b.k === a.k && (b.y - a.y) * dy > 0) d = Math.abs(b.y - a.y); if (d < d0) { d0 = d; best = i; } });
        if (best >= 0) go(best);
    }
    property bool sure: false               // "clear all" asks once more
    readonly property string tmp: Quickshell.env("XDG_RUNTIME_DIR") + "/cute-clips"
    readonly property string tool: Quickshell.env("HOME") + "/.local/bin/cute-clip"
    function run(...a) { Quickshell.execDetached([tool].concat(a)); }
    Component.onDestruction: Quickshell.execDetached(["rm", "-rf", tmp])
    property bool remembering: true         // clipboard history on? (cute-clip on | off, clip.json); off on a fresh install
    FileView { path: Quickshell.shellPath("clip.json"); watchChanges: true; printErrors: false; onFileChanged: reload()
        onLoaded: try { p.remembering = JSON.parse(text()).on === true; } catch (e) { p.remembering = false; }
        onLoadFailed: p.remembering = false }      // decoded pictures are only kept while this is open

    Process {
        id: lister
        command: ["sh", "-c", 'mkdir -p -m 700 "$1"; exec "$2" list open', "sh", p.tmp, p.tool]
        stdout: StdioCollector {
            onStreamFinished: {
                let d = { seen: 0, list: [] }; try { d = JSON.parse(text); } catch (e) {}
                for (let c of d.list) { c.hay = p.plain([c.full || c.text, c.name, c.drawer, c.app, c.words, c.image ? "image picture photo screenshot gambar foto" : c.files ? "file" : ""].join(" ")); delete c.full; }
                p.now = Date.now(); p.all = d.list; p.ticked = p.ticked.filter(k => d.list.some(c => c.id === k));
                if (!p.loaded && d.seen) { p.fresh = d.list.filter(c => c.t > d.seen && !c.pinned).slice(0, 3).map(c => c.id).reverse(); p.hung = 0; if (p.fresh.length) runner.restart(); }
                let first = !p.loaded; p.loaded = true; p.refresh(first ? undefined : p.at);
            }
        }
    }
    Process { id: whence; command: ["hyprctl", "-j", "activewindow"]; stdout: StdioCollector { onStreamFinished: { let w = {}; try { w = JSON.parse(text); } catch (e) {} p.win = w.address || ""; p.winName = w.class || ""; } } }
    Timer { id: runner; interval: 230; repeat: true; onTriggered: { if (p.hung >= p.fresh.length) { stop(); return; } p.hung++; if (p.open) Cute.sfx("pin", 0.5); } }
    function show() { win = ""; whence.running = true; sure = false; took = ""; want = "all"; drawer = ""; ticked = []; page = "board"; flying = false; fresh = []; input.text = ""; lister.running = true; open = true; input.forceActiveFocus(); }
    onPageChanged: if (page === "board") input.forceActiveFocus()
    function back() { if (page !== "board") { page = "board"; Cute.sfx("off"); } else if (ticked.length) { ticked = []; Cute.sfx("off"); } else close(); }
    function lay_(i) { let c = hits[i ?? at]; if (!c || took) return; at = i ?? at; table.lay(c); page = "table"; Cute.sfx("on"); }     // on the table, big
    function refresh(keep) {
        let q = plain(input.text).trim().split(/\s+/).filter(x => x);
        hits = all.filter(c => !falling[c.id] && (want === "all" || (want === "pictures" ? c.image : want === "links" ? isLink(c) : want === "pinned" ? c.pinned && (!drawer || c.drawer === drawer) : !c.image && !isLink(c)))
            && q.every(w => c.hay.indexOf(w) >= 0 || onDay(c, w)));
        if (keep === undefined) { glide.stop(); board.contentY = 0; }
        lay(); at = Math.max(0, Math.min(hits.length - 1, keep ?? 0));
        if (keep !== undefined) look();
    }
    onWantChanged: if (loaded) refresh()
    onDrawerChanged: if (loaded) refresh()
    onLidChanged: if (loaded) refresh()
    function copy(i) { let c = hits[i ?? at]; if (!c || !open || took) return; run("copy", c.id); leave(c.id, "copied!"); }
    function paste(i) { if (i === undefined && ticked.length) { pasteAll(); return; } let c = hits[i ?? at]; if (!c || !open || took) return; run("paste", win, "each", c.id); leave(c.id, win ? "there u go!" : "copied!"); }
    property string stamp: "copied!"
    function lister_() { lister.running = true; }
    signal draw(string file)                // a picture goes to the fox
    function leave(id, s) { stamp = s; Cute.sfx("ok"); took = id || "-"; bye.start(); }
    readonly property bool pics: ticked.some(k => (all.find(c => c.id === k) || {}).image)
    function pasteAll(how) { if (!ticked.length || took) return; run("paste", win, how || (pics ? "each" : "together"), ...ticked); leave(ticked[0], win ? "there u go!" : "copied!"); }
    function tick(i) { let c = hits[i ?? at]; if (!c || took) return; ticked = ticked.includes(c.id) ? ticked.filter(k => k !== c.id) : ticked.concat([c.id]); Cute.sfx(ticked.includes(c.id) ? "on" : "off"); }
    function feed(args, text, then) { if (feeder.running) return; feeder.text = text; feeder.then = then; feeder.command = [tool].concat(args); feeder.stdinEnabled = true; feeder.running = true; }     // words that were changed go in through stdin
    Process { id: feeder; property string text; property var then: null; onStarted: { write(text); stdinEnabled = false; } onExited: c => { let t = then; then = null; if (t) t(c); } }
    function say(t) { said = t; hush.restart(); }
    property string said: ""
    Timer { id: hush; interval: 2200; onTriggered: p.said = "" }

    // drag a note off the board, into a chat, a folder or Burrow
    property var held: ({ id: "", path: "" })
    Process { id: holder; property string id; stdout: StdioCollector { onStreamFinished: p.held = { id: holder.id, path: text.trim() } } }
    function grip(c) { if (c.image && held.id !== c.id && !holder.running) { holder.id = c.id; holder.command = [tool, "hold", c.id]; holder.running = true; } }      // a picture has to be a file first
    function carry(c, it) {
        if (flying || took || c.image && !(held.id === c.id && held.path) || !c.image && lifter.id !== c.id) return;
        let uri = f => "file://" + encodeURI(f).replace(/#/g, "%23").replace(/\?/g, "%3F"), t = lifter.text;
        carrier.Drag.mimeData = c.image ? { "text/uri-list": uri(held.path) + "\r\n" } : c.files ? { "text/uri-list": t.trim() + "\r\n" } : isLink(c) ? { "text/plain": t.trim(), "text/uri-list": t.trim() + "\r\n" } : { "text/plain": t };
        Cute.sfx("hop"); it.grabToImage(g => { carrier.Drag.imageSource = g.url; if (!it.pressed_) return; flying = true; carrier.Drag.active = true; });
    }
    Process { id: lifter; property string id; property string next; property string text; stdout: StdioCollector { onStreamFinished: { lifter.text = text; lifter.id = lifter.next; } } }
    function lift(c) { if (!c.image && lifter.id !== c.id && !lifter.running) { lifter.next = c.id; lifter.command = [tool, "text", c.id]; lifter.running = true; } }
    Item {
        id: carrier; parent: null
        Drag.dragType: Drag.Automatic; Drag.supportedActions: Qt.CopyAction; Drag.proposedAction: Qt.CopyAction; Drag.hotSpot: Qt.point(60, 20)
        Drag.onDragFinished: { Drag.active = false; Cute.sfx("pin"); p.close(); settle.start(); }     // (it says "nothing was taken" even after a good drop, so don't ask)
    }
    Timer { id: settle; interval: 300; onTriggered: p.flying = false }
    Timer { id: bye; interval: 200; onTriggered: p.close() }
    function shed(l) { let f = Object.assign({}, falling); for (let c of l) f[c.id] = true; falling = f; refresh(at); sweep.restart(); }         // let them fall, then forget them
    Timer { id: sweep; interval: 900; onTriggered: { p.all = p.all.filter(x => !p.falling[x.id]); p.falling = {}; p.hang(); } }
    function drop(i) { let c = hits[i ?? at]; if (!c || took) return; run("drop", c.id); Cute.sfx("off"); shed([c]); }
    function send(i) { let c = hits[i ?? at]; if (!c || took) return; run("send", c.id); leave(c.id, "off it goes!"); }   // Ctrl+S: to my phone (LocalSend)
    function pin(i) { let c = hits[i ?? at]; if (!c || pinner.running) return; Cute.sfx(c.pinned ? "off" : "on"); pinner.command = [tool, "pin", c.id]; pinner.running = true; }
    Process { id: pinner; onExited: lister.running = true }
    function wipe() { if (!sure) { sure = true; calm.restart(); return; } sure = false; run("wipe"); Cute.sfx("off"); shed(all.filter(x => !x.pinned)); }
    Timer { id: calm; interval: 2500; onTriggered: p.sure = false }

    component Paper: Rectangle {            // a sheet with a hard pixel shadow
        property bool up: false
        property color edge: "#fff6fa"
        property int worn: 0
        readonly property color cork: Qt.tint(Cute.oak, Qt.alpha(Cute.shade, 0.46))
        Repeater {                          // old paper curls up at two corners
            model: parent.worn * 2
            Item { required property int index; readonly property int d: parent.worn * 8 - Math.floor(index / 2) * 8; z: 2; x: index % 2 ? 0 : parent.width - d; y: index % 2 ? parent.height - d : 0; width: d; height: d
                Rectangle { anchors.fill: parent; color: Qt.lighter(parent.parent.color, 1.12) }
                Rectangle { x: parent.index % 2 ? 0 : parent.d - 4; y: parent.index % 2 ? parent.d - 4 : 0; width: 4; height: 4; color: parent.parent.cork } }
        }
        Rectangle { z: -1; x: parent.up ? 8 : 4; y: parent.up ? 10 : 4; width: parent.width; height: parent.height; color: Qt.alpha(Cute.k("#290d1a"), parent.up ? 0.45 : 0.35) }
        Rectangle { z: -1; visible: parent.up; x: -3; y: -3; width: parent.width + 6; height: parent.height + 6; color: parent.edge }
    }

    component Page: Item {                  // the board, the table and the door slide past each other
        property bool here: false
        property int from: 1
        anchors.fill: parent; visible: opacity > 0; opacity: here ? 1 : 0; enabled: here
        transform: Translate { x: here ? 0 : from * 60; Behavior on x { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } } }
        Behavior on opacity { NumberAnimation { duration: 140 } }
    }
    Item {
        width: parent.width; height: 534
    Page { here: p.page === "board"; from: -1
      Column { width: parent.width; spacing: 12
        Item {
            width: parent.width; height: 40
            PxRect {
                width: 690; height: 40; radius: 20
                color: p.theme.cBase
                border.width: 2
                border.color: Qt.alpha(p.theme.cAccent, input.text ? 0.9 : 0.35)
                TextInput {
                    id: input
                    x: 18; width: parent.width - 36; anchors.verticalCenter: parent.verticalCenter
                    color: p.theme.cText; clip: true
                    font { family: p.theme.font; pixelSize: 15 }
                    focus: p.open
                    onTextChanged: if (p.open) p.refresh()
                    Keys.onPressed: e => {
                        e.accepted = true;
                        if (Vim.key(e, true) === Qt.Key_Escape) p.back();
                        else if (Vim.key(e, true) === Qt.Key_Return || Vim.key(e, true) === Qt.Key_Enter) p.paste();
                        else if (e.key === Qt.Key_C && (e.modifiers & Qt.ControlModifier) && !selectedText) p.copy();
                        else if (e.key === Qt.Key_E && (e.modifiers & Qt.ControlModifier)) p.lay_();
                        else if (e.key === Qt.Key_Space && (e.modifiers & Qt.ControlModifier)) p.tick();
                        else if (Vim.key(e, true) === Qt.Key_Down) p.step(0, 1);
                        else if (Vim.key(e, true) === Qt.Key_Up) p.step(0, -1);
                        else if (Vim.key(e, true) === Qt.Key_Left && !e.modifiers) p.step(-1, 0);
                        else if (Vim.key(e, true) === Qt.Key_Right && !e.modifiers) p.step(1, 0);
                        else if (Vim.key(e, true) === Qt.Key_Tab && !(e.modifiers & Qt.ShiftModifier)) p.turn(1);
                        else if (Vim.key(e, true) === Qt.Key_Backtab || Vim.key(e, true) === Qt.Key_Tab) p.turn(-1);
                        else if (Vim.key(e, true) === Qt.Key_Home && !text) p.go(0);
                        else if (Vim.key(e, true) === Qt.Key_End && !text) p.go(p.hits.length - 1);
                        else if (Vim.key(e, true) === Qt.Key_P && (e.modifiers & Qt.ControlModifier)) p.pin();
                        else if (Vim.key(e, true) === Qt.Key_S && (e.modifiers & Qt.ControlModifier)) p.send();
                        else if (Vim.key(e, true) === Qt.Key_Delete && cursorPosition === text.length) p.drop();
                        else e.accepted = false;
                    }
                    Text { visible: !parent.text; text: "search the board…"; color: Qt.alpha(p.theme.cSub, 0.6); font: parent.font }
                }
            }
            PixSprite {                         // sits on the frame and looks at what you point at
                art: "clipper"; c: 4; body: Cute.mint; accent: Cute.peach; x: 713; y: 12 - 4 + (p.took ? -6 : 0)
                visible: !runner.running; alive: p.open; mood: p.took || runner.running ? "happy" : p.loaded && !p.hits.length ? "sleepy" : "awake"
                look: { let q = p.cur ? p.places[p.cur.id] : null; return !q ? 0 : q.k < 3 ? -1 : 0; }
            }
        }

        Item {                                  // the board
            width: parent.width; height: 424
            Rectangle { x: 4; y: 6; width: parent.width; height: parent.height; color: Qt.rgba(0.1, 0, 0.05, 0.3) }
            Rectangle { anchors.fill: parent; color: p.wood }
            Rectangle { width: parent.width; height: 4; color: Qt.lighter(p.wood, 1.35) }
            Rectangle { y: parent.height - 4; width: parent.width; height: 4; color: Qt.darker(p.wood, 1.35) }
            Canvas {                            // cork
                x: 12; y: 12; width: parent.width - 24; height: parent.height - 24
                renderStrategy: Canvas.Immediate
                onPaint: {
                    let g = getContext("2d"), r0 = 41, rnd = () => (r0 = (r0 * 1103 + 377) % 2833) / 2833, tone = [Qt.darker(p.cork, 1.1), Qt.lighter(p.cork, 1.07), Qt.darker(p.cork, 1.2)].map(String);
                    g.fillStyle = String(p.cork); g.fillRect(0, 0, width, height);
                    for (let i = 0; i < 900; i++) { g.fillStyle = tone[i % 7 === 0 ? 2 : i % 2]; g.fillRect(Math.floor(rnd() * width / 4) * 4, Math.floor(rnd() * height / 4) * 4, i % 3 ? 4 : 8, 4); }
                    g.fillStyle = String(Qt.darker(p.wood, 1.5)); g.fillRect(0, 0, width, 6); g.fillRect(0, 0, 4, height);
                }
            }
            Flickable {
                id: board
                x: 12; y: 12; width: parent.width - 24; height: parent.height - 24
                clip: true; contentHeight: Math.max(height, p.tall); boundsBehavior: Flickable.StopAtBounds; acceptedButtons: Qt.NoButton
                onContentYChanged: p.stroll()
                NumberAnimation { id: glide; target: board; property: "contentY"; duration: 160; easing.type: Easing.OutCubic }
                Repeater {
                    model: ScriptModel { values: p.shown; objectProp: "id" }
                    Item {
                        id: it
                        required property var modelData
                        required property int index
                        readonly property var now: p.places[modelData.id] ?? null
                        property var last: ({ x: 0, y: 0, h: 80, k: 0, s: 0 })
                        onNowChanged: if (now) last = now
                        Component.onCompleted: { if (now) last = now; if (near) seen = true; }
                        readonly property bool gone: !!p.falling[modelData.id]
                        readonly property bool on: !!p.cur && p.cur.id === modelData.id
                        readonly property bool took: p.took === modelData.id
                        readonly property bool near: { return p.near(now ?? (gone ? last : null)); }       // only these are drawn
                        property bool seen: false
                        onNearChanged: if (near) seen = true
                        readonly property int kind: modelData.image ? 0 : p.hexOf(modelData) ? 1 : p.isLink(modelData) ? 2 : 3
                        readonly property int click: p.hits.findIndex(c => c.id === modelData.id)
                        readonly property bool ticked: p.ticked.includes(modelData.id)
                        readonly property bool waits: p.fresh.indexOf(modelData.id) >= p.hung       // not pinned up yet
                        readonly property int worn: p.worn(modelData)
                        property bool pressed_: false
                        property real come: p.strolling || p.loaded && it.index > 24 ? 1 : 0
                        NumberAnimation on come { running: come < 1 && !it.waits; from: 0; to: 1; duration: 240 + Math.min(it.index, 14) * 35; easing.type: Easing.OutBack }
                        property real fall: gone ? 1 : 0
                        Behavior on fall { SequentialAnimation { PauseAnimation { duration: it.last.s % 5 * 60 } NumberAnimation { duration: 420; easing.type: Easing.InQuad } } }
                        visible: (!!now || gone) && near
                        z: on || gone || took ? 5 : 0
                        x: last.x; y: last.y + fall * 520 - (1 - come) * 60
                        Behavior on x { enabled: it.come === 1; NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                        width: 172; height: last.h; opacity: Math.min(1, come * 1.5)
                        Item {
                            id: body
                            anchors.fill: parent
                            y: 0
                            transform: Translate { y: it.took ? -14 : it.on ? -4 : 0; Behavior on y { NumberAnimation { duration: 90 } } }
                            Loader { anchors.fill: parent; active: it.seen; sourceComponent: [photo, paint, tag, note][it.kind] }

                            Component {
                                id: photo
                                Paper {                         // polaroid
                                    worn: it.worn; up: it.on; color: Cute.k("#fff2f6"); edge: Cute.accent
                                    readonly property int foot: it.modelData.name ? 52 : 36
                                    Rectangle { x: 8; y: 8; width: parent.width - 16; height: parent.height - parent.foot; color: Cute.crust }
                                    Image {
                                        id: pic
                                        readonly property string file: p.tmp + "/" + String(it.modelData.id).replace(":", "")
                                        x: 8; y: 8; width: parent.width - 16; height: parent.height - parent.foot; asynchronous: true; cache: false; fillMode: Image.PreserveAspectCrop; sourceSize.width: 312
                                        source: p.ready[it.modelData.id] ? "file://" + file : ""
                                        Component.onCompleted: if (!p.ready[it.modelData.id]) p.fetch(it.modelData.id)
                                    }
                                    Text { visible: pic.status !== Image.Ready; anchors.centerIn: pic; text: pic.status === Image.Error ? "?" : "…"; color: Cute.pink; font { family: p.theme.font; pixelSize: 16 } }
                                    Text { visible: !!it.modelData.name; x: 10; y: parent.height - 40; width: parent.width - 20; elide: Text.ElideRight; text: it.modelData.name; textFormat: Text.PlainText; color: Cute.crust; font { family: p.theme.font; pixelSize: 14 } }
                                    Text { x: 10; y: parent.height - 22; text: it.modelData.dim || it.modelData.size; color: Qt.darker(Cute.overlay0, 1.5); font { family: p.theme.font; pixelSize: 12 } }
                                }
                            }
                            Component {
                                id: note
                                Paper {                         // sticky note
                                    readonly property color ink: Qt.tint([Cute.butter, Cute.pink, Cute.mint, Cute.mauve, Cute.peach][it.last.s % 5], Qt.rgba(1, 1, 1, it.worn * 0.2))
                                    readonly property int head: it.modelData.name ? 18 : 0
                                    worn: it.worn; up: it.on; color: ink
                                    Rectangle { width: parent.width; height: 16; color: Qt.darker(parent.ink, 1.1) }
                                    Rectangle { anchors { right: parent.right; bottom: parent.bottom } width: 12; height: 12; color: Qt.darker(parent.ink, 1.25) }
                                    Rectangle { anchors { right: parent.right; bottom: parent.bottom } width: 6; height: 6; color: Qt.darker(parent.ink, 1.5) }
                                    Text { visible: parent.head > 0; x: 10; y: 20; width: parent.width - 20; elide: Text.ElideRight; text: it.modelData.name; textFormat: Text.PlainText; color: Cute.crust; font { family: p.theme.font; pixelSize: 15 } }
                                    Text { x: 10; y: 22 + parent.head; opacity: parent.head ? 0.72 : 1; width: parent.width - 20; height: parent.height - 28 - parent.head; text: it.modelData.files ? it.modelData.text.trim().split(/\s+/).map(f => { try { return decodeURIComponent(f.split("/").pop()); } catch (e) { return f; } }).join("\n") : it.modelData.text.trim() || "(only spaces)"; textFormat: Text.PlainText; wrapMode: Text.Wrap; elide: Text.ElideRight; maximumLineCount: Math.max(1, Math.floor(height / 17)); lineHeightMode: Text.FixedHeight; lineHeight: 17; color: Cute.crust; font { family: p.theme.font; pixelSize: 13 } }
                                }
                            }
                            Component {
                                id: tag
                                Paper {                         // luggage tag
                                    worn: it.worn; up: it.on; color: "#cfe3ff"; edge: Cute.accent
                                    readonly property string bare: it.modelData.text.trim().replace(/^https?:\/\//i, "").replace(/^www\./i, "")
                                    Rectangle { width: 8; height: parent.height; color: "#8fb4ec" }
                                    Text { x: 18; y: 20; width: parent.width - 28; elide: Text.ElideRight; text: it.modelData.name || parent.bare.split(/[\/?#]/)[0]; textFormat: Text.PlainText; color: "#2c3f6e"; font { family: p.theme.font; pixelSize: 15 } }
                                    Text { x: 18; y: 42; width: parent.width - 28; height: 34; text: parent.bare.slice(parent.bare.split(/[\/?#]/)[0].length) || "/"; textFormat: Text.PlainText; wrapMode: Text.WrapAnywhere; elide: Text.ElideRight; maximumLineCount: 2; color: "#5670a8"; font { family: p.theme.font; pixelSize: 11 } }
                                }
                            }
                            Component {
                                id: paint
                                Paper {                         // paint sample of a copied colour
                                    worn: it.worn; up: it.on; color: Cute.k("#fff2f6"); edge: Cute.accent
                                    Rectangle { x: 6; y: 6; width: parent.width - 12; height: parent.height - 34; color: p.hexOf(it.modelData) || "black" }
                                    Text { x: 10; y: parent.height - 22; text: it.modelData.name || p.hexOf(it.modelData); color: Cute.crust; font { family: p.theme.font; pixelSize: 13 } }
                                }
                            }
                            PixSprite { visible: it.modelData.pinned; art: "pushpin"; c: 3; accent: Cute.accent; body: Cute.accent; x: parent.width / 2 - 10; y: -8 }
                            Rectangle {                         // or a bit of striped tape
                                visible: !it.modelData.pinned; x: 56 + it.last.s % 3 * 8; y: -6; width: 48; height: 14; color: Qt.alpha([Cute.mint, Cute.pink, Cute.butter][it.last.s % 3], 0.85)
                                Row { x: 6; spacing: 6; Repeater { model: 4; Rectangle { width: 5; height: 14; color: Qt.rgba(1, 1, 1, 0.35) } } }
                            }
                        }
                        Rectangle {                             // a code or a password: it falls off by itself
                            visible: !!it.modelData.soon; x: 0; y: parent.height - 20; width: sn.implicitWidth + 14; height: 20; color: Cute.crust
                            Text { id: sn; anchors.centerIn: parent; text: p.left_(it.modelData).replace(/ minutes?/, "m").replace("a", "1"); color: Cute.butter; font { family: p.theme.font; pixelSize: 13 } }
                        }
                        MouseArea {
                            property point was: Qt.point(-1, -1)
                            property point down: Qt.point(0, 0)
                            property bool far: false
                            anchors.fill: parent; enabled: !it.gone; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; preventStealing: true
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            onPressed: e => { down = Qt.point(e.x, e.y); far = false; it.pressed_ = e.button === Qt.LeftButton; if (it.pressed_) { p.grip(it.modelData); p.lift(it.modelData); } }
                            onReleased: it.pressed_ = false
                            onCanceled: it.pressed_ = false
                            onPositionChanged: e => {
                                if (it.pressed_) { if (far || Math.abs(e.x - down.x) + Math.abs(e.y - down.y) > 14) { far = true; p.carry(it.modelData, it); } return; }
                                let q = mapToItem(null, e.x, e.y); if (was.x >= 0 && Math.abs(q.x - was.x) + Math.abs(q.y - was.y) > 1 && it.click >= 0) p.at = it.click; was = q; }
                            onClicked: e => { if (it.click < 0 || far) return; p.at = it.click; if (e.button === Qt.RightButton) p.lay_(it.click); else if (e.modifiers & Qt.ControlModifier) p.tick(it.click); else p.paste(it.click); }
                        }
                        Rectangle {                             // tick several; the number is the order they go in
                            visible: !it.gone && !it.took && (it.ticked || it.on || p.ticked.length > 0); x: -6; y: -10; width: 26; height: 26; color: it.ticked ? Cute.accent : tm.containsMouse ? Cute.pink : "#fff6fa"
                            border { width: 3; color: Cute.crust }
                            Text { anchors.centerIn: parent; text: it.ticked ? p.ticked.indexOf(it.modelData.id) + 1 : ""; color: Cute.crust; font { family: p.theme.font; pixelSize: 15 } }
                            MouseArea { id: tm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: p.tick(it.click) }
                        }
                        Row {
                            visible: it.on && !it.took && !it.gone; anchors { right: parent.right; rightMargin: 2; bottom: parent.bottom; bottomMargin: 6 } spacing: 2
                            Repeater {
                                model: 3
                                Rectangle {
                                    required property int index
                                    width: 26; height: 26; color: bm.containsMouse ? Cute.accent : Cute.crust
                                    PixIcon { anchors.centerIn: parent; icon: ["󰍉", it.modelData.pinned ? "󰐄" : "󰐃", "󰅖"][parent.index]; size: 15; color: bm.containsMouse ? Cute.crust : "#fff6fa" }
                                    MouseArea { id: bm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: [p.lay_, p.pin, p.drop][parent.index](it.click) }
                                }
                            }
                        }
                        Rectangle {                             // stamp
                            visible: it.took; anchors.centerIn: parent; width: st.implicitWidth + 20; height: 30; color: Cute.accent
                            Rectangle { anchors { fill: parent; margins: 3 } color: "transparent"; border { width: 2; color: "#fff6fa" } }
                            Text { id: st; anchors.centerIn: parent; text: p.stamp; color: "#fff6fa"; font { family: p.theme.font; pixelSize: 16 } }
                        }
                    }
                }
            }
            PixSprite {                         // off his seat, pinning up what is new
                readonly property var spot: p.places[p.fresh[Math.min(p.hung, p.fresh.length - 1)]] ?? null
                visible: runner.running && !!spot; art: "clipper"; c: 4; body: Cute.mint; accent: Cute.peach; mood: "happy"
                x: spot ? spot.x + 70 : 700; y: spot ? Math.max(-14, spot.y - 26 - board.contentY) : 0
                Behavior on x { NumberAnimation { duration: 170; easing.type: Easing.OutCubic } }
                Behavior on y { NumberAnimation { duration: 170; easing.type: Easing.OutBack } }
            }
            Rectangle {                         // the drawers of the pinned ones
                visible: p.lid > 0; x: 12; y: 12; width: parent.width - 24; height: 40; color: p.wood
                Rectangle { y: 36; width: parent.width; height: 4; color: Qt.darker(p.wood, 1.35) }
                Row { x: 10; y: 5; spacing: 8
                    Repeater { model: [""].concat(p.drawers.slice(0, 7)); CuteChip { required property string modelData; text: modelData || "every drawer"; tint: Cute.butter; on: p.drawer === modelData; onTapped: p.drawer = modelData } } }
            }
            Rectangle {                         // how far down the board you are
                visible: p.tall > board.height; x: parent.width - 9; width: 6; height: Math.max(24, Math.round(board.height * board.height / p.tall / 4) * 4); y: 12 + Math.round((board.height - height) * board.contentY / Math.max(1, p.tall - board.height)); color: Cute.accent
            }
            Paper {
                visible: p.loaded && p.hits.length === 0; anchors.centerIn: parent; width: p.remembering ? 200 : 300; height: p.remembering ? 70 : 96; color: Cute.butter
                Column { anchors.centerIn: parent; spacing: 4
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: !p.remembering ? "clipboard history is off" : p.all.length ? "nothing like that" : "nothing copied yet"; color: Cute.crust; font { family: p.theme.font; pixelSize: 15 } }
                    Text { visible: !p.remembering; anchors.horizontalCenter: parent.horizontalCenter; text: "click to remember what u copy ♡"; color: Qt.alpha(Cute.crust, 0.7); font { family: p.theme.font; pixelSize: 12 } } }
                MouseArea { anchors.fill: parent; enabled: !p.remembering; cursorShape: Qt.PointingHandCursor
                    onClicked: { Cute.sfx("on"); Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/cute-clip", "on"]); } }
            }
        }
        Item {
            width: parent.width; height: 46
            Row {
                visible: !p.ticked.length; y: 2; spacing: 8
                Repeater { model: p.tabs; CuteChip { required property string modelData; text: modelData; on: p.want === modelData; onTapped: p.want = modelData } }
            }
            Row {                               // several ticked
                visible: p.ticked.length > 0; y: 2; spacing: 8
                Text { height: 28; verticalAlignment: Text.AlignVCenter; text: p.ticked.length + " picked"; color: p.theme.cText; font { family: p.theme.font; pixelSize: 15 } }
                CuteChip { text: p.ticked.length < 2 ? "paste" : p.pics ? "paste one by one" : "paste together"; on: true; tint: Cute.mint; onTapped: p.pasteAll() }
                CuteChip { visible: p.ticked.length > 1 && !p.pics; text: "fill in a form"; on: true; tint: Cute.butter; onTapped: p.pasteAll("form") }
                CuteChip { text: "throw away"; onTapped: { let l = p.all.filter(c => p.ticked.includes(c.id)); p.run("drop", ...p.ticked); p.ticked = []; Cute.sfx("off"); p.shed(l); } }
                CuteChip { text: "never mind"; onTapped: p.ticked = [] }
            }
            Text { y: 35; width: 500; elide: Text.ElideRight; text: p.said || p.about(p.cur); textFormat: Text.PlainText; color: Qt.alpha(p.theme.cSub, 0.9); font { family: p.theme.font; pixelSize: 13 } }
            CuteChip { visible: !p.ticked.length; y: 2; anchors { right: parent.right; rightMargin: 150 } text: "who can pin"; onTapped: p.page = "door" }
            Item {                              // the bin empties the board
                visible: p.all.some(c => !c.pinned); anchors.right: parent.right; width: bin.width + wipeText.implicitWidth + 12; height: 46
                Text { id: wipeText; y: 17; text: p.sure ? "sure? click again" : "clear all"; color: p.sure ? p.theme.cAccent : cm.containsMouse ? p.theme.cText : p.theme.cSub; font { family: p.theme.font; pixelSize: 13 } }
                PixSprite { id: bin; anchors.right: parent.right; y: 8; art: "bin"; c: 3; body: p.sure ? Cute.accent : cm.containsMouse ? Cute.pink : Cute.mauve; transform: Translate { x: p.sure ? (p.beat % 2 ? 2 : -2) : 0 } }
                MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: p.wipe() }
            }
        }
      }
    }
    Page { here: p.page === "table"; CuteClipTable { id: table; anchors.fill: parent; p: p_ } }
    Page { here: p.page === "door"; CuteClipDoor { anchors.fill: parent; p: p_; on: p.page === "door" } }
    }
    readonly property var p_: p
    back: [
        Canvas {                            // striped wallpaper
            anchors.fill: parent
            renderStrategy: Canvas.Immediate
            onPaint: {
                let g = getContext("2d"), W = width, H = height; g.clearRect(0, 0, W, H);
                for (let x = 0, i = 0; x < W; x += 20, i++) { g.fillStyle = String(i % 2 ? Cute.surface0 : Qt.tint(Cute.surface0, Qt.alpha(Cute.shade, 0.22))); g.fillRect(x, 0, 20, H); }
                for (let j = 0; j < 6; j++) { let k = Math.round(6 - Math.sqrt(36 - (5.5 - j) * (5.5 - j))) * 4; for (let y of [j * 4, H - 4 - j * 4]) { g.clearRect(0, y, k, 4); g.clearRect(W - k, y, k, 4); } }
            }
        }
    ]
}
