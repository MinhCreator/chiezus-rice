import QtQuick

// The peek on the side: what's picked, as a framed picture or a page, its name and a few facts. It changes by itself as you pick.
Item {
    id: s
    property var bw                                // the burrow it looks at (the one you use, when there are two)
    property bool live: false
    readonly property int n: bw ? Object.keys(bw.sel).length : 0
    readonly property var it: { if (!bw) return null; bw.count; return bw.item(bw.cur); }
    readonly property bool many: n > 1
    readonly property bool self: !it || (!bw.sel[it.path] && n === 0)      // nothing picked: the folder itself
    readonly property string path: self ? (bw && !bw.virt ? bw.here : "") : it.path
    readonly property bool dir: self || it.dir
    readonly property string name: self ? (!bw ? "" : bw.virt === "recent://" ? "Recent" : bw.virt ? bw.virt.slice(6) : path === Store.trash ? "Trash" : path === Store.home ? "Home" : path === "/" ? "Computer" : Store.base(path)) : it.name
    readonly property string ext: !dir && name.indexOf(".") > 0 ? name.split(".").pop().toLowerCase() : ""
    readonly property string kind: bw ? bw.kindOf(name, dir) : "file"
    readonly property bool photo: /^(png|jpe?g|gif|webp|bmp|svg|ico|tiff?)$/.test(ext)
    readonly property bool shy: Store.showcase     // showcase mode never shows what's inside my things
    readonly property var look: Store.looks[path] || null
    readonly property real stamp: self || !it ? 0 : it.mod
    readonly property string key: live ? (many ? "many" + n : path + "|" + (self ? bw.count : stamp)) : ""
    property string pic: ""
    property var facts: []
    property real size: -1                         // asked fresh: a file that has just been written can still say 0 in the list
    property var names: []
    property string text: ""
    property int ticket: 0
    onKeyChanged: { ticket++; ask.restart(); pic = ""; facts = []; size = -1; names = []; text = ""; pop.restart(); }
    Timer {
        id: ask; interval: 170
        onTriggered: {
            if (!s.key || s.many || s.shy || !s.path) return;
            let me = s.ticket, p = s.path;
            if (s.photo) s.pic = Store.url(p);
            else if (s.ext === "pdf" || s.kind === "video") Store.call(["thumb", p, "480"], r => { if (r.ok && me === s.ticket) s.pic = "file://" + r.thumb; });
            Store.call(["look", p], r => { if (!r.ok || me !== s.ticket) return; s.facts = r.facts; s.size = r.size; s.names = r.names || []; s.text = r.text; });
        }
    }
    readonly property string what: many ? "" : dir ? (path === Store.home ? "where everything lives" : "a tunnel") : ({ image: "a picture", audio: "a song", video: "a video", archive: "a packed box", pdf: "a PDF", code: "some code", text: "something to read", app: "an app" })[kind] || "a file"
    readonly property var rows: {
        let l = [];
        if (many) {
            let its = bw.selItems(), f = its.filter(x => !x.dir), d = its.length - f.length;
            if (f.length) l.push(["files", f.length + "  (" + Store.sizeOf(f.reduce((a, x) => a + x.size, 0)) + ")"]);
            if (d) l.push(["tunnels", String(d)]);
            return l;
        }
        if (!dir) l.push(["size", Store.sizeOf(size >= 0 ? size : it.size)]);
        l = l.concat(facts);
        if (stamp) l.push(["changed", bw.whenOf(stamp)]);
        if (Store.due[path]) l.push(["", Store.dueWords(Store.daysLeft(Store.due[path]))]);
        return l;
    }

    Rectangle { anchors.fill: parent; color: Qt.alpha(Cute.shade, 0.35) }
    Rectangle { width: 4; height: parent.height; color: Qt.darker(Cute.peach, 1.9) }
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: s.bw.grabKeys(); onWheel: w => w.accepted = true }
    Flickable {
        id: fl
        anchors { fill: parent; leftMargin: 4 }
        contentHeight: col.height + 32; clip: true; boundsBehavior: Flickable.StopAtBounds
        Column {
            id: col
            x: 16; width: parent.width - 32; spacing: 12
            y: Math.max(16, (fl.height - height) / 2)
            NumberAnimation { id: pop; target: col; property: "opacity"; from: 0.2; to: 1; duration: 180 }
            Item {                                 // the picture, in a frame on a nail
                id: stage
                readonly property bool framed: img.status === Image.Ready
                width: parent.width; height: framed ? img.paintedHeight + 28 : 116
                Rectangle { visible: stage.framed; x: parent.width / 2 - 3; width: 6; height: 6; color: Cute.butter }
                Rectangle {
                    visible: stage.framed; anchors.horizontalCenter: parent.horizontalCenter; y: 8
                    width: img.paintedWidth + 16; height: img.paintedHeight + 16; color: "#fff6fa"; border { width: 4; color: Qt.darker(Cute.crust, 1.25) }
                }
                Image {
                    id: img
                    anchors.horizontalCenter: parent.horizontalCenter; y: 16
                    width: parent.width - 16; height: Math.min(230, Math.max(140, s.height * 0.4))
                    verticalAlignment: Image.AlignTop
                    source: s.pic; sourceSize { width: 420; height: 460 } fillMode: Image.PreserveAspectFit; asynchronous: true
                }
                Item {
                    visible: !stage.framed; anchors.horizontalCenter: parent.horizontalCenter; y: 6; width: 96; height: 104
                    FileIcon { visible: s.many; x: 12; y: 2; kind: "file"; c: 6; opacity: 0.7 }
                    FileIcon { visible: s.many; x: -8; y: 8; kind: "file"; c: 6; opacity: 0.85 }
                    FileIcon { kind: s.many ? "file" : s.kind; c: 6; tint: s.look && s.look.color ? s.look.color : Cute.pink; y: s.many ? 12 : 0 }
                    PixSprite { visible: !s.many && !!s.look && !!s.look.art; art: s.look && s.look.art ? s.look.art : "mole"; c: 3; body: Qt.lighter(s.look && s.look.color ? s.look.color : Cute.pink, 1.1); accent: Cute.accent; alive: s.live && visible; mood: "awake"; x: 96 - width * 0.62; y: 104 - height }
                }
            }
            Column {
                width: parent.width; spacing: 2
                Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: s.many ? s.n + " things" : s.name; wrapMode: Text.WrapAnywhere; maximumLineCount: 3; elide: Text.ElideRight; textFormat: Text.PlainText; color: Cute.text; font { family: Cute.ui; pixelSize: 17 } }
                Text { visible: text !== ""; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: s.what; color: Cute.peach; font { family: Cute.font; pixelSize: 13 } }
            }
            Row {
                visible: tg.count > 0; anchors.horizontalCenter: parent.horizontalCenter; spacing: 6
                Repeater { id: tg; model: s.many || !s.path ? [] : Store.tagsOf(s.path)
                    Row { required property var modelData; spacing: 4; Rectangle { width: 12; height: 12; color: Store.tagColor(modelData); border { width: 2; color: Qt.darker(Cute.crust, 1.2) } anchors.verticalCenter: parent.verticalCenter } Text { text: modelData; color: Cute.subtext; font { family: Cute.ui; pixelSize: 13 } } } }
            }
            Column {
                visible: s.rows.length > 0
                width: parent.width; spacing: 4
                Repeater {
                    model: s.rows
                    Item {
                        required property var modelData
                        width: col.width; height: Math.max(18, v.height)
                        Text { id: k; text: parent.modelData[0]; color: Qt.alpha(Cute.subtext, 0.85); font { family: Cute.ui; pixelSize: 14 } }
                        Text { id: v; anchors.right: parent.right; width: parent.width - k.width - 10; horizontalAlignment: k.text ? Text.AlignRight : Text.AlignHCenter; text: parent.modelData[1]; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight; textFormat: Text.PlainText; color: Cute.text; font { family: Cute.ui; pixelSize: 14 } }
                    }
                }
            }
            Column {                               // what's in a folder
                visible: s.names.length > 0; width: parent.width; spacing: 4
                Repeater {
                    model: s.names
                    Row {
                        required property var modelData
                        spacing: 8
                        FileIcon { c: 1; kind: s.bw.kindOf(parent.modelData[0], parent.modelData[1]); anchors.verticalCenter: parent.verticalCenter }
                        Text { width: col.width - 24; text: parent.modelData[0]; elide: Text.ElideRight; textFormat: Text.PlainText; color: Cute.subtext; font { family: Cute.ui; pixelSize: 14 } }
                    }
                }
            }
            Item {                                 // the first words, on a sheet of paper
                visible: s.text !== "" && !stage.framed; width: parent.width; height: words.height + 24
                PixBox { anchors.fill: parent; radius: 8; color: Cute.paper; line: Qt.darker(Cute.crust, 1.2) }
                Text { id: words; x: 12; y: 12; width: parent.width - 24; text: s.text; wrapMode: Text.Wrap; maximumLineCount: 11; elide: Text.ElideRight; textFormat: Text.PlainText; color: Cute.crust; font { family: Cute.ui; pixelSize: 13 } }
            }
        }
    }
}
