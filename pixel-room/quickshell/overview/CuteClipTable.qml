// One thing from the clipboard board (CuteClips.qml), big, on a work table: change its words before they go in,
// see a picture properly, make a code a phone can read, give it a name and a drawer, and whatever else fits what it is.
import QtQuick
import Quickshell.Io

Item {
    id: t
    property var p
    property var clip: null
    readonly property bool pic: !!clip && clip.image
    readonly property bool isFiles: !!clip && clip.files > 0
    readonly property bool link: !!clip && p.isLink(clip)
    readonly property string hex: { let m = pic ? null : paper.text.trim().match(/^#([0-9a-f]{3}|[0-9a-f]{6})$/i); return m ? m[0] : colour; }
    property string colour: ""              // it was a colour when it came, whatever it's written as now
    property string was: ""                 // the words as they were copied
    property bool ready: false
    readonly property bool edited: ready && !pic && !isFiles && paper.text !== was
    property var code: []                   // rows of a QR code
    property string said: ""
    function lay(c) {
        clip = c; ready = false; was = ""; paper.text = pic ? "" : c.text; colour = p.hexOf(c); code = []; said = ""; nameBox.text = c.name; newDrawer.text = "";
        if (!pic) { reader.command = [p.tool, "text", c.id]; reader.running = true; }
        else { shot.source = ""; shower.command = [p.tool, "thumb", c.id, p.tmp + "/big" + c.id.replace(":", "")]; shower.running = true; }
        come.restart(); (pic || isFiles ? keys : paper).forceActiveFocus();
    }
    Process { id: reader; stdout: StdioCollector { onStreamFinished: { let s = text.slice(0, 200000).replace(/\r\n/g, "\n"); if (t.isFiles) try { s = s.trim().split("\n").map(f => decodeURIComponent(f.replace("file://", ""))).join("\n"); } catch (e) {} paper.text = s; t.was = paper.text; paper.cursorPosition = 0; t.ready = true; } } }
    Process { id: shower; onExited: c => { if (c === 0) shot.source = "file://" + command[3]; } }
    Process { id: coder; property string text; stdinEnabled: true; stdout: StdioCollector { onStreamFinished: t.code = text.split("\n").filter(l => l) } onStarted: { write(text); stdinEnabled = false; } onExited: c => { if (c) { t.said = "too long for a code"; Cute.sfx("bad"); } else Cute.sfx("on"); } }

    // changed words go in through stdin, anything else by its id
    function act(args, stamp) {
        if (!clip || p.took) return;
        if (edited) p.feed(args.concat(["-"]), paper.text, c => c ? oops() : p.leave("", stamp)); else { p.run(...args, clip.id); p.leave("", stamp); }
    }
    function oops() { said = "that didn't work"; Cute.sfx("bad"); }
    function paste() { act(["paste", p.win, "each"], p.win ? "there u go!" : "copied!"); }
    function copy() { act(["copy"], "copied!"); }
    function qr() { if (code.length) { code = []; Cute.sfx("off"); return; } if (coder.running) return; coder.text = paper.text.trim(); coder.command = [p.tool, "qr", "-"]; coder.stdinEnabled = true; coder.running = true; }
    Process { id: poster; onExited: c => { t.said = c ? "that didn't work" : "it's on your fridge!"; Cute.sfx(c ? "bad" : "pin"); } }
    function fridge() { if (edited) { p.feed(["note", "-"], paper.text, c => { said = c ? "that didn't work" : "it's on your fridge!"; Cute.sfx(c ? "bad" : "pin"); }); return; } if (poster.running) return; poster.command = [p.tool, "note", clip.id]; poster.running = true; }
    Process { id: easel; command: [t.p ? t.p.tool : "", "hold", t.clip ? t.clip.id : ""]; stdout: StdioCollector { onStreamFinished: { let f = text.trim(); if (!f) return; t.p.close(); t.p.draw(f); } } }
    Process { id: namer; onExited: c => { if (c) { t.oops(); return; } t.p.lister_(); } stdout: StdioCollector { onStreamFinished: { let id = text.trim(); newDrawer.text = ""; if (id && t.clip) t.clip = Object.assign({}, t.clip, { id: id, pinned: true, name: nameBox.text.trim(), drawer: t.want }); } } }
    property string want: ""
    function name(d) { if (!clip || namer.running) return; want = d; namer.command = [p.tool, "name", clip.id, nameBox.text, d]; namer.running = true; Cute.sfx("pin"); said = d ? "it lives in " + d + " now" : "pinned!"; }
    function toss() { p.run("drop", clip.id); let c = p.all.find(x => x.id === clip.id); p.page = "board"; Cute.sfx("off"); if (c) p.shed([c]); }
    function change(f) { let s = paper.text; paper.selectAll(); paper.insert(0, ""); paper.remove(0, paper.length); paper.insert(0, f(s)); Cute.sfx("tick"); }
    function tidy(s) { return s.split("\n").map(l => l.replace(/[ \t\u00a0]+/g, " ").trim()).join("\n").replace(/\n{3,}/g, "\n\n").trim(); }
    function rgb() { let c = Qt.color(hex); return [c.r, c.g, c.b].map(v => Math.round(v * 255)); }
    function hsl() { let c = Qt.color(hex); return `hsl(${Math.round(Math.max(0, c.hslHue) * 360)}, ${Math.round(c.hslSaturation * 100)}%, ${Math.round(c.hslLightness * 100)}%)`; }

    readonly property color wood: Qt.tint(Cute.oak, Qt.alpha(Cute.shade, 0.52))
    component Btn: CuteChip { on: true; tint: Cute.pink }
    component Line: Rectangle {             // somewhere to write a word
        property alias text: li.text; property string ghost; signal done()
        height: 30; color: "#fff6fa"; border { width: 2; color: li.activeFocus ? Cute.accent : Qt.darker(t.wood, 1.4) }
        TextInput { id: li; x: 10; width: parent.width - 20; anchors.verticalCenter: parent.verticalCenter; clip: true; maximumLength: 40; color: Cute.crust; selectionColor: Cute.accent; font { family: t.p ? t.p.theme.font : ""; pixelSize: 14 }
            Keys.onPressed: e => { if (e.key === Qt.Key_Escape) t.p.back(); else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) parent.done(); else return; e.accepted = true; }
            Text { visible: !parent.text; text: parent.parent.ghost; color: Qt.alpha(Cute.crust, 0.45); font: parent.font } }
    }
    function pressed(e) {
        let ctrl = e.modifiers & Qt.ControlModifier, enter = e.key === Qt.Key_Return || e.key === Qt.Key_Enter;
        if (e.key === Qt.Key_Escape) { if (code.length) code = []; else p.back(); }
        else if (enter && (ctrl || pic || isFiles)) paste();
        else if (e.key === Qt.Key_C && ctrl && !paper.selectedText) copy();
        else if (e.key === Qt.Key_P && ctrl) name(clip.drawer);
        else if (e.key === Qt.Key_S && ctrl) act(["send"], "off it goes!");
        else return;
        e.accepted = true;
    }
    Item { id: keys; Keys.onPressed: e => t.pressed(e) }

    Rectangle { x: 4; y: 46; width: parent.width; height: 488; color: Qt.rgba(0.1, 0, 0.05, 0.3) }
    Canvas {                                // the table: planks
        y: 40; width: parent.width; height: 488; renderStrategy: Canvas.Immediate
        property color ink: t.wood
        onInkChanged: requestPaint()
        onPaint: {
            let g = getContext("2d"), r0 = 17, rnd = () => (r0 = (r0 * 1103 + 377) % 2833) / 2833;
            for (let y = 0, i = 0; y < height; y += 61, i++) {
                g.fillStyle = String(i % 2 ? ink : Qt.darker(ink, 1.05)); g.fillRect(0, y, width, 61); g.fillStyle = String(Qt.darker(ink, 1.28)); g.fillRect(0, y + 57, width, 4);
                g.fillStyle = String(Qt.darker(ink, 1.13)); for (let k = 0; k < 7; k++) g.fillRect(Math.floor(rnd() * width / 4) * 4, y + 12 + Math.floor(rnd() * 9) * 4, 24 + Math.floor(rnd() * 12) * 4, 4);
            }
            g.fillStyle = String(Qt.lighter(ink, 1.3)); g.fillRect(0, 0, width, 4);
        }
    }
    Text { y: 6; width: 700; elide: Text.ElideRight; text: t.said || (t.clip ? t.p.about(t.clip) : ""); textFormat: Text.PlainText; color: t.p ? t.p.theme.cText : "white"; font { family: t.p ? t.p.theme.font : ""; pixelSize: 16 } }
    CuteChip { anchors.right: parent.right; y: 2; text: "back to the board"; onTapped: t.p.back() }

    Item {                                  // the paper
        id: sheet
        x: 24; y: 62; width: 500; height: t.pic || t.isFiles ? 442 : 390
        property real drop: 0
        NumberAnimation { id: come; target: sheet; property: "drop"; from: 1; to: 0; duration: 260; easing.type: Easing.OutBack }
        transform: Translate { y: -sheet.drop * 50 }
        readonly property color ink: t.pic ? Cute.k("#fff2f6") : t.link ? "#cfe3ff" : t.hex ? Cute.k("#fff2f6") : Cute.butter
        Rectangle { x: 8; y: 10; width: parent.width; height: parent.height; color: Qt.alpha(Cute.k("#290d1a"), 0.4) }
        Rectangle { anchors.fill: parent; color: sheet.ink }
        Rectangle { width: parent.width; height: 18; color: Qt.darker(sheet.ink, 1.1) }
        Rectangle { visible: !!t.hex && !t.code.length; x: 18; y: 36; width: parent.width - 36; height: 220; color: t.hex || "black" }
        Flickable {
            id: view; visible: !t.pic && !t.code.length
            x: 20; y: t.hex ? 276 : 34; width: parent.width - 40; height: parent.height - y - 18; clip: true; contentHeight: paper.height; boundsBehavior: Flickable.StopAtBounds; acceptedButtons: Qt.NoButton
            TextEdit {
                id: paper
                width: view.width; height: Math.max(view.height, contentHeight + 4); wrapMode: TextEdit.Wrap; textFormat: TextEdit.PlainText; selectByMouse: true; readOnly: t.isFiles || !t.ready
                color: Cute.crust; selectionColor: Cute.accent; font { family: t.p ? t.p.theme.font : ""; pixelSize: 17 }
                onCursorRectangleChanged: { let r = cursorRectangle; if (r.y < view.contentY) view.contentY = r.y; else if (r.y + r.height > view.contentY + view.height) view.contentY = r.y + r.height - view.height; }
                Keys.onPressed: e => t.pressed(e)
            }
        }
        Rectangle { visible: view.visible && view.contentHeight > view.height + 4; x: parent.width - 12; width: 6; color: Cute.accent; height: Math.max(24, view.height * view.height / view.contentHeight); y: view.y + (view.height - height) * view.contentY / Math.max(1, view.contentHeight - view.height) }
        Rectangle { visible: t.pic; x: 16; y: 32; width: parent.width - 32; height: parent.height - 48 - (words.visible ? words.height + 10 : 0); color: Cute.crust
            Image { id: shot; anchors { fill: parent; margins: 4 } asynchronous: true; cache: false; fillMode: Image.PreserveAspectFit; sourceSize: Qt.size(1400, 1100) } }
        Text { id: words; visible: t.pic && !!t.clip.words; x: 18; y: parent.height - height - 12; width: parent.width - 36; text: t.pic ? t.clip.words : ""; textFormat: Text.PlainText; wrapMode: Text.Wrap; maximumLineCount: 3; elide: Text.ElideRight; color: Qt.alpha(Cute.crust, 0.75); font { family: t.p ? t.p.theme.font : ""; pixelSize: 13 } }
        Rectangle {                         // the code, dark on white so any phone can read it
            visible: t.code.length > 0; anchors.centerIn: parent; anchors.verticalCenterOffset: 8; readonly property int u: Math.max(2, Math.floor(330 / (t.code.length + 8))); width: u * (t.code.length + 8); height: width; color: "#ffffff"
            Canvas { anchors.fill: parent; renderStrategy: Canvas.Immediate; property var rows: t.code; onRowsChanged: requestPaint(); onWidthChanged: requestPaint()
                onPaint: { let g = getContext("2d"), u = parent.u; g.clearRect(0, 0, width, height); g.fillStyle = "#2a1020"; rows.forEach((l, y) => { for (let x = 0; x < l.length; x++) if (l[x] === "#") g.fillRect((x + 4) * u, (y + 4) * u, u, u); }); } }
        }
        Rectangle { x: parent.width / 2 - 40; y: -8; width: 80; height: 20; color: Qt.alpha(Cute.mint, 0.9); Row { x: 8; spacing: 10; Repeater { model: 5; Rectangle { width: 6; height: 20; color: Qt.rgba(1, 1, 1, 0.35) } } } }
    }
    Row {                                   // change how it's written
        x: 24; y: 470; spacing: 8; visible: !t.pic && !t.isFiles && !t.code.length
        Btn { visible: !t.hex; text: "CAPS"; tint: Cute.peach; onTapped: t.change(s => s.toUpperCase()) }
        Btn { visible: !t.hex; text: "small"; tint: Cute.peach; onTapped: t.change(s => s.toLowerCase()) }
        Btn { visible: !t.hex; text: "one line"; tint: Cute.peach; onTapped: t.change(s => s.replace(/\s+/g, " ").trim()) }
        Btn { visible: !t.hex; text: "tidy up"; tint: Cute.peach; onTapped: t.change(s => t.tidy(s)) }
        Btn { visible: !!t.hex; text: "hex"; tint: Cute.peach; onTapped: t.change(() => "#" + t.rgb().map(v => v.toString(16).padStart(2, "0")).join("")) }
        Btn { visible: !!t.hex; text: "rgb"; tint: Cute.peach; onTapped: t.change(() => "rgb(" + t.rgb().join(", ") + ")") }
        Btn { visible: !!t.hex; text: "hsl"; tint: Cute.peach; onTapped: t.change(() => t.hsl()) }
        Btn { visible: t.edited; text: "as it was"; tint: Cute.mauve; onTapped: t.change(() => t.was) }
    }

    Column {
        x: 552; y: 66; width: 214; spacing: 14
        Flow {
            width: parent.width; spacing: 8
            Btn { text: "paste"; tint: Cute.mint; onTapped: t.paste() }
            Btn { text: "copy"; tint: Cute.mint; onTapped: t.copy() }
            Btn { visible: t.link; text: "open it"; tint: Cute.butter; onTapped: { t.p.run("open", t.clip.id); t.p.leave("", "off it goes!"); } }
            Btn { visible: t.isFiles; text: "open"; tint: Cute.butter; onTapped: { t.p.run("open", t.clip.id); t.p.leave("", "off it goes!"); } }
            Btn { visible: t.isFiles; text: "show in burrow"; tint: Cute.butter; onTapped: { t.p.run("show", t.clip.id); t.p.leave("", "off it goes!"); } }
            Btn { visible: t.pic; text: "draw on it"; tint: Cute.butter; onTapped: if (!easel.running) easel.running = true }
            Btn { visible: t.pic && !!t.clip.words; text: "copy its words"; tint: Cute.butter; onTapped: { t.p.run("words", t.clip.id); t.p.leave("", "copied!"); } }
            Btn { visible: !t.pic && !t.isFiles; text: t.code.length ? "words again" : "qr code"; tint: Cute.butter; onTapped: t.qr() }
            Btn { visible: !t.isFiles; text: "to my fridge"; onTapped: t.fridge() }
            Btn { visible: !t.isFiles; text: "to my phone"; onTapped: t.act(["send"], "off it goes!") }
            Btn { text: "throw away"; onTapped: t.toss() }
        }
        Item { width: 1; height: 2 }
        Text { text: "its name"; color: Cute.isLight ? Cute.crust : "#fff6fa"; font { family: t.p ? t.p.theme.font : ""; pixelSize: 14 } }
        Line { id: nameBox; width: parent.width; ghost: "a name"; onDone: t.name(t.clip.drawer) }
        Text { text: "its drawer"; color: Cute.isLight ? Cute.crust : "#fff6fa"; font { family: t.p ? t.p.theme.font : ""; pixelSize: 14 } }
        Flow {
            width: parent.width; spacing: 6; visible: t.p ? t.p.drawers.length > 0 : false
            Repeater { model: t.p ? t.p.drawers.slice(0, 6) : []; CuteChip { required property string modelData; text: modelData; on: true; tint: t.clip && t.clip.drawer === modelData ? Cute.accent : Cute.butter; onTapped: t.name(t.clip.drawer === modelData ? "" : modelData) } }
        }
        Line { id: newDrawer; width: parent.width; ghost: "a new drawer"; onDone: { if (text.trim()) { t.name(text.trim().toLowerCase().slice(0, 20)); text = ""; } } }
        Btn { text: t.clip && t.clip.pinned ? "save" : "pin it up"; tint: Cute.accent; onTapped: t.name(newDrawer.text.trim().toLowerCase().slice(0, 20) || t.clip.drawer) }
    }
    PixSprite { x: 462; y: 466; art: "clipper"; c: 5; body: Cute.mint; accent: Cute.peach; alive: t.visible; look: 1; mood: t.p && t.p.took ? "happy" : "awake" }
}
