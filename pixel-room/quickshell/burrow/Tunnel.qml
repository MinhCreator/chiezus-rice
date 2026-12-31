import QtQuick

// The mole at work: a tunnel that opens along the bottom while a job runs. Carrying things = he pushes a cart, and how far he
// gets is how far it is. Unpacking / packing, tidying, emptying the Trash and photo jobs each have their own little scene.
Item {
    id: t
    property bool live: true                       // the window is on screen
    readonly property var job: Store.jobs.find(j => j.state === "run" && kindOf(j) !== "") || null
    property var shown: null                       // the job on stage (it stays for its bow after it's done)
    property string scene: ""
    property bool open: false
    property real p: 0                             // 0..1, how far
    property string file: ""
    property string title: ""
    property int step: 0
    property real since: 0
    property bool there: false                     // the cart has arrived
    Timer { interval: 430; running: t.p >= 1; onTriggered: t.there = true }
    onPChanged: if (p < 1) there = false
    readonly property int waiting: Store.jobs.filter(j => j.state === "wait").length
    readonly property bool measured: scene === "cart" || p > 0.06
    function kindOf(j) {
        let a = j.args[0];
        if (a === "copy" || a === "move" || a === "place" || a === "dup") return "cart";
        if (a === "extract" || a === "compress") return "chest";
        if (a === "empty" || a === "delete") return "ghost";
        if (a === "pic" || a === "join") return "photo";
        return a === "pairs" && j.title === "tidying" ? "broom" : "";
    }
    onJobChanged: if (job && Store.settings.scenes) begin(job)
    function begin(j) {
        bye.stop();
        if (!open || shown !== j) { p = 0; since = Date.now(); }
        shown = j; scene = kindOf(j); title = j.title; file = ""; open = true; wait.restart();
    }
    Connections { target: Store; function onJobsChanged() { t.follow(); } }
    function follow() {
        if (!shown) return;
        if (shown.state === "run") { if (shown.p < 1) p = shown.p; if (shown.f) file = shown.f; return; }
        if (shown.state === "fail") { shown = null; bye.interval = 1; bye.restart(); return; }
        if (!bye.running) { bye.interval = Math.max(900, 1500 - (Date.now() - since)); bye.restart(); p = 1; }
    }
    Timer { id: wait; interval: 60; onTriggered: t.follow() }
    Timer { id: bye; onTriggered: { t.shown = null; if (!t.job) t.open = false; } }
    Timer { running: t.height > 0 && t.live; repeat: true; interval: 130; onTriggered: t.step++ }

    height: open ? 92 : 0
    visible: height > 0
    clip: true
    Behavior on height { NumberAnimation { duration: 220; easing.type: Easing.OutQuad } }
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onWheel: w => w.accepted = true }

    Item {
        width: parent.width; height: 92
        Canvas {                                   // the dug-out: dark earth, a bumpy roof, beams and a rail
            id: dug
            anchors.fill: parent
            property color deep: Cute.isLight ? Qt.tint(Cute.k("#fdebf3"), Qt.alpha(Cute.pink, 0.62)) : Qt.darker(Cute.shade, 1.25)
            property color rim: Cute.isLight ? Qt.tint("#ffffff", Qt.alpha(Cute.peach, 0.75)) : Qt.tint(Cute.oak, Qt.alpha(Cute.shade, 0.62))
            onDeepChanged: requestPaint()
            onRimChanged: requestPaint()
            onWidthChanged: requestPaint()
            onPaint: {
                let g = getContext("2d"), W = width; g.clearRect(0, 0, W, height);
                g.fillStyle = String(deep); g.fillRect(0, 8, W, height);
                g.fillStyle = String(rim);
                for (let x = 0; x < W; x += 8) g.fillRect(x, 4, 8, [4, 8, 8, 12, 8, 4, 8, 12, 4][(x / 8) % 9]);
                g.fillRect(0, 84, W, 8);
                for (let x = 60; x < W; x += 180) { g.fillRect(x, 12, 6, 72); g.fillRect(x - 8, 12, 22, 6); }
                g.fillStyle = String(Qt.darker(rim, 1.3)); for (let x = 0; x < W; x += 16) g.fillRect(x, 84, 8, 3);
            }
        }
        Repeater {                                 // little lamps between the beams
            model: Math.max(0, Math.floor((t.width - 60) / 180))
            Item {
                required property int index
                x: 146 + index * 180; y: 16; width: 10; height: 20
                Rectangle { x: 4; width: 2; height: 6; color: Qt.darker(Cute.crust, 1.2) }
                PixSprite { y: 6; art: "lamp"; c: 2; body: (t.step >> 2) % 5 === parent.index % 5 ? Qt.lighter(Cute.butter, 1.08) : Cute.butter }
                Rectangle { x: -8; y: 0; width: 26; height: 26; color: Qt.alpha(Cute.butter, 0.10) }
            }
        }

        // ---- what he's doing, and the way to stop him
        Item {
            id: sign
            anchors.horizontalCenter: parent.horizontalCenter; y: 12
            width: Math.min(parent.width - 60, words.width + 24 + stop.width + 8); height: 26
            z: 5
            PixBox { anchors.fill: parent; radius: 6; color: Qt.tint(Cute.oak, Qt.alpha(Cute.shade, 0.10)); line: Qt.darker(Cute.crust, 1.2) }
            Text {
                id: words
                x: 12; anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, t.width - 130)
                text: t.title + (t.there ? "  done!" : t.measured ? "  " + Math.round(t.p * 100) + "%" : "") + (t.file && t.p < 1 ? "  ·  " + t.file : "") + (t.waiting ? "  ·  " + t.waiting + " more waiting" : "")
                elide: Text.ElideMiddle; textFormat: Text.PlainText; color: Cute.crust; font { family: Cute.ui; pixelSize: 14 }
            }
            Item {
                id: stop
                visible: !!t.shown && t.p < 1
                anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter } width: visible ? 22 : 0; height: 22
                Text { anchors.centerIn: parent; text: String.fromCodePoint(0xF0156); color: sm.containsMouse ? Cute.accent : Cute.crust; font { family: Cute.icons; pixelSize: 15 } }
                MouseArea { id: sm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: if (t.shown) Store.cancel(t.shown.id) }
            }
        }

        Loader {
            anchors.fill: parent
            active: t.visible
            sourceComponent: t.scene === "cart" ? cartC : t.scene === "chest" ? chestC : t.scene === "ghost" ? ghostC : t.scene === "broom" ? broomC : t.scene === "photo" ? photoC : null
        }
    }

    component Mole: PixSprite { art: "mole"; c: 3; body: Qt.tint("#8f6a82", Qt.alpha(Cute.mauve, 0.15)); accent: Cute.accent; mood: "happy"; y: 84 - height - ((t.step >> 1) % 2 ? 4 : 0) }
    readonly property var bright: [Cute.pink, Cute.mint, Cute.mauve, Cute.peach, Cute.butter]

    Component {                                    // the cart, from one folder to the other
        id: cartC
        Item {
            id: way
            FileIcon { x: 16; y: 84 - 41; kind: "folder"; c: 3; tint: Cute.peach }
            FileIcon { id: goal; x: parent.width - 66; y: 84 - 41 - (t.there && t.step % 4 < 2 ? 4 : 0); kind: "folder"; c: 3; tint: Cute.mint }
            Item {
                id: train
                x: 58 + (way.width - 58 - 66 - width - 6) * Math.max(0, Math.min(1, t.p)); y: 0
                width: 48 + 54; height: 84
                Behavior on x { NumberAnimation { duration: 420; easing.type: Easing.InOutQuad } }
                PixSprite { y: 84 - height; art: t.step % 2 ? "push1" : "push0"; c: 3; body: Qt.tint("#8f6a82", Qt.alpha(Cute.mauve, 0.15)); accent: Cute.accent }
                Repeater {                         // up to four papers in the cart
                    model: Math.min(4, t.shown ? t.shown.n || 1 : 1)
                    FileBit { required property int index; c: 2; x: 54 + index * 11; y: 84 - 44 - (index % 2) * 4 - ((t.step + index) % 3 ? 0 : 2); tint: t.bright[index % 5] }
                }
                PixSprite { x: 48; y: 84 - 30; art: "cart"; c: 3; body: Cute.oak }
                Repeater { model: 2; PixSprite { required property int index; x: 57 + index * 24; y: 84 - 15; art: t.step % 2 ? "wheel1" : "wheel0"; c: 3; body: Cute.surface2; accent: Cute.butter } }
            }
        }
    }
    Component {                                    // the treasure chest: papers hop out of it (or into it)
        id: chestC
        Item {
            id: ch
            readonly property bool packing: !!t.shown && t.shown.args[0] === "compress"
            property bool inwards: false
            Component.onCompleted: inwards = packing
            readonly property int mid: Math.round(width / 2)
            Mole { x: ch.mid - 100; look: 1 }
            PixSprite { x: ch.mid - 24; y: 84 - height - (t.step % 6 === 0 ? 2 : 0); art: "chest"; c: 4; body: Cute.peach }
            Repeater {
                model: 4
                FileBit {
                    required property int index
                    readonly property real q0: ((t.step + index * 4) % 16) / 15
                    readonly property real q: ch.inwards ? 1 - q0 : q0
                    c: 2; tint: t.bright[index]
                    x: ch.mid - 7 + q * 96 + index * 4; y: Math.round((84 - 34) - Math.sin(q * Math.PI) * 22 + q * 16)
                    Behavior on x { enabled: q0 > 0; NumberAnimation { duration: 130 } }
                    Behavior on y { enabled: q0 > 0; NumberAnimation { duration: 130 } }
                    z: q < 0.15 ? -1 : 1
                }
            }
            FileIcon { x: ch.mid + 100; y: 84 - 41; kind: "folder"; c: 3; tint: Cute.pink }
        }
    }
    Component {                                    // the Trash: friendly ghosts of old files float off
        id: ghostC
        Item {
            id: gh
            readonly property int mid: Math.round(width / 2)
            Mole { x: gh.mid - 92; look: 1 }
            PixSprite { x: gh.mid - 16; y: 84 - height + (t.step % 4 < 2 ? 0 : 1); art: "bin"; c: 3; body: Cute.mauve }
            Repeater {
                model: 3
                PixSprite {
                    required property int index
                    readonly property real q: ((t.step + index * 7) % 21) / 20
                    art: "ghost"; c: 2; body: "#fff6fa"; mood: "happy"
                    x: gh.mid + 22 + q * 130 + Math.round(Math.sin(q * 9) * 5); y: 84 - 36 - q * 24; opacity: q < 0.12 ? q * 8 : 1 - q
                    Behavior on x { enabled: q > 0; NumberAnimation { duration: 130 } }
                    Behavior on y { enabled: q > 0; NumberAnimation { duration: 130 } }
                }
            }
        }
    }
    Component {                                    // tidying: a broom, dust and papers sliding home
        id: broomC
        Item {
            id: br
            readonly property int mid: Math.round(width / 2)
            readonly property int sw: [0, 8, 16, 24, 16, 8][t.step % 6]
            Mole { x: br.mid - 110 + br.sw / 2; look: 1 }
            PixSprite { x: br.mid - 44 + br.sw; y: 84 - height; art: "broom"; c: 4; body: Cute.butter; accent: Cute.accent }
            Repeater {
                model: 5
                Rectangle { required property int index; readonly property int q: (t.step + index * 2) % 8; width: 6 - (q >> 2) * 2; height: width; color: Qt.alpha(Cute.isLight ? Cute.oak : Cute.text, 0.6 - q * 0.07); x: br.mid - 12 + q * 7 + index * 5; y: 78 - (q * (index + 2)) }
            }
            Repeater {
                model: 3
                FileBit { required property int index; readonly property real q: ((t.step + index * 5) % 15) / 14; c: 2; tint: t.bright[index + 1]; x: br.mid + 4 + q * 88; y: 84 - 18 - (q > 0.8 ? (q - 0.8) * 60 : 0); opacity: q > 0.93 ? 0 : 1
                    Behavior on x { enabled: q > 0; NumberAnimation { duration: 130 } } }
            }
            FileIcon { x: br.mid + 96; y: 84 - 41; kind: "folder"; c: 3; tint: Cute.mint }
        }
    }
    Component {                                    // photos and PDFs: the mole's little darkroom, prints pegged on a line
        id: photoC
        Item {
            id: ph
            readonly property int mid: Math.round(width / 2)
            Mole { x: ph.mid - 112; look: 1 }
            PixSprite { x: ph.mid - 46; y: 84 - height; art: "camera2"; c: 3; body: Cute.pink }
            Rectangle { visible: t.step % 12 === 0; x: ph.mid - 30; y: 38; width: 34; height: 34; color: Qt.alpha("#ffffff", 0.5) }
            Rectangle { x: ph.mid + 14; y: 44; width: 116; height: 2; color: Cute.isLight ? Cute.oak : Cute.peach }
            Repeater {
                model: 4
                Item {
                    required property int index
                    readonly property bool up: (t.step >> 2) % 6 > index || t.p >= 1
                    x: ph.mid + 18 + index * 28; y: 44 + ((t.step + index * 3) % 8 < 4 ? 0 : 2); opacity: up ? 1 : 0; width: 22; height: 26
                    Behavior on opacity { NumberAnimation { duration: 200 } }
                    Rectangle { anchors.fill: parent; color: Qt.darker(Cute.crust, 1.25) }
                    Rectangle { x: 2; y: 2; width: 18; height: 22; color: "#fff6fa" }
                    Rectangle { x: 4; y: 4; width: 14; height: 13; color: t.bright[parent.index] }
                    Rectangle { x: 8; y: 8; width: 6; height: 6; color: "#fff6fa" }
                    Rectangle { x: 9; y: -3; width: 4; height: 6; color: Cute.butter }
                }
            }
        }
    }
}
