import QtQuick

// "That name is taken": the one that's there and the one that's coming, side by side. Replace (the old one goes to the Trash),
// keep both, or skip. Closing the card leaves everything as it was.
Dialog {
    id: c
    property var bw
    property var req: null                         // { list: [{ new, old, same, holds }], done: how => ..., mode, dest }
    property var how: ({})                         // path -> "r" | "s" | "."
    property int at: 0
    readonly property var one: req && at < req.list.length ? req.list[at] : null
    readonly property int after: req ? req.list.length - at - 1 : 0
    title: req && req.list.length > 1 ? "that name is taken  (" + (at + 1) + " of " + req.list.length + ")" : "that name is taken"
    art: "mole"
    artBody: Qt.tint("#8f6a82", Qt.alpha(Cute.mauve, 0.15))
    cardWidth: 620
    function show(r) { req = r; how = {}; at = 0; rest.checked = false; open = true; Qt.callLater(() => keys.forceActiveFocus()); }
    function say(w) {
        let h = Object.assign({}, how), l = rest.checked ? req.list.slice(at) : [one];
        for (let x of l) h[x["new"].p] = w === "r" && x.holds ? "." : w;
        how = h;
        if (rest.checked || !after) { let r = req; req = null; close(); r.done(h); }
        else { at++; Qt.callLater(() => keys.forceActiveFocus()); }
    }
    onClosed: if (req) { req = null; Store.news("left everything as it was", "awake", false); }
    Item { id: keys; width: 1; height: 1; focus: true; Keys.onReturnPressed: c.say("."); Keys.onEnterPressed: c.say("."); Keys.onEscapePressed: c.close() }

    Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideMiddle; textFormat: Text.PlainText; text: c.one ? "“" + Store.base(c.one.old.p) + "”" : ""; color: Cute.text; font { family: Cute.ui; pixelSize: 18 } }
    component Side: Item {
        id: sd
        property var x1: null
        property string head: ""
        property bool newer: false
        readonly property string nm: x1 ? Store.base(x1.p) : ""
        readonly property bool pic: !!x1 && !x1.d && !Store.showcase && /\.(png|jpe?g|gif|webp|bmp|svg)$/i.test(nm)
        readonly property string what: x1 ? c.bw.kindOf(nm, x1.d) : "file"
        width: (parent.width - 44) / 2; height: 208
        PixBox { anchors.fill: parent; radius: 10; color: Qt.tint(Cute.base, Qt.alpha(sd.newer ? Cute.mint : Cute.peach, 0.14)); line: sd.newer ? Cute.mint : Qt.alpha(Cute.peach, 0.5) }
        Text { y: 12; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: sd.head; color: Cute.peach; font { family: Cute.font; pixelSize: 14 } }
        Item {
            anchors.horizontalCenter: parent.horizontalCenter; y: 38; width: 120; height: 96
            Rectangle { visible: im.status === Image.Ready; anchors.centerIn: im; width: im.paintedWidth + 8; height: im.paintedHeight + 8; color: "#fff6fa"; border { width: 2; color: Qt.darker(Cute.crust, 1.25) } }
            Image { id: im; anchors { fill: parent; margins: 4 } source: sd.pic ? Store.url(sd.x1.p) : ""; sourceSize { width: 240; height: 200 } fillMode: Image.PreserveAspectFit; asynchronous: true; cache: false }
            FileIcon { visible: im.status !== Image.Ready; anchors.centerIn: parent; c: 5; kind: sd.what }
        }
        Column {
            y: 144; width: parent.width; spacing: 2
            Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: !sd.x1 ? "" : sd.x1.d ? Store.things(sd.x1.n) + " inside" : Store.sizeOf(sd.x1.s); color: Cute.text; font { family: Cute.ui; pixelSize: 15 } }
            Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: sd.x1 ? "changed " + c.bw.whenOf(sd.x1.m) + (sd.newer ? "  (newer)" : "") : ""; color: sd.newer ? Cute.mint : Cute.subtext; font { family: Cute.ui; pixelSize: 14 } }
        }
    }
    Row {
        width: parent.width; spacing: 8
        Side { x1: c.one ? c.one.old : null; head: "already there"; newer: !!c.one && c.one.old.m > c.one["new"].m + 1000 }
        Text { width: 28; height: 208; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: String.fromCodePoint(0xF004D); color: Cute.peach; font { family: Cute.icons; pixelSize: 26 } }
        Side { x1: c.one ? c.one["new"] : null; head: c.req && c.req.mode === "move" ? "moving in" : "the copy"; newer: !!c.one && c.one["new"].m > c.one.old.m + 1000 }
    }
    Text { visible: !!c.one && c.one.same === true; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: "they're exactly the same inside"; color: Cute.mint; font { family: Cute.ui; pixelSize: 15 } }
    Check { id: rest; visible: c.after > 0; text: "do the same for the other " + c.after; onToggled: keys.forceActiveFocus() }
    Row {
        anchors.horizontalCenter: parent.horizontalCenter; spacing: 10
        Btn { text: "skip it"; onClicked: c.say("s") }
        Btn { text: "replace it"; on: !!c.one && !c.one.holds; onClicked: c.say("r") }
        Btn { text: "keep both"; primary: true; onClicked: c.say(".") }
    }
}
