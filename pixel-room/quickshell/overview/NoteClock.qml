import QtQuick

// The alarm clock of the notes (Fridge.qml): a tear-off calendar for the day, a ringing clock for the time.
Item {
    id: k
    property var theme
    property real at: 0                 // the reminder this note already has (0 = none)
    property bool alive: false
    property var when: new Date()
    signal pick(real ms)
    signal clear()
    signal back()
    readonly property color ink: Cute.k("#3a1f2b")
    readonly property color shell: "#ff8f7a"
    property int beat: 0
    Timer { running: k.alive; repeat: true; interval: 500; onTriggered: k.beat++ }
    function start() { let d = at > Date.now() ? new Date(at) : new Date(Date.now() + 3600e3); if (!(at > Date.now())) d.setMinutes(Math.ceil(d.getMinutes() / 5) * 5); d.setSeconds(0, 0); when = d; }
    function days(n) { let d = new Date(); d.setHours(12, 0, 0, 0); d.setDate(d.getDate() + n); return d; }
    function same(a, b) { return a.toDateString() === b.toDateString(); }
    function onDay(d) { let w = new Date(when); w.setFullYear(d.getFullYear(), d.getMonth(), d.getDate()); when = w; Cute.sfx("tick"); }
    function turn(h, m) { let w = new Date(when), d = w.getDate(); w = new Date(w.getFullYear(), w.getMonth(), d, (w.getHours() + h + 24) % 24, (Math.round(w.getMinutes() / Math.max(1, Math.abs(m))) * Math.max(1, Math.abs(m)) + m + 60) % 60); if (!m) w.setMinutes(when.getMinutes()); when = w; Cute.sfx("tick"); }
    function shift(n) { let d = new Date(when); d.setDate(d.getDate() + n); if (d >= days(0) || same(d, days(0))) onDay(d); }
    function quick(id) { let d = id === "ten" ? new Date(Date.now() + 600e3) : id === "hour" ? new Date(Date.now() + 3600e3) : days(id === "tomorrow" ? 1 : 0); if (id === "tonight") d.setHours(20, 0, 0, 0); if (id === "tomorrow") d.setHours(9, 0, 0, 0); pick(d.getTime()); }
    function key(e, v) {
        if (v === Qt.Key_Escape) back(); else if (v === Qt.Key_Return || v === Qt.Key_Enter) pick(when.getTime());
        else if (v === Qt.Key_Left) shift(-1); else if (v === Qt.Key_Right) shift(1); else if (v === Qt.Key_Up) turn(1, 0); else if (v === Qt.Key_Down) turn(-1, 0);
        else if (e.text === "+" || e.text === "=") turn(0, 5); else if (e.text === "-") turn(0, -5); else return false;
        return true;
    }

    Rectangle { x: 6; y: 8; width: parent.width; height: parent.height; color: Qt.rgba(0.1, 0, 0.05, 0.4) }
    Rectangle { anchors.fill: parent; color: "#fff6fa" }
    Rectangle { width: parent.width; height: 44; color: "#e8476f" } Rectangle { y: 44; width: parent.width; height: 4; color: "#b02f55" }
    Repeater { model: 6; Item { required property int index; x: 22 + index * 48; Rectangle { x: -4; y: 8; width: 16; height: 8; color: "#b02f55" } Rectangle { y: -8; width: 8; height: 20; color: "#e9d3dc" } Rectangle { x: 4; y: -8; width: 4; height: 20; color: "#b99aa8" } } }
    Text { anchors.horizontalCenter: parent.horizontalCenter; y: 20; text: Qt.formatDate(k.when, "dddd d MMMM").toLowerCase(); color: "#fff6fa"; font { family: k.theme.font; pixelSize: 15 } }
    Row {                               // the next seven days
        x: 10; y: 58; spacing: 4
        Repeater { model: 7
            Item { id: day; required property int index; readonly property var d: k.days(index); readonly property bool on: k.same(d, k.when); width: 36; height: 44
                transform: Hop { press: dm.pressed; high: 4 }
                PixBox { anchors.fill: parent; radius: 8; u: 4; color: day.on ? Cute.butter : Cute.k("#f7e4ec") }
                Text { anchors.horizontalCenter: parent.horizontalCenter; y: 5; text: Qt.formatDate(day.d, "ddd").toLowerCase(); color: Qt.alpha(k.ink, 0.6); font { family: k.theme.font; pixelSize: 12 } }
                Text { anchors.horizontalCenter: parent.horizontalCenter; y: 19; text: day.d.getDate(); color: k.ink; font { family: k.theme.font; pixelSize: 19 } }
                MouseArea { id: dm; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: k.onDay(day.d) } } }
    }
    Item {                              // the clock: two bells that shake, a hammer, little feet
        x: 24; y: 116; width: 248; height: 128
        readonly property int j: k.beat % 4 === 3 ? 2 : 0
        Rectangle { x: 118; y: 2 + parent.j; width: 12; height: 18; color: k.ink } Rectangle { x: 110; y: 0 + parent.j; width: 28; height: 8; color: k.ink }
        PixBox { x: 26 - parent.j; y: 4; width: 68; height: 28; radius: 14; u: 4; color: Cute.butter; line: Qt.darker(Cute.butter, 1.9) } PixBox { x: 154 + parent.j; y: 4; width: 68; height: 28; radius: 14; u: 4; color: Cute.butter; line: Qt.darker(Cute.butter, 1.9) }
        Rectangle { x: 34; y: 112; width: 20; height: 14; color: k.ink } Rectangle { x: 194; y: 112; width: 20; height: 14; color: k.ink }
        PixBox { x: 4; y: 22; width: 240; height: 96; radius: 24; u: 4; color: k.shell; line: Qt.darker(k.shell, 1.9) }
        PixBox { x: 18; y: 34; width: 212; height: 72; radius: 14; u: 4; color: "#fff6fa"; line: Qt.darker(k.shell, 1.9) }
        Text { anchors.horizontalCenter: parent.horizontalCenter; y: 44; text: Qt.formatTime(k.when, k.beat % 2 ? "HH:mm" : "HH mm"); color: k.ink; font { family: k.theme.font; pixelSize: 41 } }
        Repeater { model: [[24, 1, 0], [24, -1, 0], [194, 0, 5], [194, 0, -5]]
            Item { id: ar; required property var modelData; required property int index; x: modelData[0]; y: index % 2 ? 72 : 40; width: 30; height: 28
                transform: Hop { press: am.pressed; high: 4 }
                PixBox { anchors.fill: parent; radius: 8; u: 4; color: Cute.pink } PixSprite { anchors.centerIn: parent; art: ar.index % 2 ? "darr" : "uarr"; c: 2; body: k.ink; accent: k.ink }
                MouseArea { id: am; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: k.turn(ar.modelData[1], ar.modelData[2]) } } }
        MouseArea { x: 56; y: 34; width: 68; height: 72; acceptedButtons: Qt.NoButton; onWheel: w => k.turn(w.angleDelta.y > 0 ? 1 : -1, 0) } MouseArea { x: 124; y: 34; width: 68; height: 72; acceptedButtons: Qt.NoButton; onWheel: w => k.turn(0, w.angleDelta.y > 0 ? 5 : -5) }
    }
    Flow {
        x: 10; y: 254; width: 284; spacing: 5
        Repeater { model: [["ten", "in 10 min"], ["hour", "in 1 hour"], ["tonight", "tonight"], ["tomorrow", "tomorrow"]]
            Tag { required property var modelData; visible: modelData[0] !== "tonight" || new Date().getHours() < 20; small: true; text: modelData[1]; onTapped: k.quick(modelData[0]) } }
    }
    component Tag: Item { id: tg; property string text; property bool big: false; property bool small: false; signal tapped(); width: tl.implicitWidth + (small ? 14 : 22); height: 28
        transform: Hop { press: gm.pressed; high: 4 }
        PixBox { anchors.fill: parent; radius: 8; u: 4; color: tg.big ? Cute.mint : Cute.k("#f7e4ec") } Text { id: tl; anchors.centerIn: parent; text: tg.text; color: k.ink; font { family: k.theme.font; pixelSize: tg.small ? 12 : 15 } }
        MouseArea { id: gm; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { Cute.click(); tg.tapped(); } } }
    Row { x: 14; y: parent.height - 38; spacing: 6; Tag { text: "set it"; big: true; onTapped: k.pick(k.when.getTime()) } Tag { visible: k.at > 0; text: "no alarm"; onTapped: k.clear() } Tag { text: "back"; onTapped: k.back() } }
}
