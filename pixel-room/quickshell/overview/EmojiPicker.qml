// Super+. : a claw machine full of emoji, kaomoji, symbols and my stickers. My own faces and sets sit on the kaomoji page. It drops what you pick into the window you came from.
// Type to search, arrows move, Tab / Shift+Tab changes the page. Enter or a click grabs, Ctrl+C only copies, Ctrl+Space or Ctrl+click collects several
// (Enter then drops them all, Ctrl+S keeps them as a set), Ctrl+P or a right click puts one on the shelf, Ctrl+T or holding a hand picks its colour,
// F1 or the sticker = how to play, Ctrl+V on the stickers page takes the picture you copied, Delete throws one of mine away, Esc goes back. The octopus grabs a surprise.
// emoji.json comes from emoji-build.py, faces and symbols are in Faces.js, stickers.py keeps ~/Pictures/Stickers, `cute-clip emit` does the pasting.
// What I picked, my shelf and my sets are in ~/.local/state/cute-emoji.json (mine, never in the repo).
import QtQuick
import Quickshell
import Quickshell.Io
import "Faces.js" as Faces
import "pixelui" // PIXEL

Pop {
    id: p
    cardWidth: 640; ears: Cute.mint
    property int beat: 0                    // bulbs and the octopus
    Timer { running: p.open; repeat: true; interval: p.busy ? 110 : 480; onTriggered: p.beat++ }
    property bool fresh: false              // the capsules tumble in
    Timer { id: settle; interval: 900; onTriggered: p.fresh = false }
    property int lean: 0                    // joystick: -1 left, 1 right
    Timer { id: upright; interval: 170; onTriggered: p.lean = 0 }
    function nudge(dir) { lean = dir; upright.restart(); if (dir < 0) grid.moveCurrentIndexLeft(); else grid.moveCurrentIndexRight(); }
    readonly property color cab: Cute.isLight ? Cute.milk : Qt.tint(Cute.k("#8a5fb8"), Qt.alpha(Cute.shade, 0.5))
    readonly property color oak: Cute.isLight ? Cute.butter : Qt.tint(Cute.butter, Qt.alpha(Cute.crust, 0.35))
    readonly property var pages: ["emoji", "kaomoji", "symbols", "stickers"]
    property int tab: 0
    readonly property bool round: tab === 0 || tab === 2      // capsules; the rest are tickets or pictures
    // the buttons under the glass: jump to a kind (first emoji of it), or search for a word
    readonly property var kinds: tab === 0 ? [["😀", "😀"], ["👋", "👋"], ["🐵", "🐰"], ["🍇", "🍓"], ["🌍", "🏠"], ["🎃", "🎮"], ["👓", "💡"], ["🏧", "💟"], ["🏁", "🚩"]]
        : tab === 2 ? [["hearts", "♡"], ["stars", "★"], ["flowers", "✿"], ["arrows", "→"], ["lines", "…"], ["shapes", "●"], ["maths", "∞"], ["money", "€"]] : []
    function jump(k) {
        input.text = ""; refresh();
        let at = -1;
        if (tab === 2) at = shown_.findIndex((e, i) => i >= early && e[2] === k);
        else { let i = emoji.findIndex(e => e[0] === k), up = shown_.slice(0, early).map(e => e[0]); while (emoji[i] && up.includes(emoji[i][0])) i++; if (emoji[i]) at = shown_.findIndex(e => e[0] === emoji[i][0]); }
        if (at < 0) return; grid.currentIndex = at; grid.positionViewAtIndex(at, GridView.Beginning);
    }
    // a capsule as a tiny picture, so a whole pile costs almost nothing
    function ball(c, lit) {
        let n = 13, out = "", q = v => String(v), dark = q(Qt.darker(c, Cute.isLight ? 1.25 : 1.7)), put = (x, y, f, a) => out += '<rect x="' + x + '" y="' + y + '" width="1" height="1" fill="' + f + '" fill-opacity="' + a + '"/>';
        for (let y = 0; y < n; y++) for (let x = 0; x < n; x++) {
            let d = Math.hypot(x - 6, y - 6); if (d > 6.6) continue;
            if (d > 5.6) put(x, y, lit ? "#fff6fa" : dark, 1);
            else if (y === 8) put(x, y, dark, 0.9);
            else if (y > 8) { let b = Cute.isLight ? Qt.tint(c, Qt.alpha("#ffffff", 0.3)) : c; put(x, y, q(x > 8 ? Qt.darker(b, 1.1) : b), 1); }
            else put(x, y, "#ffffff", x < 4 && y < 4 ? 0.6 : 0.2);
        }
        return "data:image/svg+xml;utf8," + encodeURIComponent('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 13 13" shape-rendering="crispEdges">' + out + '</svg>');
    }
    readonly property color frame: Qt.darker(Cute.accent, Cute.isLight ? 1.35 : 1.9)      // the machine's dark edges
    readonly property var inks: [Cute.accent, Cute.butter, Cute.mauve, Cute.mint, Cute.peach]
    readonly property var balls: inks.map(c => ball(c, false))
    readonly property var lits: inks.map(c => ball(c, true))
    readonly property string goldBall: ball("#ffc93c", true)
    property var emoji: []
    property var stickers: []               // [path, name, words, "", gif]
    property var shown_: []                 // [what, name, words, its light-skin version, gif]
    property int early: 0                   // so many at the front are out of order: my shelf, the golden one, the ones I used last

    // ---- what it remembers ----
    readonly property string stateDir: Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state"
    property var mem: ({ recent: {}, fav: {}, learn: {}, mine: [], tone: 0, gold: "" })
    function keep(k, v) { let m = Object.assign({}, mem); m[k] = v; mem = m; if (!Showcase.on) memory.setText(JSON.stringify(m)); }
    function list(k) { return mem[k][pages[tab]] || []; }
    function keepIn(k, l) { let o = Object.assign({}, mem[k]); o[pages[tab]] = l; keep(k, o); }
    FileView { id: memory; path: p.stateDir + "/cute-emoji.json"; blockLoading: true; printErrors: false; atomicWrites: true }
    FileView { id: before; path: ""; blockLoading: true; printErrors: false }
    FileView { id: db; path: ""; blockLoading: true }
    function wake() {
        if (emoji.length) return;
        db.path = Quickshell.shellPath("emoji.json"); try { emoji = JSON.parse(db.text()); db.path = ""; } catch (e) { console.warn("emoji.json", e); }
        try { let j = JSON.parse(memory.text()); mem = Object.assign({}, mem, j); }
        catch (e) { before.path = stateDir + "/emoji-recent.json"; try { let j = JSON.parse(before.text()); mem = Object.assign({}, mem, { recent: { emoji: j.emoji || [], kaomoji: j.faces || [] } }); } catch (e) {} }      // from before it had more pages
    }

    // ---- skin colours ----
    readonly property var tones: ["", "🏻", "🏼", "🏽", "🏾", "🏿"]
    function dress(e, t) { let k = t ?? mem.tone; return k && e && e[3] ? e[3].replace(/🏻/g, tones[k]) : e ? e[0] : ""; }
    property int toneAt: -1                 // the little row of colours is open
    readonly property bool toned: !!(cur && cur[3])
    function openTones() { if (!toned || busy) return; toneAt = mem.tone; Cute.sfx("on"); }
    function tone(k) { keep("tone", k); toneAt = -1; Cute.sfx("ok"); }

    function file(e) { return e && /^\/.+\.(png|jpe?g|webp|gif|bmp|avif)$/i.test(e[0]) ? "file://" + encodeURI(e[0]).replace(/#/g, "%23").replace(/\?/g, "%3F") : ""; }      // a sticker's picture (some faces start with / too)
    // ---- searching ----
    readonly property var cur: shown_[grid.currentIndex] ?? null
    readonly property string today: Qt.formatDate(new Date(), "yyyy-MM-dd")
    readonly property string gold: { if (!emoji.length) return ""; let h = 7; for (let c of today) h = (h * 33 + c.charCodeAt(0)) % 1000003; return emoji[h % (emoji.length - 270)][0]; }      // the golden capsule: another one every day (no flags)
    readonly property bool goldLeft: mem.gold !== today
    function all() {
        if (tab === 0) return emoji;
        if (tab === 1) return (Showcase.on ? [] : mem.mine.map(m => [m.t, m.n, m.n + " mine", ""])).concat(Faces.faces.map(f => [f[0], f[1], f[1], ""]));
        if (tab === 2) return Faces.symbols.map(f => [f[0], f[1], f[2], ""]);
        return Showcase.on ? [] : stickers;
    }
    function refresh(stay) {
        let words = input.text.toLowerCase().trim().split(/\s+/).filter(x => x), a = all(), out, at = stay ? grid.currentIndex : 0, y = grid.contentY; early = 0; toneAt = -1;
        if (!words.length) {
            let f = list("fav").map(c => a.find(e => e[0] === c)).filter(e => e), r = tab > 2 ? [] : (tab === 1 ? mem.mine.map(m => m.t) : []).concat(list("recent")).filter((c, i, l) => l.indexOf(c) === i && !list("fav").includes(c)).map(c => a.find(e => e[0] === c)).filter(e => e);
            let up = f.concat(r); shelf = f.length;
            if (tab === 0 && goldLeft && gold) { up = up.filter((e, i) => i < f.length || e[0] !== gold); if (!f.some(e => e[0] === gold)) up.splice(Math.min(up.length, f.length + 4 + gold.charCodeAt(1) % 9), 0, a.find(e => e[0] === gold)); }
            let got = new Set(up.map(e => e[0])); early = up.length; out = up.concat(a.filter(e => !got.has(e[0])));
        } else {        // what I took for this word before, whole words, words that start with it, then anything containing it
            shelf = 0;
            let q = words.join(" "), was = Object.assign({}, mem.learn[pages[tab] + " " + q] || {}), part = {};
            if (q.length > 1) for (let k in mem.learn) if (k.startsWith(pages[tab] + " " + q)) for (let e in mem.learn[k]) part[e] = 1;
            let score = e => words.reduce((s, w) => { if (s < 0) return s; let t = " " + e[2].toLowerCase() + " ", n = " " + e[1].toLowerCase() + " ";
                let k = n.indexOf(" " + w + " ") >= 0 ? 4 : t.indexOf(" " + w + " ") >= 0 ? 3 : n.indexOf(" " + w) >= 0 || t.indexOf(" " + w) >= 0 ? 2 : n.indexOf(w) >= 0 || t.indexOf(w) >= 0 ? 1 : -1;
                return k < 0 ? -1 : s + k; }, 0);
            out = a.map((e, i) => { let s = score(e); return [s <= 0 ? s : s + (was[e[0]] || 0) * 100 + (part[e[0]] ? 5 : 0), i, e]; }).filter(x => x[0] > 0).sort((a, b) => b[0] - a[0] || a[1] - b[1]).map(x => x[2]);
        }
        shown_ = out; grid.currentIndex = Math.max(0, Math.min(out.length - 1, at)); if (stay) { grid.forceLayout(); grid.contentY = Math.max(0, Math.min(y, grid.contentHeight - grid.height)); } else grid.positionViewAtBeginning();
    }
    property int shelf: 0                   // so many of them stand on my shelf
    function turn(d) { goto_((tab + d + pages.length) % pages.length); Cute.sfx("tick", 0.6); }
    function goto_(k) {                    // empties the glass first: laying the old page out in the new page's sizes took a quarter of a second
        if (busy || k === tab) return; shown_ = []; tab = k; sure = false; fresh = true; settle.restart(); if (input.text) input.text = ""; else refresh(); if (k === 3) box_.running = true; }
    function star() {                       // onto my shelf, or off it
        let e = cur; if (!e || busy) return; let l = list("fav"), has = l.includes(e[0]);
        keepIn("fav", has ? l.filter(x => x !== e[0]) : l.concat([e[0]])); Cute.sfx(has ? "off" : "pin"); refresh(true);
    }

    // ---- grabbing ----
    property string win: ""                 // the window you came from
    Process { id: whence; command: ["hyprctl", "-j", "activewindow"]; stdout: StdioCollector { onStreamFinished: { let w = {}; try { w = JSON.parse(text); } catch (e) {} p.win = w.address || ""; } } }
    readonly property string tool_: Quickshell.env("HOME") + "/.local/bin/cute-clip"
    property bool busy: false               // it's bringing the last one, then the machine goes away
    property bool haul: false               // the claw is carrying something
    property var load: null                 // what hangs on it
    property int loadN: 0
    property bool loadGold: false
    property var tray: []                   // collected: plain text, in order
    property var door: []                   // what lies behind the prize door
    property string word: ""                // said on the little screen
    Timer { id: hush; interval: 1600; onTriggered: p.word = "" }
    function say(t) { word = t; hush.restart(); }
    function learnt(e) {
        let r = [e[0]].concat(list("recent").filter(x => x !== e[0])).slice(0, tab === 1 ? 9 : 18), q = input.text.toLowerCase().trim().split(/\s+/).join(" ");
        if (tab < 3) keepIn("recent", r);
        if (q) { let k = pages[tab] + " " + q, l = Object.assign({}, mem.learn), was = Object.assign({}, l[k] || {}); was[e[0]] = (was[e[0]] || 0) + 1; delete l[k]; l[k] = was; let ks = Object.keys(l); if (ks.length > 200) delete l[ks[0]]; keep("learn", l); }
        if (isGold(e)) { keep("gold", today); party.go(claw.x, claw.y + 40, true); Cute.sfx("golden"); return true; }
        return false;
    }
    function isGold(e) { return !!e && tab === 0 && goldLeft && e[0] === gold; }
    function carry(i) {                     // the claw closes, lifts it and lets it fall behind the door
        if (trip.running) trip.complete();
        load = shown_[i]; loadN = i; loadGold = isGold(load); trip.fromX = claw.x; trip.fromY = claw.y; haul = true; trip.start();
    }
    function send(kind, what, paste) { Quickshell.execDetached([tool_, "emit", paste ? win || "-" : "-", kind, what]); }
    function grab(paste) {                  // Enter: everything I collected, or just this one
        if (busy || !open) return; let e = cur;
        if (tray.length) { send("text", tray.join(""), paste); busy = true; say(paste && win ? "there u go!" : "copied!"); Cute.sfx("ok"); bye.interval = 260; bye.restart(); return; }
        if (!e) return;
        if (tab === 3) send("file", e[0], paste); else send("text", dress(e), paste);
        carry(grid.currentIndex); let g = learnt(e); busy = true; if (!g) Cute.sfx("claw"); say(g ? "the golden one!" : paste && win ? "there u go!" : "copied!"); bye.interval = g ? 700 : 400; bye.restart();
    }
    function collect(i) {
        let e = shown_[i ?? grid.currentIndex]; if (!e || busy) return;
        if (tab === 3) { say("one picture at a time"); Cute.sfx("bad"); return; }
        carry(i ?? grid.currentIndex); tray = tray.concat([dress(e)]); if (!learnt(e)) Cute.sfx("claw");
    }
    function untray(whole) { if (!tray.length) return false; tray = whole ? [] : tray.slice(0, -1); door = whole ? [] : door.slice(1); Cute.sfx("off"); return true; }
    function surprise() { if (busy || !shown_.length) return; let i = Math.floor(Math.random() * shown_.length); grid.currentIndex = i; grid.positionViewAtIndex(i, GridView.Center); say("surprise!"); luck.restart(); }
    Timer { id: luck; interval: 260; onTriggered: if (p.tab !== 3) p.collect() }      // once the claw is above it
    Timer { id: bye; interval: 400; onTriggered: p.close() }

    // ---- my own things ----
    property bool sure: false               // "throw away" asks once more
    Timer { id: calm; interval: 2500; onTriggered: p.sure = false }
    readonly property bool own: !!cur && (tab === 3 || tab === 1 && mem.mine.some(m => m.t === cur[0]))
    function toss() {
        if (!own || busy) return; if (!sure) { sure = true; calm.restart(); return; } sure = false; let t = cur[0]; Cute.sfx("off");
        if (tab === 3) { stick(["bin", t]); return; }
        keep("mine", mem.mine.filter(m => m.t !== t)); refresh(true);
    }
    readonly property string script: Quickshell.shellPath("stickers.py")
    function stick(a) { if (helper.running) return; helper.what = a[0]; helper.command = ["python3", script].concat(a); helper.running = true; }
    Process { id: helper; property string what; onExited: c => { if (what === "add") { p.say(c === 0 ? "a new sticker!" : "no picture there"); Cute.sfx(c === 0 ? "yay" : "bad"); } box_.running = true; } }
    Process { id: box_; command: ["python3", p.script, "list"]; stdout: StdioCollector { onStreamFinished: { let l = []; try { l = JSON.parse(text); } catch (e) {} p.stickers = l.map(s => [s.path, s.name, s.name, "", s.gif]); if (p.tab === 3) p.refresh(true); } } }
    function browse() {                     // the file window can't sit above this one: step aside, come back with the stickers
        Quickshell.execDetached(["bash", "-c", 'mapfile -t f < <(zenity --file-selection --multiple --separator=$\'\\n\' --title="pick some stickers" --file-filter="pictures | *.png *.jpg *.jpeg *.webp *.gif *.bmp *.avif" 2>/dev/null); [ ${#f[@]} -gt 0 ] && python3 "$1" add "${f[@]}"; qs -c overview ipc call emoji page stickers', "_", script]); close();
    }
    property string sheet: ""               // writing on a ticket: face | set | name
    function write(kind) { if (busy) return; sheet = kind; what.text = kind === "set" ? tray.join("") : ""; label.text = kind === "name" && cur ? cur[1] : ""; Cute.sfx("on"); (kind === "face" ? what : label).forceActiveFocus(); }
    readonly property var guide: [["Enter", "drop it in ur app"], ["Ctrl C", "only copy it"], ["Ctrl Space", "collect a few"], ["Ctrl S", "keep them as a set"], ["Ctrl P", "on or off ur shelf"], ["Ctrl T", "skin colour"],
        ["Tab", "next page"], ["Ctrl V", "add a copied sticker"], ["Delete", "toss one of urs"], ["right click", "on or off ur shelf"], ["hold", "skin colour"], ["octopus", "a surprise one"]]
    function help() { if (busy) return; if (sheet === "guide") { putAway(); Cute.sfx("off"); return; } if (sheet) return; toneAt = -1; sheet = "guide"; Cute.sfx("on"); input.forceActiveFocus(); }      // the "how to play" sticker, or F1
    function putAway() { sheet = ""; input.forceActiveFocus(); }
    function save() {
        let t = what.text.trim(), n = label.text.trim();
        if (sheet === "name") { if (n && cur) stick(["name", cur[0], n]); putAway(); Cute.sfx("ok"); return; }
        if (!t) { Cute.sfx("bad"); what.forceActiveFocus(); return; }
        keep("mine", [{ t: t, n: n || (sheet === "set" ? "my set" : "my own"), face: sheet === "face" }].concat(mem.mine.filter(m => m.t !== t))); if (sheet === "set") tray = [];
        putAway(); Cute.sfx("yay"); say("saved!"); if (tab !== 1) goto_(1); else refresh();
    }

    property alias line: input
    function show(page) {
        wake(); shown_ = []; win = ""; whence.running = true; busy = false; haul = false; trip.stop(); tray = []; door = []; sheet = ""; sure = false; word = ""; tab = Math.max(0, pages.indexOf(page || "emoji")); if (tab === 3) box_.running = true;
        fresh = true; settle.restart(); input.text = ""; refresh(); open = true; input.forceActiveFocus();
    }
    function swap() { turn(1); }            // for testing
    function pick() { grab(false); }

    Item {
        width: parent.width; height: 40
        PxRect {
            width: parent.width - tabs.width - 14; height: 40; radius: 20
            color: Cute.isLight ? Qt.alpha(Cute.surface0, 0.92) : Qt.alpha(Cute.k("#241421"), 0.75)
            border.width: 2
            border.color: input.text ? Cute.accent : Qt.alpha(Cute.mint, 0.45)
            TextInput {
                id: input
                x: 18; width: parent.width - 32; anchors.verticalCenter: parent.verticalCenter
                color: p.theme.cText; clip: true
                font { family: p.theme.font; pixelSize: 15 }
                focus: p.open
                onTextChanged: if (p.open) p.refresh()
                Keys.onPressed: e => {
                    let k = Vim.key(e, true), ctrl = e.modifiers & Qt.ControlModifier; e.accepted = true;
                    if (k === Qt.Key_F1) { p.help(); return; }
                    if (p.sheet === "guide") { if (![Qt.Key_Control, Qt.Key_Shift, Qt.Key_Alt, Qt.Key_Meta].includes(e.key)) p.help(); return; }
                    if (p.toneAt >= 0) {
                        if (k === Qt.Key_Escape) p.toneAt = -1; else if (k === Qt.Key_Left) p.toneAt = (p.toneAt + 5) % 6; else if (k === Qt.Key_Right) p.toneAt = (p.toneAt + 1) % 6; else if (k === Qt.Key_Return || k === Qt.Key_Enter) p.tone(p.toneAt);
                        return;
                    }
                    if (k === Qt.Key_Escape) { if (text) text = ""; else if (!p.untray(true)) p.close(); }
                    else if (p.busy) return;
                    else if (k === Qt.Key_Backtab || k === Qt.Key_Tab) p.turn(k === Qt.Key_Backtab || e.modifiers & Qt.ShiftModifier ? -1 : 1);
                    else if (k === Qt.Key_Return || k === Qt.Key_Enter) p.grab(true);
                    else if (ctrl && k === Qt.Key_Space) p.collect();
                    else if (ctrl && k === Qt.Key_C && !selectedText) p.grab(false);
                    else if (ctrl && k === Qt.Key_P) p.star();
                    else if (ctrl && k === Qt.Key_T) p.openTones();
                    else if (ctrl && k === Qt.Key_S) { if (p.tray.length) p.write("set"); }
                    else if (ctrl && k === Qt.Key_V && p.tab === 3) p.stick(["add"]);
                    else if (k === Qt.Key_Backspace && !text) p.untray();
                    else if (k === Qt.Key_Delete && cursorPosition === text.length) p.toss();
                    else if (k === Qt.Key_Right) p.nudge(1);
                    else if (k === Qt.Key_Left) p.nudge(-1);
                    else if (k === Qt.Key_Down) grid.moveCurrentIndexDown();
                    else if (k === Qt.Key_Up) grid.moveCurrentIndexUp();
                    else e.accepted = false;
                }
                Text { visible: !parent.text; text: "search…"; color: Qt.alpha(p.theme.cSub, 0.6); font: parent.font }
            }
        }
        Row {
            id: tabs
            anchors { right: parent.right; verticalCenter: parent.verticalCenter } spacing: 6
            Repeater { model: p.pages; CuteChip { required property string modelData; required property int index; text: modelData; on: p.tab === index; onTapped: { p.goto_(index); input.forceActiveFocus(); } } }
        }
    }

    Item {                                  // the glass box
        width: parent.width; height: 348
        Rectangle { anchors.fill: parent; color: p.frame }
        Rectangle { x: 4; y: 4; width: parent.width - 8; height: parent.height - 8; color: Cute.accent }
        Rectangle { x: 4; y: 4; width: parent.width - 8; height: 4; color: Cute.pink }
        Rectangle { x: 12; y: 12; width: parent.width - 24; height: parent.height - 24; color: p.frame }
        Item {
            id: glass
            x: 16; y: 16; width: parent.width - 32; height: parent.height - 32; clip: true
            Canvas {                        // back wall: checks that get darker towards the bottom
            readonly property bool lit: Cute.isLight; onLitChanged: requestPaint(); readonly property color tinted: Cute.base; onTintedChanged: requestPaint()      // repaint on light/dark switch
                anchors.fill: parent; renderStrategy: Canvas.Immediate
                onPaint: { let g = getContext("2d"); for (let y = 0; y < height; y += 32) for (let x = 0; x < width; x += 32) { g.fillStyle = String((Cute.isLight ? Qt.tint((x + y) / 32 % 2 ? Cute.k("#fff0f7") : Cute.k("#ffe1ef"), Qt.alpha(Cute.k("#f280bf"), y / height * 0.2)) : Qt.tint((x + y) / 32 % 2 ? Cute.k("#4a3a66") : Cute.k("#54426f"), Qt.alpha(Cute.k("#1a0a1f"), y / height * 0.55)))); g.fillRect(x, y, 32, 32); } }
            }
            GridView {
                id: grid
                readonly property int cols: Math.floor(width / cellWidth)
                readonly property int shift: p.round ? 28 : p.tab === 3 ? 0 : 20      // every other row sits in the gaps of the one above
                x: p.tab === 3 ? 14 : 20; y: 40; width: 544; height: parent.height - 40
                cellWidth: p.round ? 56 : p.tab === 3 ? 136 : 172; cellHeight: p.round ? 50 : p.tab === 3 ? 116 : 52
                model: p.shown_
                boundsBehavior: Flickable.StopAtBounds
                highlightMoveDuration: 120
                bottomMargin: 10
                delegate: Item {
                    id: cell
                    required property var modelData
                    required property int index
                    readonly property bool on: GridView.isCurrentItem
                    readonly property int line: Math.floor(index / grid.cols)
                    width: grid.cellWidth; height: grid.cellHeight
                    z: on ? 2 : 0
                    Rectangle {             // my shelf: a plank under the ones I love
                        visible: cell.index < p.shelf; x: prize.x + 1; y: parent.height - (p.tab === 3 ? 10 : 6); width: parent.width; height: 6; color: p.oak
                        Rectangle { width: parent.width; height: 2; color: Qt.lighter(p.oak, 1.2) }
                    }
                    Item {
                        id: prize
                        property real drop: 0
                        visible: !(cell.on && p.haul && p.busy)          // it hangs on the claw now
                        x: cell.line % 2 * grid.shift; y: -drop + (cell.on ? -4 : 0); width: parent.width; height: parent.height
                        SequentialAnimation { running: p.fresh; onStopped: prize.drop = 0; PropertyAction { target: prize; property: "drop"; value: 340 } PauseAnimation { duration: Math.max(0, 5 - cell.line) * 35 + cell.index * 37 % 90 } NumberAnimation { target: prize; property: "drop"; to: 0; duration: 300; easing.type: Easing.OutBounce } }
                        Prize { hit: cell.modelData; n: cell.index; on: cell.on || cm.containsMouse; gold: p.isGold(cell.modelData); anchors.fill: parent }
                        PixSprite { visible: cell.index < p.shelf; art: "heart"; c: 2; body: Cute.accent; accent: Cute.accent; x: parent.width - (p.round ? 18 : 22); y: 2 }
                    }
                    MouseArea {
                        id: cm
                        property point was: Qt.point(-1, -1)
                        x: prize.x; width: parent.width; height: parent.height; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; enabled: !p.busy && p.toneAt < 0
                        acceptedButtons: Qt.LeftButton | Qt.RightButton; pressAndHoldInterval: 380
                        onPositionChanged: e => { let q = mapToItem(null, e.x, e.y); if (was.x >= 0 && Math.abs(q.x - was.x) + Math.abs(q.y - was.y) > 1) grid.currentIndex = cell.index; was = q; }
                        onPressAndHold: e => { grid.currentIndex = cell.index; if (e.button === Qt.LeftButton && p.toned) p.openTones(); }
                        onClicked: e => { grid.currentIndex = cell.index; if (e.button === Qt.RightButton) p.star(); else if (e.modifiers & Qt.ControlModifier) p.collect(cell.index); else p.grab(true); }
                    }
                }
            }
            Rectangle { y: 0; width: parent.width; height: 34; color: Qt.alpha(Cute.k("#240f29"), Cute.isLight ? 0.12 : 0.5) }
            Rectangle { y: 6; width: parent.width; height: 6; color: Cute.mauve }
            Rectangle { y: 10; width: parent.width; height: 2; color: Qt.darker(Cute.mauve, 1.4) }
            Item {                          // the claw
                id: claw
                readonly property int i: Math.max(0, grid.currentIndex)
                readonly property int line: Math.floor(i / grid.cols)
                readonly property real down: grid.y + line * grid.cellHeight - grid.contentY - 18
                property real hx: 0
                property real hy: 8
                property bool shut: false
                x: p.haul ? Math.round(hx) : Math.round(grid.x + (i % grid.cols) * grid.cellWidth + line % 2 * grid.shift + grid.cellWidth / 2)
                y: p.haul ? Math.round(hy) : grid.count ? Math.max(8, Math.min(glass.height - 50, down)) : 8
                Behavior on x { enabled: p.open && !p.haul; NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                Behavior on y { enabled: p.open && !p.haul; NumberAnimation { duration: 170; easing.type: Easing.OutCubic } }
                SequentialAnimation {
                    id: trip
                    property real fromX: 0
                    property real fromY: 0
                    ScriptAction { script: { claw.hx = trip.fromX; claw.hy = trip.fromY; claw.shut = false; loot.fall = 0; } }
                    NumberAnimation { target: claw; property: "hy"; from: trip.fromY; to: trip.fromY + 8; duration: 50 }
                    ScriptAction { script: claw.shut = true }
                    NumberAnimation { target: claw; property: "hy"; from: trip.fromY + 8; to: 8; duration: 110; easing.type: Easing.OutQuad }
                    NumberAnimation { target: claw; property: "hx"; from: trip.fromX; to: glass.width - 40; duration: 130; easing.type: Easing.InOutQuad }
                    ScriptAction { script: claw.shut = false }
                    NumberAnimation { target: loot; property: "fall"; from: 0; to: 320; duration: 110; easing.type: Easing.InQuad }
                    ScriptAction { script: { p.haul = p.busy; p.door = [p.load].concat(p.door).slice(0, 3); plopper.restart(); if (!p.loadGold) Cute.sfx("plop"); } }
                }
                Rectangle { x: -12; y: 2 - claw.y; width: 24; height: 14; color: Qt.darker(Cute.mauve, 1.4) }
                Rectangle { x: -12; y: 2 - claw.y; width: 24; height: 4; color: Cute.mauve }
                Rectangle { x: -2; y: 14 - claw.y; width: 4; height: Math.max(0, claw.y - 10); color: Cute.mauve }
                Prize { id: loot; property real fall: 0; visible: trip.running; hit: p.load; n: p.loadN; on: true; gold: p.loadGold; width: grid.cellWidth; height: grid.cellHeight; x: -width / 2; y: 14 + Math.round(fall) }
                PixSprite { art: claw.shut ? "claw1" : "claw0"; c: 3; body: Cute.mauve; accent: Cute.accent; x: -width / 2 + 0.5; y: 0 }
            }
            Repeater {                      // light on the glass
                model: [[40, 26], [84, 10], [430, 18]]
                Item { required property var modelData; x: modelData[0]; Repeater { model: 20; Rectangle { required property int index; x: 140 - index * 8; y: index * 16; width: parent.modelData[0] > 60 && parent.modelData[0] < 90 ? 10 : 22; height: 16; color: "#ffffff"; opacity: 0.045 } } }
            }
            Text { anchors.centerIn: parent; visible: grid.count === 0 && !p.sheet; text: input.text ? "nothing like that" : p.tab === 3 ? "no stickers yet" : ""; color: p.theme.cText; font { family: p.theme.font; pixelSize: 17 } }
            Item {                          // skin colours, over the hand you hold
                visible: p.toneAt >= 0; z: 5; width: 6 * 44 + 16; height: 56
                x: Math.max(4, Math.min(glass.width - width - 4, claw.x - width / 2)); y: Math.max(38, Math.min(glass.height - height - 6, claw.down + 72))
                Rectangle { x: 4; y: 4; width: parent.width; height: parent.height; color: Qt.alpha(Cute.crust, 0.4) }
                Rectangle { anchors.fill: parent; color: p.frame }
                Rectangle { anchors { fill: parent; margins: 4 } color: Cute.isLight ? "#fff6fa" : Cute.crust }
                Row { x: 8; y: 8
                    Repeater { model: 6
                        Item { required property int index; width: 44; height: 40
                            Rectangle { anchors { fill: parent; margins: 2 } color: p.toneAt === parent.index ? Cute.accent : "transparent" }
                            Text { anchors.centerIn: parent; text: p.dress(p.cur, parent.index); font.pixelSize: 25 }
                            MouseArea { anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onEntered: if (p.toneAt >= 0) p.toneAt = parent.index; onClicked: p.tone(parent.index) } }
                    }
                }
            }
            MouseArea { anchors.fill: parent; z: 4; enabled: p.toneAt >= 0; visible: enabled; onClicked: p.toneAt = -1 }
            Rectangle {                     // a ticket to write on
                visible: p.sheet !== ""; z: 6; anchors.fill: parent; color: Qt.alpha(Cute.crust, 0.6)
                MouseArea { anchors.fill: parent; hoverEnabled: true; onClicked: p.putAway() }
                Item {                      // how to play
                    visible: p.sheet === "guide"; anchors.centerIn: parent; width: 540; height: 286
                    Rectangle { x: 6; y: 6; width: parent.width; height: parent.height; color: Qt.alpha(Cute.k("#240f29"), 0.5) }
                    Rectangle { anchors.fill: parent; color: Cute.mint }
                    Rectangle { anchors { fill: parent; margins: 6 } color: "#fff6fa" }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; y: 18; text: "how to play"; color: "#6b2a4a"; font { family: p.theme.font; pixelSize: 21 } }
                    Grid {
                        anchors.horizontalCenter: parent.horizontalCenter; y: 56; columns: 2; flow: Grid.TopToBottom; rows: 6; columnSpacing: 12; rowSpacing: 6
                        Repeater { model: p.guide
                            Item { required property var modelData; required property int index; width: 248; height: 30
                                Rectangle { width: 92; height: 28; color: Qt.darker(p.inks[parent.index % 5], 1.25) }
                                Rectangle { width: 92; height: 24; color: Qt.tint("#fff6fa", Qt.alpha(p.inks[parent.index % 5], 0.6)); Text { anchors.centerIn: parent; text: parent.parent.modelData[0]; color: "#4a1c33"; font { family: p.theme.font; pixelSize: 15 } } }
                                Text { x: 102; y: 3; text: parent.modelData[1]; color: "#6b2a4a"; font { family: p.theme.font; pixelSize: 15 } } }
                        }
                    }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: p.help() }
                }
                Item {
                    visible: p.sheet !== "guide"; anchors.centerIn: parent; width: 400; height: 206
                    MouseArea { anchors.fill: parent }
                    Rectangle { x: 6; y: 6; width: parent.width; height: parent.height; color: Qt.alpha(Cute.k("#240f29"), 0.5) }
                    Rectangle { anchors.fill: parent; color: Cute.butter }
                    Rectangle { anchors { fill: parent; margins: 6 } color: "#fff6fa" }
                    Repeater { model: 10; Rectangle { required property int index; x: index % 2 ? 396 : -4; y: 14 + Math.floor(index / 2) * 40; width: 8; height: 14; color: p.frame } }      // ticket holes
                    Text { anchors.horizontalCenter: parent.horizontalCenter; y: 18; text: p.sheet === "face" ? "a face of my own" : p.sheet === "set" ? "keep this set" : "a new name"; color: "#6b2a4a"; font { family: p.theme.font; pixelSize: 19 } }
                    Field { id: what; y: p.sheet === "name" ? -999 : 50; hint: "the face"; next: label; onDone: label.forceActiveFocus() }
                    Field { id: label; y: p.sheet === "name" ? 72 : 98; hint: "its name"; next: p.sheet === "name" ? label : what; onDone: p.save() }
                    Row { anchors.horizontalCenter: parent.horizontalCenter; y: 156; spacing: 10
                        CuteChip { text: "save it"; on: true; tint: Cute.mint; onTapped: p.save() }
                        CuteChip { text: "never mind"; on: true; tint: Cute.pink; onTapped: p.putAway() } }
                }
            }
            Text {                          // draws each symbol and the first faces once, next to unseen: all new at once they'd freeze the page the first time
                id: warm
                property int n: 0
                readonly property var them: Faces.symbols.map(e => e[0]).concat(Faces.faces.slice(0, 24).map(e => e[0]))
                opacity: 0.02; text: them[n] || ""; textFormat: Text.PlainText; font.pixelSize: n >= Faces.symbols.length ? 16 : text.length > 3 ? 12 : text.length > 2 ? 15 : 22
                Timer { interval: 12; repeat: true; running: p.open && !p.fresh && warm.n < warm.them.length; onTriggered: warm.n++ }
            }
            Burst { id: party; z: 7; tint: Cute.butter; size: 2 }
        }
    }
    component Field: Rectangle {
        id: fi
        property alias text: ti.text
        property string hint
        property Item next
        signal done()
        x: 40; width: 320; height: 36; color: "#ffe3ee"
        Rectangle { y: 32; width: parent.width; height: 4; color: ti.activeFocus ? Cute.accent : "#e8a9c2" }
        function forceActiveFocus() { ti.forceActiveFocus(); ti.cursorPosition = ti.text.length; }
        TextInput {
            id: ti
            x: 12; width: parent.width - 24; anchors.verticalCenter: parent.verticalCenter; clip: true; maximumLength: 200; color: "#4a1c33"; font { family: p.theme.font; pixelSize: 16 }
            Keys.onPressed: e => { e.accepted = true; if (e.key === Qt.Key_Escape) p.putAway(); else if (e.key === Qt.Key_Tab || e.key === Qt.Key_Backtab) fi.next.forceActiveFocus(); else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) fi.done(); else e.accepted = false; }
            Text { visible: !parent.text; text: fi.hint; color: "#c98aa5"; font: parent.font }
        }
    }

    component Prize: Item {                 // an emoji in its capsule, a face on a ticket, or a sticker
        id: pz
        property var hit
        property int n: 0
        property bool on: false
        property bool gold: false
        Image { visible: p.round; anchors.centerIn: parent; width: 52; height: 52; source: !p.round ? "" : pz.gold ? p.goldBall : (pz.on ? p.lits : p.balls)[pz.n * 7 % 5]; sourceSize: Qt.size(104, 104); smooth: false }
        Rectangle {
            visible: p.tab === 1; anchors { fill: parent; margins: 4 } color: pz.on ? "#fff6fa" : p.inks[pz.n * 7 % 5]
            Rectangle { anchors { fill: parent; margins: 3 } color: Qt.tint("#fff6fa", Qt.alpha(p.inks[pz.n * 7 % 5], 0.3)) }
            Repeater { model: 2; Rectangle { required property int index; x: index ? parent.width - 4 : -4; anchors.verticalCenter: parent.verticalCenter; width: 8; height: 8; color: Cute.k("#3d2c50") } }        // ticket notches
        }
        Loader {
            active: p.tab === 3 && !!pz.hit; anchors { fill: parent; margins: 6; bottomMargin: 10 }
            sourceComponent: Rectangle {
                color: pz.on ? "#fff6fa" : p.inks[pz.n * 7 % 5]
                Rectangle { anchors { fill: parent; margins: 4 } color: Qt.tint("#fff6fa", Qt.alpha(p.inks[pz.n * 7 % 5], 0.25)) }
                Image { id: still; anchors { fill: parent; margins: 8 } source: p.file(pz.hit); asynchronous: true; fillMode: Image.PreserveAspectFit; sourceSize.height: 176; visible: !moving.active }
                Loader { id: moving; active: pz.on && !!pz.hit[4]; anchors.fill: still; sourceComponent: AnimatedImage { source: still.source; fillMode: Image.PreserveAspectFit; playing: p.open } }      // gifs move when you look at them
            }
        }
        Text {
            visible: p.tab !== 3; anchors.centerIn: parent; anchors.verticalCenterOffset: p.round ? -2 : 0
            width: p.round ? Math.min(implicitWidth, 44) : Math.min(implicitWidth, parent.width - 32)
            text: p.dress(pz.hit); color: p.round ? pz.gold ? "#5a2f00" : p.theme.cText : Cute.crust
            textFormat: Text.PlainText; maximumLineCount: 1
            fontSizeMode: p.round ? Text.FixedSize : Text.HorizontalFit; minimumPixelSize: 8        // trying sizes on 60 odd symbols froze the page for half a second
            font.pixelSize: p.tab === 0 ? 26 : p.tab === 2 ? text.length > 3 ? 12 : text.length > 2 ? 15 : 22 : 16
        }
        Repeater { model: pz.gold ? 3 : 0; PixSprite { required property int index; visible: (p.beat + index) % 3 > 0; art: "sparkle"; c: 1 + (p.beat + index) % 2; body: "#fff6d8"; accent: "#fff6d8"; x: [0, 40, 36][index]; y: [4, 0, 36][index] } }
    }
    component Knob: Item {                  // a small arcade button with a drawing on it
        property alias tint: face_.color
        property bool on: false
        signal tapped()
        default property alias inside: spot.data
        width: 34; height: 34
        transform: Hop { press: km_.pressed; high: 4 }
        PixBox { width: 34; height: 32; y: 2; radius: 8; u: 4; color: Qt.darker(face_.color, Cute.isLight ? 1.3 : 1.8) }
        PixBox { id: face_; width: 34; height: 30; radius: 8; u: 4 }
        PixBox { visible: km_.containsMouse || parent.on; width: 34; height: 30; radius: 8; u: 4; color: "#fff6fa" }
        Item { id: spot; width: 34; height: 30 }
        MouseArea { id: km_; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { parent.tapped(); if (!p.sheet) input.forceActiveFocus(); } }
    }

    Item {                                  // the controls
        width: parent.width; height: 84
        Item {                              // joystick
            width: 64; height: 84
            PixBox { x: 6; y: 52; width: 52; height: 26; radius: 10; u: 4; color: Cute.crust }
            Rectangle { x: 28; y: 44; width: 8; height: 22; color: Cute.mauve }
            Rectangle { x: 28 + p.lean * 4; y: 24; width: 8; height: 20; color: Cute.mauve }
            PixBox { x: 18 + p.lean * 12; y: Math.abs(p.lean) * 4; width: 28; height: 28; radius: 14; u: 4; color: Cute.accent }
            Rectangle { x: 26 + p.lean * 12; y: 8 + Math.abs(p.lean) * 4; width: 4; height: 4; color: "#fff6fa" }
        }
        Rectangle {                         // the little screen says what it is
            x: 78; y: 4; width: 352 - knobs.width - 6; height: 34; color: Cute.crust
            Rectangle { anchors { fill: parent; margins: 3 } color: "#1d2a2c" }
            Text { x: 14; width: parent.width - 28; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideRight; textFormat: Text.PlainText; text: p.word || (p.cur ? p.cur[1] : "..."); color: p.word ? Cute.butter : p.isGold(p.cur) ? "#ffc93c" : Cute.mint; font { family: p.theme.font; pixelSize: 15 } }
        }
        Row {
            id: knobs
            x: 430 - width; y: 4; spacing: 5
            Knob { visible: p.toned; tint: Cute.peach; on: p.toneAt >= 0; onTapped: if (p.toneAt >= 0) p.toneAt = -1; else p.openTones()
                Text { anchors.centerIn: parent; text: "✋" + p.tones[p.mem.tone]; font.pixelSize: 17 } }
            Knob { visible: !!p.cur; tint: Cute.pink; on: p.cur && p.list("fav").includes(p.cur[0]); onTapped: p.star()
                PixSprite { anchors.centerIn: parent; art: "heart"; c: 2; body: Cute.accent; accent: parent.parent.on ? Cute.accent : Qt.darker(Cute.accent, 1.15) } }
            Knob { visible: !!p.cur && p.tab !== 3; tint: Cute.mint; onTapped: p.collect()
                Rectangle { anchors.centerIn: parent; width: 14; height: 4; color: "#2c5a4a" } Rectangle { anchors.centerIn: parent; width: 4; height: 14; color: "#2c5a4a" } }
        }
        Row {                               // one button for every kind
            x: 78 + (352 - width) / 2; y: 48; spacing: 5; visible: p.kinds.length > 0 && !p.tray.length
            Repeater {
                model: p.kinds
                Knob { required property var modelData; required property int index; tint: p.inks[index % 5]; onTapped: { Cute.click(); p.jump(modelData[0]); }
                    Text { anchors.centerIn: parent; text: parent.parent.modelData[1]; color: Cute.crust; font.pixelSize: 16 } }
            }
        }
        Row {                               // what I collected
            x: 78 + (352 - width) / 2; y: 50; spacing: 8; visible: p.tray.length > 0
            Text { anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, 130); elide: Text.ElideLeft; textFormat: Text.PlainText; maximumLineCount: 1; text: p.tray.join("").replace(/\n/g, " "); color: p.theme.cText; font.pixelSize: 18 }
            CuteChip { text: "keep this set"; on: true; tint: Cute.mint; onTapped: p.write("set") }
            CuteChip { text: "put back"; onTapped: { p.untray(true); input.forceActiveFocus(); } }
        }
        Row {
            x: 78 + (352 - width) / 2; y: 50; spacing: 6; visible: !p.kinds.length && !p.tray.length
            Repeater { model: p.tab === 1 && !p.own ? ["happy", "love", "sad", "cat"] : []; CuteChip { required property string modelData; text: modelData; on: input.text === modelData; onTapped: { input.text = on ? "" : modelData; input.forceActiveFocus(); } } }
            CuteChip { visible: p.tab === 1; text: "add my own"; on: true; tint: Cute.mint; onTapped: p.write("face") }
            CuteChip { visible: p.tab === 3; text: "add pictures"; on: true; tint: Cute.mint; onTapped: p.browse() }
            CuteChip { visible: p.tab === 3 && p.own; text: "name it"; onTapped: p.write("name") }
            CuteChip { visible: p.own; text: p.sure ? "sure?" : "throw away"; on: p.sure; onTapped: { p.toss(); input.forceActiveFocus(); } }
        }
        Item {                              // the big button
            x: 444; y: 6; width: 64; height: 68
            transform: Hop { press: gm.pressed; high: 4 }
            PixBox { y: 6; width: 64; height: 64; radius: 32; u: 4; color: Qt.darker(Cute.peach, Cute.isLight ? 1.3 : 1.9) }
            PixBox { y: p.busy ? 4 : 0; width: 64; height: 64; radius: 32; u: 4; color: gm.containsMouse ? "#fff6fa" : Cute.peach
                Text { anchors.centerIn: parent; text: p.tray.length ? "drop" : "grab"; color: Cute.crust; font { family: p.theme.font; pixelSize: 16 } } }
            MouseArea { id: gm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: p.grab(true) }
        }
        Item {                              // prize door, with the last ones you took
            x: 522; width: 82; height: 80
            Rectangle { anchors.fill: parent; color: p.frame }
            Rectangle { anchors { fill: parent; margins: 4 } color: Cute.accent }
            Item {
                id: hatch
                property real bump: 0
                SequentialAnimation { id: plopper; NumberAnimation { target: hatch; property: "bump"; from: -40; to: 0; duration: 200; easing.type: Easing.OutBounce } }
                readonly property var in_: p.door.length ? p.door : (p.list("recent")[0] || (p.mem.recent.emoji || [])[0]) ? [[p.list("recent")[0] || p.mem.recent.emoji[0], "", "", ""]] : []
                x: 10; y: 10; width: 62; height: 60; clip: true
                Rectangle { anchors.fill: parent; color: Cute.isLight ? Cute.candy(Cute.mauve, 0.3) : Cute.crust }
                Repeater {
                    model: hatch.in_.length
                    Item { required property int index; readonly property var it: hatch.in_[index] ?? null; z: 3 - index; visible: !!it
                        x: hatch.in_.length > 1 ? [14, 0, 24][index] : 5; y: (hatch.in_.length > 1 ? [18, 4, 6][index] : 8) + (index ? 0 : Math.round(hatch.bump)); width: hatch.in_.length > 1 ? 38 : 52; height: width
                        Image { anchors.fill: parent; source: p.balls[(parent.index + 2) % 5]; sourceSize: Qt.size(104, 104); smooth: false }
                        Image { visible: p.file(parent.it) !== ""; anchors { fill: parent; margins: 8 } source: p.file(parent.it); asynchronous: true; sourceSize.height: 72; fillMode: Image.PreserveAspectFit }
                        Text { visible: p.file(parent.it) === ""; anchors.centerIn: parent; anchors.verticalCenterOffset: -1; width: Math.min(implicitWidth, parent.width - 6); fontSizeMode: Text.HorizontalFit; minimumPixelSize: 5; maximumLineCount: 1; textFormat: Text.PlainText; text: p.dress(parent.it); color: p.theme.cText; font.pixelSize: parent.width / 2 } }
                }
                Rectangle { z: 4; width: 62; height: 14; color: Qt.alpha(Cute.pink, 0.35) }
            }
            Rectangle { visible: p.tray.length > 1; x: 58; y: -6; width: 28; height: 24; color: Cute.butter; border { width: 3; color: p.frame }
                Text { anchors.centerIn: parent; text: p.tray.length; color: Cute.crust; font { family: p.theme.font; pixelSize: 15 } } }
        }
    }

    back: [
        Canvas {                            // the cabinet
            readonly property bool lit: Cute.isLight; onLitChanged: requestPaint(); readonly property color tinted: Cute.base; onTintedChanged: requestPaint()      // repaint on light/dark switch
            anchors.fill: parent; renderStrategy: Canvas.Immediate
            onPaint: {
                let g = getContext("2d"), W = width, H = height; g.clearRect(0, 0, W, H);
                g.fillStyle = String(p.cab); g.fillRect(0, 0, W, H);
                g.fillStyle = String(Cute.isLight ? Cute.milkLit : Qt.lighter(p.cab, 1.14)); for (let x = 0; x < W; x += 48) g.fillRect(x, 0, 24, 100);
                g.fillStyle = String(Cute.isLight ? Cute.milkDeep : Qt.darker(p.cab, 1.2)); g.fillRect(0, H - 14, W, 14); g.fillRect(0, 0, 4, H); g.fillRect(W - 4, 0, 4, H);
                for (let j = 0; j < 6; j++) { let k = Math.round(6 - Math.sqrt(36 - (5.5 - j) * (5.5 - j))) * 4; for (let y of [j * 4, H - 4 - j * 4]) { g.clearRect(0, y, k, 4); g.clearRect(W - k, y, k, 4); } }
            }
        },
        Item {                              // the sign, with running lights
            x: p.cardWidth / 2 - 130; y: -18; width: 260; height: 60
            PixBox { anchors.fill: parent; radius: 16; u: 4; color: Cute.accent; line: p.frame }
            PixBox { x: 18; y: 16; width: parent.width - 36; height: 28; radius: 8; u: 4; color: Cute.isLight ? Qt.darker(Cute.mauve, 1.2) : Cute.crust }
            Text { anchors.centerIn: parent; text: p.pages[p.tab]; color: p.beat % 4 ? Cute.butter : "#fff6fa"; font { family: p.theme.font; pixelSize: 19 } }
            Repeater {
                model: 26
                Rectangle { required property int index; readonly property bool high: index < 13; x: 20 + (high ? index : 25 - index) * 18; y: high ? 7 : 49; width: 5; height: 5; color: (index + p.beat) % 3 ? Qt.darker(Cute.accent, 1.35) : "#fff6fa" }
            }
        },
        Item {                              // how to play: a paper ticket stuck on the machine, so it doesn't look like one more page
            id: tick
            readonly property bool on: tm.containsMouse || p.sheet === "guide"
            x: p.cardWidth - 34 - width; y: 10; width: how.implicitWidth + 58; height: 34
            transform: Hop { press: tm.pressed; high: 4 }
            Rectangle { x: 3; y: 4; width: parent.width; height: parent.height; color: Qt.alpha(Cute.k("#240f29"), Cute.isLight ? 0.2 : 0.45) }
            Rectangle { anchors.fill: parent; color: Cute.isLight ? "#d99a1c" : "#e0a94a" }
            Rectangle { anchors { fill: parent; margins: 3 } color: tick.on ? "#fffbe8" : "#ffe08a" }
            Repeater { model: 6; Rectangle { required property int index; x: index % 2 ? tick.width - 3 : -3; y: 4 + Math.floor(index / 2) * 10; width: 6; height: 5; color: p.cab } }      // torn edges
            Repeater { model: 4; Rectangle { required property int index; x: 36; y: 6 + index * 6; width: 2; height: 3; color: "#c98a2b" } }
            PixSprite { art: "coin"; c: 2; body: "#ffc93c"; accent: "#b8701a"; x: 9 + (22 - width) / 2; y: Math.round((34 - height) / 2) - (tick.on && p.beat % 2 ? 2 : 0) }
            Text { id: how; x: 46; anchors.verticalCenter: parent.verticalCenter; text: "how to play"; color: "#6b3a12"; font { family: p.theme.font; pixelSize: 15 } }
            MouseArea { id: tm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { p.help(); if (!p.sheet) input.forceActiveFocus(); } }
        },
        PixSprite {
            art: "octo"; c: 3; body: om.containsMouse ? Cute.pink : Cute.mauve; accent: Cute.accent; alive: p.open; x: 34; y: 18 + (p.busy || luck.running ? p.beat % 2 * -5 : p.beat % 4 === 0 ? -2 : 0); look: grid.currentIndex % Math.max(1, grid.cols) < 3 ? -1 : grid.currentIndex % Math.max(1, grid.cols) > 5 ? 1 : 0; mood: p.busy || p.word || om.containsMouse ? "happy" : "awake"
            transform: Hop { press: om.pressed; high: 5 }
            MouseArea { id: om; anchors { fill: parent; margins: -4 } hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { p.surprise(); input.forceActiveFocus(); } }
        }
    ]
}
