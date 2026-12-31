import QtQuick
import "Sniff.js" as Sniff

// The jump box (Ctrl+J): a few letters and you're in that folder. The ones you visit most come first.
Dialog {
    id: j
    property var bw
    property int cur: 0
    property var alive: []                         // known folders that are still there
    property var dug: []                           // more, found by looking through home
    property string dugFor: ""
    title: "jump to..."
    art: "bunny"
    cardWidth: 560
    function show() {
        field.text = ""; cur = 0; dug = []; dugFor = ""; open = true;
        let h = Store.home, l = (Store.showcase ? Store.shownPins : Object.keys(Store.visits).sort((a, b) => Store.visitScore(b) - Store.visitScore(a)).concat(Store.lastDirs, Store.pins))
            .concat([h, h + "/Documents", h + "/Downloads", h + "/Pictures", h + "/Music", h + "/Videos", h + "/Desktop"]);
        l = Array.from(new Set(l)).filter(p => p !== Store.trash).slice(0, 300);
        alive = l;
        Store.call(["stat", ...l], r => { if (r.ok) j.alive = r.items.filter(x => x.d).map(x => x.p); });
        Qt.callLater(() => field.input.forceActiveFocus());
    }
    readonly property string q: field.text.trim()
    readonly property var hits: {
        let h = Store.home;
        if (!q) return alive.filter(p => p !== bw.at).slice(0, 7);
        if (/^[~\/]/.test(q)) return [q];
        let l = alive.map(p => ({ p: p, s: Sniff.rank(q, p, h) })).filter(x => x.s > 0).map(x => ({ p: x.p, s: x.s + Math.min(30, 9 * Math.log(1 + Store.visitScore(x.p))) }));
        l.sort((a, b) => b.s - a.s || a.p.length - b.p.length);
        l = l.map(x => x.p);
        if (!Store.showcase) for (let p of dug) if (l.indexOf(p) < 0) l.push(p);
        return l.slice(0, 7);
    }
    onQChanged: { cur = 0; if (q.length > 1 && !/^[~\/]/.test(q) && !Store.showcase) look.restart(); else { look.stop(); dug = []; dugFor = ""; } }
    Timer { id: look; interval: 180; onTriggered: { let q = j.q; Store.call(["jump", ...q.split(/\s+/)], r => { if (r.ok && j.open && j.q === q) { j.dug = r.items; j.dugFor = q; } }); } }
    function pick(p) { if (!p) return; close(); bw.go(p); }

    Item {
        width: parent.width; height: 42
        Keys.onPressed: e => {
            if (e.key === Qt.Key_Down || e.key === Qt.Key_Tab) j.cur = Math.min(j.hits.length - 1, j.cur + 1);
            else if (e.key === Qt.Key_Up || e.key === Qt.Key_Backtab) j.cur = Math.max(0, j.cur - 1);
            else return;
            e.accepted = true;
        }
        Field { id: field; width: parent.width; hint: "a few letters"; onAccepted: j.pick(j.hits[j.cur]); onEscaped: j.close() }
    }
    Item {
        width: parent.width; height: 7 * 46                                     // the card keeps its size while you type
        Column {
            width: parent.width
            Repeater {
                model: j.hits
                Item {
                    id: row
                    required property var modelData
                    required property int index
                    readonly property bool on: j.cur === index
                    readonly property var look: Store.looks[modelData] || null
                    width: parent.width; height: 46
                    PixBox { anchors { fill: parent; margins: 2 } radius: 8; visible: row.on; color: Cute.pink; line: Qt.darker(Cute.crust, 1.2) }
                    Item {
                        x: 14; y: 7; width: 32; height: 32
                        FileIcon { kind: "folder"; c: 2; tint: row.look && row.look.color ? row.look.color : row.on ? Cute.butter : Cute.pink }
                        PixSprite { visible: !!row.look && !!row.look.art; art: row.look && row.look.art ? row.look.art : "mole"; c: 1; body: Qt.lighter(row.look && row.look.color ? row.look.color : Cute.pink, 1.1); accent: Cute.accent; x: 34 - width * 0.62; y: 34 - height }
                    }
                    Text { id: nm; x: 58; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, parent.width * 0.5); elide: Text.ElideRight; textFormat: Text.PlainText
                        text: row.modelData === Store.home ? "Home" : Store.base(row.modelData); color: row.on ? Cute.crust : Cute.text; font { family: Cute.ui; pixelSize: 17 } }
                    Text { anchors { right: parent.right; rightMargin: 14; left: nm.right; leftMargin: 14; verticalCenter: parent.verticalCenter } horizontalAlignment: Text.AlignRight; elide: Text.ElideMiddle; textFormat: Text.PlainText
                        text: row.modelData === Store.home ? "" : Store.dir(row.modelData).replace(Store.home, "~"); color: row.on ? Qt.alpha(Cute.crust, 0.75) : Cute.subtext; font { family: Cute.ui; pixelSize: 13 } }
                    MouseArea { anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onPositionChanged: j.cur = row.index; onClicked: j.pick(row.modelData) }
                }
            }
        }
        Column {
            visible: j.hits.length === 0; anchors.centerIn: parent; spacing: 10
            PixSprite { anchors.horizontalCenter: parent.horizontalCenter; art: "mole"; c: 4; body: Qt.tint("#8f6a82", Qt.alpha(Cute.mauve, 0.15)); accent: Cute.accent; alive: j.open; look: 1 }
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: j.dugFor === j.q || Store.showcase ? "no tunnel smells like that" : "sniff sniff..."; color: Cute.subtext; font { family: Cute.ui; pixelSize: 16 } }
        }
    }
}
