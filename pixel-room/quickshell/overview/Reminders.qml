// Notes that ring (set in Fridge.qml): when it's time, a penguin walks in at the bottom right with the note.
// Sleeps completely while no note has an alarm. It stays until you say done, so nothing gets lost while you're away.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "NoteChecks.js" as Chk

Scope {
    id: r
    required property var theme
    required property var box
    property var notes: []
    property bool ok: false
    property real now: Date.now()
    readonly property string file: Quickshell.env("QUICK_NOTE_FILE") || (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/cute/quickactions/notes.json"
    readonly property var set: notes.filter(x => x && x.remind > 0).sort((a, b) => a.remind - b.remind)
    readonly property var due: Showcase.on ? [] : set.filter(x => x.remind <= now)
    readonly property var next: set.find(x => x.remind > now) ?? null
    property var shown: null            // what the penguin carries (kept while it walks away)
    // "bin when done" (the switch on the fridge): done throws the note away too, with a moment for undo. Pinned notes and unfinished checklists stay.
    property var gone: null
    function done(x) {
        let i = notes.findIndex(y => y.id === x.id), y = notes[i], c = y ? Chk.count(y.content) : [0, 0];
        if (!ok || !y || !Cute.pref("notesTidy") || y.pinned || c[0] < c[1]) { put(x.id, 0); return; }
        let z = Object.assign({}, y); delete z.remind; gone = { note: z, at: i }; forget.restart();
        notes = notes.filter(q => q.id !== x.id); store.setText(JSON.stringify(notes));
    }
    function undo() { if (!gone || !ok) return; let g = gone, l = notes.slice(); l.splice(Math.min(g.at, l.length), 0, g.note); forget.stop(); gone = null; notes = l; store.setText(JSON.stringify(l)); }
    function sweep() { forget.stop(); let f = gone ? Chk.files(file.replace(/[^\/]*$/, "") + "drawings/", gone.note) : []; gone = null; if (f.length) Quickshell.execDetached(["rm", "-f", "--"].concat(f)); }
    Timer { id: forget; interval: 6000; onTriggered: r.sweep() }
    onDueChanged: { if (gone || !due.length) return; if (!shown || !due.some(x => x.id === shown.id)) { shown = due[0]; if (!Cute.dnd) Cute.sfx("ok", 2); } }
    onSetChanged: now = Date.now()
    Timer { running: !!r.next; repeat: true; interval: r.next ? Math.max(300, Math.min(20000, r.next.remind - r.now + 50)) : 20000; onTriggered: r.now = Date.now() }      // never longer than 20 s, so it's right after a nap of the laptop
    FileView { id: store; path: r.file; watchChanges: true; printErrors: false; onFileChanged: reload(); onLoaded: { try { let l = JSON.parse(text() || "[]"); r.ok = Array.isArray(l); if (r.ok) { r.now = Date.now(); r.notes = l; } } catch (e) { r.ok = false; } } }
    function put(id, ms) {              // ms = 0: done
        if (!ok) return;
        let l = notes.map(x => { if (x.id !== id) return x; let y = Object.assign({}, x); if (ms) y.remind = ms; else delete y.remind; return y; });
        notes = l; store.setText(JSON.stringify(l));
    }
    LazyLoader {
        active: r.due.length > 0 || !!r.shown
        PanelWindow {
            id: w
            readonly property var x_: r.shown || ({ id: "", title: "", content: "" })
            readonly property bool binned: !!r.gone && r.gone.note.id === x_.id
            readonly property bool here: binned || r.due.some(x => x.id === w.x_.id)
            readonly property color ink: Cute.k("#3a1f2b")
            readonly property color paper: { let h = 0; for (let c of String(x_.id)) h = (h * 31 + c.charCodeAt(0)) % 9973; return ["#fbe3a6", "#ffc8e6", "#b8efdf", "#dcc8ff", "#ffcfae"][h % 5]; }
            readonly property string art: (x_.drawing || x_.picture) && /^note_\d+$/.test(x_.id) ? "file://" + r.file.replace(/[^\/]*$/, "") + "drawings/" + x_.id + ".png" : ""
            property int walk: 440              // how far it still has to waddle
            property int beat: 0
            Timer { running: w.here ? w.walk > 0 : w.walk < 440; repeat: true; interval: 40; onTriggered: w.walk = Math.max(0, Math.min(440, w.walk + (w.here ? -12 : 20))) }
            onWalkChanged: if (!here && walk >= 440) Qt.callLater(() => r.shown = r.due[0] ?? null)
            Timer { running: true; repeat: true; interval: 220; onTriggered: w.beat++ }
            visible: true; color: "transparent"
            anchors { right: true; bottom: true } margins { right: 16; bottom: 16 }
            implicitWidth: 432; implicitHeight: 236
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay; WlrLayershell.namespace: "cute-reminder"; WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            mask: Region { item: card }
            Item {
                id: card
                x: w.walk; width: 432; height: 236; opacity: 1 - w.walk / 440
                PixBox { x: 4; y: 34; width: 424; height: 200; radius: 20; u: 4; color: Cute.isLight ? "#bfe3fb" : "#2b3a6b"; line: Cute.isLight ? Cute.rim : "#fff6fa" }        // a snowy evening
                Repeater { model: 12; Rectangle { required property int index; readonly property int t: (w.beat * 2 + index * 23) % 150; x: 24 + index * 34 + (w.beat + index) % 4 * 2; y: 46 + t; width: 4; height: 4; color: "#ffffff"; opacity: Cute.isLight ? 0.9 : 0.55 } }
                PixSprite { art: "moon"; c: 3; body: "#fbe5b8"; accent: "#fbe5b8"; x: 266; y: 48; visible: !Cute.isLight }
                Rectangle { x: 8; y: 198; width: 416; height: 28; color: "#f4faff" } Rectangle { x: 8; y: 198; width: 416; height: 4; color: "#ffffff" } Repeater { model: 5; Rectangle { required property int index; x: 20 + index * 86; y: 192; width: 44; height: 8; color: "#ffffff" } }
                Item {                  // the note, on a little sled
                    x: 20; y: 44; width: 236; height: 118
                    Rectangle { x: 4; y: 5; width: parent.width; height: parent.height; color: Qt.rgba(0.1, 0, 0.05, 0.3) } Rectangle { anchors.fill: parent; color: w.paper }
                    PixBox { x: 92; y: -8; width: 52; height: 16; radius: 6; u: 4; color: Cute.mauve }
                    Image { id: im; visible: !!w.art; x: 10; y: 14; width: 92; height: 64; source: w.art; mipmap: true; asynchronous: true; fillMode: Image.PreserveAspectCrop }
                    Text { x: w.art ? 112 : 12; y: 14; width: parent.width - x - 10; elide: Text.ElideRight; textFormat: Text.PlainText; text: w.x_.title || "a note"; color: w.ink; font { family: r.theme.font; pixelSize: 19 } }
                    Text { x: w.art ? 112 : 12; y: 40; width: parent.width - x - 10; height: 40; clip: true; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight; textFormat: Text.PlainText; text: w.x_.content === w.x_.title ? "" : String(w.x_.content || "").slice(0, 160); color: Qt.alpha(w.ink, 0.75); font { family: r.theme.font; pixelSize: 15 } }
                    Row { x: 10; y: 86; spacing: 6
                        Repeater { model: w.binned ? [["undo", Cute.mint]] : [["done", Cute.mint], ["in 10 min", "#fff6fa"], ["open", Cute.butter]]
                            Item { id: bt; required property var modelData; width: bl.implicitWidth + 20; height: 26
                                transform: Hop { press: bm.pressed; high: 4 }
                                PixBox { anchors.fill: parent; radius: 8; u: 4; color: bt.modelData[1]; line: w.ink } Text { id: bl; anchors.centerIn: parent; text: bt.modelData[0]; color: w.ink; font { family: r.theme.font; pixelSize: 12 } }
                                MouseArea { id: bm; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: w.act(bt.modelData[0]) } } } }
                }
                Rectangle { x: 12; y: 168; width: 252; height: 8; color: "#a8703f" } Rectangle { x: 28; y: 176; width: 8; height: 14; color: "#8a5830" } Rectangle { x: 236; y: 176; width: 8; height: 14; color: "#8a5830" } Rectangle { x: 8; y: 190; width: 264; height: 4; color: "#e8476f" } Rectangle { x: 4; y: 182; width: 4; height: 8; color: "#e8476f" }
                Repeater { model: 9; Rectangle { required property int index; x: 264 + index * 6; y: 172 - Math.round(index / 2) * 2; width: 6; height: 2; color: "#fbe3a6" } }          // rope
                PixSprite { id: peng; art: "penguin"; c: 6; body: "#6f7fc4"; accent: "#ffb05f"; alive: w.walk === 0; mood: w.here ? "awake" : "happy"; look: -1; x: 318; y: 206 - height - (w.walk % 440 && w.beat % 2 ? 4 : 0); transform: Hop { press: pm.pressed; high: 10 } MouseArea { id: pm; anchors.fill: parent; onClicked: Cute.click() } }
                PixBox { x: 290; y: 50; width: 124; height: 30; radius: 8; u: 4; color: "#fff6fa"; Text { anchors.centerIn: parent; text: w.binned ? "in the bin!" : w.here ? "psst, it's time!" : "bye bye!"; color: w.ink; font { family: r.theme.font; pixelSize: 12 } } Rectangle { x: 70; y: 30; width: 12; height: 4; color: "#fff6fa" } Rectangle { x: 74; y: 34; width: 4; height: 4; color: "#fff6fa" } }
                PixSprite { art: "alarm"; c: 3; body: "#ff8f7a"; accent: Cute.butter; x: 268 + (w.beat % 2 ? 2 : 0); y: 158 - 26; visible: w.walk === 0 }
            }
            function act(a) { Cute.sfx(a === "done" ? "ok" : "tick"); let id = x_.id; if (a === "undo") { r.undo(); return; } if (a === "done") { r.done(x_); return; } r.put(id, a === "in 10 min" ? Date.now() + 600e3 : 0); if (a === "open") r.box.open(id); }
        }
    }
    IpcHandler { target: "reminders"; function status(): string { return r.set.length + " set, " + r.due.length + " ringing, " + (r.next ? Math.round((r.next.remind - Date.now()) / 1000) + " s to the next" : "asleep"); } }
}
