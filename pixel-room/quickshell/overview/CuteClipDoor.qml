// Who can pin things on the clipboard board (CuteClips.qml): a guest list by the door. Apps that are off the list are
// never remembered; codes and things that look like passwords fall off by themselves. Kept in ~/.config/cute/clips.json.
import QtQuick
import Quickshell.Io

Item {
    id: d
    property var p
    property bool on: false
    property var apps: []
    property int minutes: 5
    onOnChanged: if (on) { reader.running = true; keys.forceActiveFocus(); Cute.sfx("on"); }
    Process { id: reader; command: [d.p ? d.p.tool : "", "apps"]; stdout: StdioCollector { onStreamFinished: try { let j = JSON.parse(text); d.apps = j.apps; d.minutes = j.minutes; } catch (e) {} } }
    function flip(i) { let l = apps.slice(), a = Object.assign({}, l[i]); a.never = !a.never; l[i] = a; apps = l; at = i; p.run("never", a.app, a.never ? "on" : "off"); Cute.sfx(a.never ? "off" : "on"); bump.restart(); }
    function guard(m) { minutes = m; p.run("guard", String(m)); }
    property int at: 0
    property real hop: 0
    NumberAnimation { id: bump; target: d; property: "hop"; from: 1; to: 0; duration: 240; easing.type: Easing.OutBounce }
    readonly property color wood: Qt.tint(Cute.oak, Qt.alpha(Cute.shade, 0.6))
    readonly property string font: p ? p.theme.font : ""
    Item { id: keys; Keys.onPressed: e => {
        let k = Vim.key(e, false), step = { [Qt.Key_Left]: -1, [Qt.Key_Right]: 1, [Qt.Key_Up]: -3, [Qt.Key_Down]: 3 }[k];
        if (k === Qt.Key_Escape) d.p.back(); else if (step) { d.at = Math.max(0, Math.min(d.apps.length - 1, d.at + step)); let y = Math.floor(d.at / 3) * 62; if (y < list.contentY) list.contentY = y; else if (y + 62 > list.contentY + list.height) list.contentY = y + 62 - list.height; }
        else if ((k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space) && d.apps[d.at]) d.flip(d.at); else return; e.accepted = true; } }

    Text { y: 6; text: "who can pin things up?"; color: d.p ? d.p.theme.cText : "white"; font { family: d.font; pixelSize: 16 } }
    CuteChip { anchors.right: parent.right; y: 2; text: "back to the board"; onTapped: d.p.back() }
    Rectangle { x: 4; y: 46; width: parent.width; height: 488; color: Qt.rgba(0.1, 0, 0.05, 0.3) }
    Canvas {                                // a hall with a door
        y: 40; width: parent.width; height: 488; renderStrategy: Canvas.Immediate
        property string key: [Cute.surface1, d.wood, Cute.isLight].join()
        onKeyChanged: requestPaint()
        onPaint: {
            let g = getContext("2d"), wall = Cute.isLight ? Cute.milk : Cute.surface1, R = (c, x, y, w, h) => { g.fillStyle = String(c); g.fillRect(x, y, w, h); };
            R(wall, 0, 0, width, 412); for (let x = 0; x < width; x += 32) R(Cute.isLight ? Cute.milkLit : Qt.lighter(wall, 1.08), x, 0, 16, 412);
            R(Cute.isLight ? Cute.milkDeep : Qt.darker(wall, 1.35), 0, 412, width, 76); R(Cute.isLight ? Cute.milkLine : Qt.darker(wall, 1.6), 0, 412, width, 4);
            let w = d.wood, X = 24, Y = 92; R(Qt.darker(w, 1.5), X - 8, Y - 8, 168, 328); R(w, X, Y, 152, 320); R(Qt.lighter(w, 1.25), X, Y, 152, 4);
            for (let q of [[16, 20], [84, 20], [16, 172], [84, 172]]) { R(Qt.darker(w, 1.25), X + q[0], Y + q[1], 52, 128); R(Qt.darker(w, 1.12), X + q[0] + 4, Y + q[1] + 4, 48, 124); }
            R(Cute.butter, X + 132, Y + 156, 12, 12); R(Qt.lighter(Cute.butter, 1.2), X + 132, Y + 156, 4, 4);
            R(Cute.accent, 8, 440, 184, 28); R(Qt.lighter(Cute.accent, 1.15), 8, 440, 184, 4);
        }
    }
    PixSprite { x: 72; y: 386 - d.hop * 22; art: "clipper"; c: 6; body: Cute.mint; accent: Cute.peach; alive: d.on; look: 1; mood: d.hop > 0.1 ? "happy" : "awake" }
    Flickable {
        id: list
        x: 212; y: 62; width: 556; height: 360; clip: true; contentHeight: grid.height; boundsBehavior: Flickable.StopAtBounds
        Grid {
            id: grid; columns: 3; columnSpacing: 10; rowSpacing: 12; topPadding: 6; leftPadding: 4
            Repeater {
                model: d.apps
                Rectangle {                 // a name tag
                    id: tag
                    required property var modelData
                    required property int index
                    readonly property color ink: [Cute.butter, Cute.pink, Cute.mint, Cute.mauve, Cute.peach][index % 5]
                    width: 172; height: 50; color: modelData.never ? Qt.tint(ink, Qt.alpha(Cute.isLight ? "#ffffff" : Cute.crust, 0.6)) : ink
                    border { width: d.at === index && keys.activeFocus || tm.containsMouse ? 3 : 0; color: "#fff6fa" }
                    transform: Hop { press: tm.pressed; high: 4 }
                    Rectangle { z: -1; x: 4; y: 4; width: parent.width; height: parent.height; color: Qt.alpha(Cute.k("#290d1a"), 0.35) }
                    Rectangle { x: 80; y: 6; width: 14; height: 5; color: Cute.crust }
                    Text { x: 10; y: 14; width: 152; elide: Text.ElideRight; text: tag.modelData.name; textFormat: Text.PlainText; color: tag.modelData.never && !Cute.isLight ? "#fff6fa" : Cute.crust; font { family: d.font; pixelSize: 15 } }
                    Text { x: 10; y: 32; text: tag.modelData.never ? "stays outside" : "come in"; color: Qt.alpha(tag.modelData.never && !Cute.isLight ? "#fff6fa" : Cute.crust, 0.7); font { family: d.font; pixelSize: 11 } }
                    MouseArea { id: tm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: d.flip(tag.index) }
                }
            }
        }
    }
    Rectangle { visible: list.contentHeight > list.height; x: 774; width: 6; color: Cute.accent; height: Math.max(24, list.height * list.height / list.contentHeight); y: list.y + (list.height - height) * list.contentY / Math.max(1, list.contentHeight - list.height) }
    Text { x: 216; y: 460; text: "codes and passwords fall off after"; color: Cute.isLight ? Cute.crust : "#fff6fa"; font { family: d.font; pixelSize: 14 } }
    Row { x: 216; y: 482; spacing: 8
        Repeater { model: [[2, "2 minutes"], [5, "5 minutes"], [30, "half an hour"], [0, "never"]]; CuteChip { required property var modelData; text: modelData[1]; on: true; tint: d.minutes === modelData[0] ? Cute.accent : Cute.butter; onTapped: d.guard(modelData[0]) } } }
}
