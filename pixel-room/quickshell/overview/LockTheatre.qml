import QtQuick
import Quickshell
import Quickshell.Io
import "lockface" as L
import "lockface/LockLook.js" as Look

// super + , → lock screen: a little puppet theatre. On the stage is the real lock screen (lockface/ links to ../cutelock), only small:
// drag the clock and the friend around, everything else is in the trays below. Kept in ~/.config/cute/lock.json.
Item {
    id: t
    required property var shop
    property var look: Look.clean({})
    property string tray: "shows"
    property string zoomed: ""              // "tv" while its words are being written
    onZoomedChanged: if (zoomed === "tv") face.tvPage = 1
    readonly property bool inBox: tray === "box" || (tray === "words" && zoomed !== "tv")
    readonly property color ink: shop.ink
    height: under.y + under.height

    // ---- the choices
    readonly property string home: Quickshell.env("HOME")
    FileView { id: file; path: t.home + "/.config/cute/lock.json"; printErrors: false; watchChanges: true; atomicWrites: true
        onFileChanged: if (!later.running) reload()
        onLoaded: if (!later.running) t.look = Look.read(text()) }
    Timer { id: later; interval: 350; onTriggered: file.setText(JSON.stringify(Look.changes(t.look), null, 2) + "\n") }
    Component.onDestruction: if (later.running) file.setText(JSON.stringify(Look.changes(t.look), null, 2) + "\n")
    function put(o) { look = Look.clean(Object.assign({}, look, o)); later.restart(); }
    function set(k, v, say) { if (look[k] === v) return; put({ [k]: v }); cheer(); if (say) shop.talk(say); }
    function cheer() { crowd.hop = 1; crowdDown.restart(); }
    function toTray(id) { if (tray === id) return; tray = id; zoomed = ""; Cute.sfx("tick"); }

    readonly property var shows: [
        { name: "the usual", say: "a classic!", pal: { who: "bunny" }, o: {} },
        { name: "snow day", say: "brr! wear a scarf.", pal: { who: "cat", wear: "santa", whoColour: "milk" }, o: { falls: "snow", clockStyle: "cards", clockColour: "sky", clockSize: 1.5, who: "cat", wear: "santa", whoColour: "milk", whoSize: 1.5, box: "sky", paper: "milk", letters: "sparkle", enter: "blocks" } },
        { name: "sleepover", say: "shhh... good night.", pal: { who: "ham", wear: "nightcap", whoColour: "peach" }, o: { falls: "stars", dim: 35, clockStyle: "neon", clockColour: "lilac", clockSize: 1.5, who: "ham", wear: "nightcap", whoColour: "peach", whoSize: 1.5, box: "lilac", letters: "moon", enter: "iris" } },
        { name: "tea party", say: "one lump or two?", pal: { who: "axo", wear: "flower", whoColour: "pink" }, o: { falls: "petals", clockColour: "pink", clockStyle: "shadow", clockSize: 1.5, who: "axo", wear: "flower", whoSize: 1.5, paper: "milk", letters: "flower", enter: "curtain" } },
        { name: "royal ball", say: "your majesty!", pal: { who: "piggy", wear: "crown" }, o: { falls: "hearts", clockColour: "butter", clockStyle: "cards", clockSize: 1.5, who: "piggy", wear: "crown", whoSize: 1.5, box: "butter", letters: "coin", enter: "curtain" } },
        { name: "witch night", say: "hehehe...", pal: { who: "owl", wear: "witch", whoColour: "lilac" }, o: { falls: "fireflies", dim: 45, clockStyle: "neon", clockColour: "mint", clockSize: 2, who: "owl", wear: "witch", whoColour: "lilac", whoSize: 1.5, box: "mint", paper: "glass", letters: "sparkle", enter: "fade" } }
    ]
    function dress(o) {                     // a whole new look: the picture, ur words and the 24 h choice stay
        let keep = {}; for (let k of ["pic", "name", "hi", "no", "yay", "tv1", "tv2", "tv3", "clock24", "song", "tv"]) keep[k] = look[k];
        behind.go(() => put(Object.assign({}, Look.clean({}), keep, o)));
    }
    function dice() {
        let o = {}, any = l => l[Math.floor(Math.random() * l.length)];
        for (let k of ["falls", "clockStyle", "clockColour", "wear", "whoColour", "box", "paper", "letters", "enter"]) o[k] = any(Look.spec[k]);
        o.who = any(Look.spec.who.slice(0, -1)); o.clockSize = any([1, 1.5, 1.5, 2]); o.whoSize = any([1, 1.5, 1.5, 2]); o.whoX = Math.round(60 + Math.random() * 280); o.dim = any([0, 0, 0, 25, 40]);
        dress(o); shop.talk(any(["ta-da!", "ooh, I like this one!", "hmm, bold choice.", "encore!", "who did this?!"]));
    }

    // ---- pictures to pick from
    property var pics: []
    readonly property string nowPic: look.pic || firstPic
    property string firstPic: ""
    readonly property string nowThumb: { let p = pics.find(x => x.path === nowPic); return p ? p.thumb : ""; }
    Process { id: lister; running: true
        command: ["bash", "-c", "p=$(~/.local/bin/cute-lock pic); echo \"now\t$p\"; ~/.local/bin/cute-wall list; ~/.local/bin/cute-lock thumb \"$p\""]
        stdout: StdioCollector { onStreamFinished: {
            let l = [];
            for (let r of text.split("\n")) { let x = r.split("\t"); if (x[0] === "now") t.firstPic = x[1]; else if (x[0] && x[1] && !l.some(p => p.path === x[0])) l.push({ path: x[0], thumb: x[1] }); }
            t.pics = l;
        } } }
    Process { id: chooser; command: ["zenity", "--file-selection", "--title=a picture for the lock screen", "--file-filter=pictures and videos | *.png *.jpg *.jpeg *.webp *.gif *.mp4 *.webm *.mkv *.mov"]
        stdout: StdioCollector { onStreamFinished: { let f = text.trim(); if (f) t.usePic(f); } } }
    function usePic(f) { if (f === nowPic) return; shop.talk("changing the scenery..."); behind.go(() => { put({ pic: f }); if (!pics.some(p => p.path === f)) lister.running = true; }); later.interval = 350; relist.restart(); }
    Timer { id: relist; interval: 900; onTriggered: { lister.running = false; lister.running = true; } }

    // ---- the stage
    readonly property real sw: shop.screen ? shop.screen.width : 1440
    readonly property real sh: shop.screen ? shop.screen.height : 900
    readonly property int vw: Math.round(Math.min(400, 225 * sw / sh))
    readonly property int vh: Math.round(vw * sh / sw)
    Item {
        id: stage
        width: t.vw + 48; height: t.vh + 44
        PixBox { anchors.fill: parent; radius: 8; u: 4; color: Qt.darker(t.shop.wood, 1.25); line: t.ink }
        Item {
            id: view
            x: 24; y: 22; width: t.vw; height: t.vh; clip: true
            Item {                          // the camera: walks up to the box or the TV while you work on them
                id: cam
                readonly property real zoom: t.zoomed === "tv" ? 3.4 : t.inBox ? 1.7 : 1
                readonly property real atX: t.zoomed === "tv" ? 0.5 + (308 - 200) * face.u / t.sw : 0.5
                readonly property real atY: t.zoomed === "tv" ? 0.5 + (87 - 112.5) * face.u / t.sh : t.look.place === "top" ? 0.2 : t.look.place === "middle" ? 0.48 : 0.86
                width: t.sw; height: t.sh; transformOrigin: Item.TopLeft
                property real z_: zoom
                property real x_: Math.max(1 - z_, Math.min(0, 0.5 - atX * z_))
                property real y_: Math.max(1 - z_, Math.min(0, 0.5 - atY * z_))
                Behavior on z_ { NumberAnimation { duration: 320; easing.type: Easing.InOutCubic } }
                Behavior on x_ { NumberAnimation { duration: 320; easing.type: Easing.InOutCubic } }
                Behavior on y_ { NumberAnimation { duration: 320; easing.type: Easing.InOutCubic } }
                scale: t.vw / t.sw * z_; x: x_ * t.vw; y: y_ * t.vh
                Rectangle { anchors.fill: parent; color: "#36202a" }
                Image { anchors.fill: parent; source: t.nowThumb ? "file://" + t.nowThumb : ""; fillMode: Image.PreserveAspectCrop; asynchronous: true; smooth: true }
                L.CuteLock { id: face; screenRoot: pretend; moving: t.dragging }
            }
            QtObject { id: ui_; property bool failed: false; property bool authenticating: false; property bool lockedOut: false; property string fpState: "" }
            QtObject { id: facts; property int batCap: 80; property string batPercent: "80%"; property bool isCharging: true; property bool fingerprintAvailable: false }
            QtObject { id: song_; property string trackTitle: "la la la"; property string trackArtist: ""; property bool isPlaying: true; property bool canTogglePlaying: false }
            TextInput { id: letters; visible: false; text: "pinxie" }
            QtObject {
                id: pretend
                readonly property var lockUI: ui_
                readonly property var root: facts
                readonly property var look: t.look
                readonly property var field: letters
                readonly property bool asleep: !t.shop.open
                readonly property string stage: t.zoomed || "stage"      // (only here: no caps lock light, and the TV holds still while u write on it)
                readonly property bool inputActive: t.inBox
                readonly property string backgroundPath: t.nowPic
                property bool isUnlocking: false
                readonly property bool isPlayingIntro: false
                property real centerReveal: inputActive ? 1 : 0
                Behavior on centerReveal { NumberAnimation { duration: 200 } }
                readonly property real foldScaleY: 1
                readonly property string currentUser: Quickshell.env("USER")
                readonly property string faceIconPath: Cute.avatar ? "file://" + Cute.avatar : ""
                readonly property var player: song_
                readonly property bool isMediaActive: t.tray === "extras"
                function restoreFocus() {}
            }
            Timer { running: ui_.failed; interval: 1700; onTriggered: { ui_.failed = false; letters.text = "pinxie"; } }
            Timer { running: pretend.isUnlocking; interval: 1700; onTriggered: pretend.isUnlocking = false }

            ShaderEffect {                  // the way in, shown with ur wallpaper as the desktop
                id: wipe
                anchors.fill: parent
                visible: t_ < 1
                property real t_: 1
                property variant shot: deskPic
                property real t: t_
                property real cols: 60
                property real rim: 2 / height
                property color rimCol: "#f7a8cb"
                property real mode: Math.max(0, Look.spec.enter.indexOf(t.look.enter))
                property real aspect: width / height
                fragmentShader: Qt.resolvedUrl("lockface/melt.frag.qsb")
                Image { id: deskPic; anchors.fill: parent; visible: false; source: "file://" + t.home + "/.cache/cute/wallpaper/current_wallpaper.png"; sourceSize: Qt.size(800, 450); fillMode: Image.PreserveAspectCrop; asynchronous: true }
                SequentialAnimation { id: wipeGo; PropertyAction { target: wipe; property: "t_"; value: 0 } PauseAnimation { duration: 260 } NumberAnimation { target: wipe; property: "t_"; to: 1; duration: 1100 } }
            }
        }

        // grab the clock or the friend: they hang on puppet strings while u hold them
        component Puppet: MouseArea {
            id: pp
            property string what
            property real cx                // its middle, in art pixels
            property real cy
            property real aw
            property real ah
            readonly property real k: face.u * t.vw / t.sw       // stage pixels per art pixel
            readonly property bool held: pressed && moved
            property bool moved: false
            property point from: Qt.point(0, 0)
            property point was: Qt.point(0, 0)
            visible: !t.inBox && t.zoomed === ""
            width: Math.max(24, aw * k + 8); height: Math.max(24, ah * k + 8)
            x: view.x + t.vw / 2 + (cx - 200) * k - width / 2; y: view.y + t.vh / 2 + (cy - 112.5) * k - height / 2
            hoverEnabled: true; cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor; preventStealing: true
            signal carried(real ax, real ay)
            signal grabbed()
            onPressed: e => { from = mapToItem(stage, e.x, e.y); was = Qt.point(cx, cy); moved = false; grabbed(); }
            onPositionChanged: e => { if (!pressed) return; let p = mapToItem(stage, e.x, e.y), dx = (p.x - from.x) / k, dy = (p.y - from.y) / k; if (!moved && Math.abs(dx) + Math.abs(dy) < 3) return; if (!moved) Cute.sfx("hop"); moved = true; carried(was.x + dx, was.y + dy); }
            onReleased: if (moved) { Cute.sfx("plop"); t.cheer(); }
            Repeater { model: pp.containsMouse || pp.held ? [0.22, 0.78] : []
                Rectangle { required property real modelData; x: Math.round(pp.width * modelData); y: view.y - pp.y; width: 1; height: Math.max(0, pp.y - view.y + 4); color: "#fff6c0"; opacity: 0.8 } }
            Repeater { model: pp.containsMouse || pp.held ? [[0, 0], [1, 0], [0, 1], [1, 1]] : []      // corners
                Item { required property var modelData; x: modelData[0] * (pp.width - 8); y: modelData[1] * (pp.height - 8)
                    Rectangle { y: parent.modelData[1] * 6; width: 8; height: 2; color: "#fff6c0" } Rectangle { x: parent.modelData[0] * 6; width: 2; height: 8; color: "#fff6c0" } } }
        }
        readonly property bool held: clockPup.held || palPup.held
        Puppet {
            id: palPup
            enabled: t.look.who !== "nobody"
            cx: 200 + (face.friendItem.x + face.friendItem.width / 2 - t.sw / 2 / fs) * fs / face.u; readonly property real fs: t.sh / 900
            aw: face.friendItem.width * fs / face.u; ah: face.friendItem.height * fs / face.u; cy: 112.5 + (t.sh / 2 - 34 * fs) / face.u - ah / 2
            onGrabbed: t.toTray("friend")
            onCarried: ax => { let v = Math.max(30, Math.min(370, Math.round(ax))); if (Math.abs(v - 200) < 6) v = 200; if (v === 200 && t.look.whoX !== 200) Cute.sfx("tick"); t.put({ whoX: v }); }
        }
        Puppet {
            id: clockPup
            enabled: t.look.clock
            cx: face.clockItem.x; cy: face.clockItem.y; aw: face.clockItem.wide; ah: face.clockItem.high
            onGrabbed: t.toTray("clock")
            onCarried: (ax, ay) => {
                let X = Math.round(ax), Y = Math.round(ay), star = Look.isKirby(t.nowPic) && Math.abs(X - 126) < 6 && Math.abs(Y - 68) < 6;
                if (star) { X = 126; Y = 68; } else if (Math.abs(X - 200) < 5) X = 200;
                if ((star || X === 200) && t.look.clockX !== X) Cute.sfx("tick");
                t.put({ clockX: X, clockY: Y });
            }
        }

        // curtains: they close while the scenery changes
        Item {
            id: behind
            property real shut: 0
            property var then_: null
            function go(f) { then_ = f; Cute.sfx("iris"); pull.restart(); }
            SequentialAnimation { id: pull
                NumberAnimation { target: behind; property: "shut"; to: 1; duration: 300; easing.type: Easing.InOutQuad }
                ScriptAction { script: { let f = behind.then_; behind.then_ = null; if (f) f(); } }
                PauseAnimation { duration: 180 }
                ScriptAction { script: { Cute.sfx("irisup"); t.cheer(); } }
                NumberAnimation { target: behind; property: "shut"; to: 0; duration: 420; easing.type: Easing.OutCubic } }
        }
        Repeater { model: 2
            Item { id: cur; required property int index
                readonly property real w: 22 + Math.round(behind.shut * (t.vw / 2 + 2) / 4) * 4
                x: index ? stage.width - w - 4 : 4; y: 8; width: w; height: stage.height - 24; clip: true
                Repeater { model: 28
                    Rectangle { required property int index; readonly property real fold: cur.w / 28; readonly property int shade: index % 4
                        x: Math.floor(index * fold); width: Math.ceil(fold); height: parent.height
                        color: ["#e2688f", "#cf5480", "#b8446f", "#cf5480"][shade] } }
                Rectangle { y: parent.height - 8; width: parent.width; height: 4; color: "#ffe08a" }
            } }
        Row { x: 4; y: 4; Repeater { model: Math.ceil((stage.width - 8) / 24)       // the frill on top
            Item { required property int index; width: Math.min(24, stage.width - 8 - index * 24); height: 22; clip: true
                Rectangle { width: 24; height: 12; color: parent.index % 2 ? "#e2688f" : "#f08cad" } Rectangle { x: 4; y: 12; width: 16; height: 4; color: parent.index % 2 ? "#e2688f" : "#f08cad" } Rectangle { x: 8; y: 16; width: 8; height: 2; color: "#ffe08a" } } } }
        // the edge of the stage, with lights that take turns, and the audience
        Rectangle { x: 4; y: stage.height - 20; width: stage.width - 8; height: 16; color: t.shop.wood }
        Rectangle { x: 4; y: stage.height - 20; width: stage.width - 8; height: 3; color: Qt.lighter(t.shop.wood, 1.3) }
        Repeater { model: 9
            Rectangle { required property int index; x: 28 + index * (stage.width - 64) / 8; y: stage.height - 14; width: 8; height: 6; color: (index + t.shop.beat) % 3 ? Qt.darker("#ffe08a", 1.5) : "#fff3b0" } }
        Item {
            id: crowd
            property real hop: 0
            NumberAnimation { id: crowdDown; target: crowd; property: "hop"; from: 1; to: 0; duration: 420; easing.type: Easing.OutBounce }
            Repeater { model: [["topcat", 0.13], ["topbunny", 0.3], ["topfrog", 0.52], ["topghost", 0.7], ["topcat", 0.87]]
                PixSprite { required property var modelData; required property int index
                    art: modelData[0]; c: 2; body: Qt.darker(t.shop.wood, 2.2); accent: body
                    x: Math.round(stage.width * modelData[1]); y: stage.height + 2 - height - Math.round(crowd.hop * (6 + index % 3 * 4) / 2) * 2 } }
        }
    }
    readonly property bool dragging: stage.held

    // ---- next to the stage: which tray is open, and the big button
    readonly property var trays: [["shows", "ready made", "love"], ["scene", "scene", "window"], ["clock", "clock", "sun"], ["friend", "friend", "topbunny"], ["box", "password", "letter"], ["words", "words", "pencil"], ["extras", "extras", "note"]]
    Item {
        id: side
        x: stage.width + 14; width: t.width - x; height: stage.height
        Grid {
            columns: 2; spacing: 6
            Repeater { model: t.trays.concat([["dice", "surprise me", "sparkle"]])
                Item { id: tb; required property var modelData; readonly property bool on: t.tray === modelData[0]
                    width: Math.floor((side.width - 6) / 2); height: 40
                    transform: Hop { press: tbm.pressed; high: 3 }
                    PixBox { anchors.fill: parent; radius: 7; u: 4; color: tb.on ? Cute.pink : tb.modelData[0] === "dice" ? Qt.alpha(Cute.butter, tbm.containsMouse ? 0.9 : 0.55) : tbm.containsMouse ? t.shop.well(0.2) : t.shop.well(0.1); line: tb.on ? t.ink : "transparent" }
                    Item { x: 10; width: 20; height: parent.height; PixSprite { anchors.centerIn: parent; art: tb.modelData[2]; c: art === "sun" ? 1 : 2; body: tb.on ? t.ink : Cute.accent; accent: body } }
                    Text { x: 38; width: parent.width - 42; anchors.verticalCenter: parent.verticalCenter; text: tb.modelData[1]; elide: Text.ElideRight; color: t.ink; font { family: t.shop.theme.font; pixelSize: 13 } }
                    MouseArea { id: tbm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: if (tb.modelData[0] === "dice") t.dice(); else t.toTray(tb.modelData[0]) } } }
        }
        Item {                              // a ticket: the whole show, full screen, nothing gets locked
            y: 192; width: parent.width; height: side.height - y
            transform: Hop { press: trm.pressed; high: 5 }
            PixBox { anchors.fill: parent; radius: 10; u: 4; color: trm.containsMouse ? Qt.lighter(Cute.butter, 1.06) : Cute.butter; line: t.ink }
            Repeater { model: 2; Rectangle { required property int index; x: index ? parent.width - 8 : 0; y: parent.height / 2 - 6; width: 8; height: 12; color: t.shop.paper } }
            Repeater { model: 5; Rectangle { required property int index; x: 62; y: 12 + index * (parent.height - 24) / 5; width: 2; height: 5; color: Qt.alpha("#4a2436", 0.4) } }
            PixSprite { x: 22; anchors.verticalCenter: parent.verticalCenter; art: "bigstar"; c: 3; body: "#4a2436"; accent: "#e2688f" }
            Column { x: 78; anchors.verticalCenter: parent.verticalCenter; spacing: 3
                Text { text: "try it"; color: "#4a2436"; font { family: t.shop.theme.font; pixelSize: 21 } }
                Text { text: "admit one, nothing gets locked"; width: side.width - 90; wrapMode: Text.Wrap; color: Qt.alpha("#4a2436", 0.7); font { family: t.shop.theme.font; pixelSize: 11 } } }
            MouseArea { id: trm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                onClicked: { if (later.running) { later.stop(); file.setText(JSON.stringify(Look.changes(t.look), null, 2) + "\n"); } Cute.sfx("ok"); trying.restart(); } }
            Timer { id: trying; interval: 200; onTriggered: t.shop.run("~/.local/bin/cute-lock try") }
        }
    }

    // ---- the trays
    component Say: Text { width: 84; height: 30; verticalAlignment: Text.AlignVCenter; color: t.ink; font { family: t.shop.theme.font; pixelSize: 13 } }
    component Btn: Item {
        id: bt
        property string text
        property bool on: false
        signal hit()
        width: Math.max(40, btt.implicitWidth + 20); height: 30
        transform: Hop { press: btm.pressed; high: 3 }
        PixBox { anchors.fill: parent; radius: 7; u: 4; color: bt.on ? Cute.pink : btm.containsMouse ? t.shop.well(0.18) : t.shop.well(0.1); line: bt.on ? t.ink : "transparent" }
        Text { id: btt; anchors.centerIn: parent; text: bt.text; color: t.ink; font { family: t.shop.theme.font; pixelSize: 13 } }
        MouseArea { id: btm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { if (!bt.on) Cute.sfx("tick"); bt.hit(); } }
    }
    component Pick: Row {                   // a word and its choices
        id: pk
        property string name
        property string key
        property var names: ({})
        property bool tight: false          // second on its row: the word takes only its own room
        spacing: 6
        Say { text: pk.name; width: pk.tight ? implicitWidth + 4 : 84 }
        Repeater { model: Look.spec[pk.key]; Btn { required property var modelData; text: pk.names[modelData] ?? String(modelData); on: t.look[pk.key] === modelData; onHit: t.set(pk.key, modelData) } }
    }
    component YesNo: Row {
        id: yn
        property string name
        property string key
        spacing: 8
        Item { id: sw_; readonly property bool on: t.look[yn.key]; width: 50; height: 30
            PixBox { anchors.fill: parent; radius: 8; u: 4; color: sw_.on ? "#a3e6da" : t.shop.well(0.18) }
            PixBox { x: sw_.on ? 26 : 4; y: 4; width: 20; height: 22; radius: 6; u: 4; color: sw_.on ? "#4a2436" : "#fff6fa"; Behavior on x { NumberAnimation { duration: 120 } } }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { Cute.sfx(sw_.on ? "off" : "on"); t.set(yn.key, !sw_.on); } } }
        Text { height: 30; verticalAlignment: Text.AlignVCenter; text: yn.name; color: t.ink; font { family: t.shop.theme.font; pixelSize: 13 } }
    }
    component Paints: Row {                 // pots of colour
        id: pt
        property string name: "colour"
        property string key
        spacing: 6
        Say { text: pt.name }
        Repeater { model: Look.spec[pt.key]
            Item { id: pot; required property string modelData; readonly property bool on: t.look[pt.key] === modelData; width: 30; height: 30
                transform: Hop { press: pom.pressed; high: 3 }
                PixBox { anchors.fill: parent; radius: 8; u: 4; color: Look.tint(pot.modelData, L.Cute); line: pot.on ? t.ink : Qt.alpha(t.ink, pom.containsMouse ? 0.5 : 0.15) }
                Rectangle { x: 8; y: 8; width: 6; height: 4; color: Qt.alpha("#ffffff", 0.75) }
                Rectangle { visible: pot.on; anchors.centerIn: parent; width: 8; height: 8; color: t.ink }
                MouseArea { id: pom; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { if (!pot.on) Cute.sfx("tick"); t.set(pt.key, pot.modelData); } } } }
    }
    component Card: Item {                  // a picture to click
        id: cd
        property bool on: false
        readonly property alias hovered: cdm.containsMouse
        default property alias inside: ins.data
        signal hit()
        transform: Hop { press: cdm.pressed; high: 3 }
        PixBox { anchors.fill: parent; radius: 7; u: 4; color: cd.on ? Qt.alpha(Cute.pink, 0.75) : cdm.containsMouse ? t.shop.well(0.18) : t.shop.well(0.08); line: cd.on ? t.ink : "transparent" }
        Item { id: ins; anchors.fill: parent }
        MouseArea { id: cdm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { if (!cd.on) Cute.sfx("tick"); cd.hit(); } }
    }
    component Line_: Item {                 // a line of my own words; empty = the usual one (shown faintly)
        id: ln
        property string key
        property string name
        property string usual
        property bool loud: false           // the TV only knows capitals
        signal busy()
        width: 332; height: 34
        Text { width: 76; height: 34; verticalAlignment: Text.AlignVCenter; text: ln.name; color: t.ink; font { family: t.shop.theme.font; pixelSize: 13 } }
        PixBox { x: ln.name ? 80 : 0; width: parent.width - x; height: 34; radius: 7; u: 4; color: "#fff6fa"; line: wi.activeFocus ? Cute.accent : Qt.alpha("#4a2436", 0.25) }
        TextInput { id: wi; x: (ln.name ? 80 : 0) + 10; width: parent.width - x - 10; height: 34; verticalAlignment: TextInput.AlignVCenter; clip: true; maximumLength: Look.spec[ln.key].w
            text: t.look[ln.key]; color: "#4a2436"; selectionColor: Cute.pink; font { family: t.shop.theme.font; pixelSize: 14; capitalization: ln.loud ? Font.AllUppercase : Font.MixedCase }
            onTextEdited: { t.put({ [ln.key]: text }); ln.busy(); }
            onActiveFocusChanged: { t.shop.typing = activeFocus; if (activeFocus) { ln.busy(); } }
            Keys.onPressed: e => { if (e.key === Qt.Key_Escape || e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { t.shop.letGo(); e.accepted = true; } }
            Text { visible: !wi.text; height: 34; verticalAlignment: Text.AlignVCenter; text: ln.usual; color: Qt.alpha("#4a2436", 0.4); font { family: t.shop.theme.font; pixelSize: 14 } } }
    }

    Item {
        id: under
        y: stage.height + 14; width: t.width; height: 186
        property real slide: 0
        Connections { target: t; function onTrayChanged() { slideIn.restart(); } }
        NumberAnimation { id: slideIn; target: under; property: "slide"; from: 1; to: 0; duration: 220; easing.type: Easing.OutCubic }
        Loader {
            width: parent.width; y: Math.max(0, Math.round((under.height - (item ? item.height : 0)) / 2)) + Math.round(under.slide * 6) * 4; opacity: 1 - under.slide
            sourceComponent: ({ shows: showsTray, scene: sceneTray, clock: clockTray, friend: friendTray, box: boxTray, words: wordsTray, extras: extrasTray })[t.tray]
        }
    }
    Component { id: showsTray
        Row { spacing: 8
            Repeater { model: t.shows
                Item { id: sh_; required property var modelData; required property int index
                    width: (t.width - 40) / 6; height: 176
                    transform: Hop { press: shm.pressed; high: 5 }
                    readonly property color wash: ["#ffc3da", "#cfeaff", "#d9cbff", "#ffe0d0", "#ffeeb8", "#c9b8ee"][index]
                    PixBox { anchors.fill: parent; radius: 9; u: 4; color: sh_.wash; line: shm.containsMouse ? t.ink : Qt.alpha("#4a2436", 0.3) }
                    L.LockFalls { anchors { fill: parent; margins: 8; bottomMargin: 40 } u: 2; kind: sh_.modelData.o.falls || "none"; on: t.shop.open && shm.containsMouse; opacity: 0.9 }
                    Rectangle { x: 10; y: 128; width: parent.width - 20; height: 4; color: Qt.alpha("#4a2436", 0.25) }
                    L.LockPal { look: Look.clean(sh_.modelData.pal); c: 3; alive: t.shop.open; up: shm.containsMouse && t.shop.beat % 2; mood: shm.containsMouse ? "happy" : "awake"
                        x: Math.round((sh_.width - width) / 2); y: 128 - height - (shm.containsMouse && t.shop.beat % 2 ? 8 : 0) }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; y: 142; text: sh_.modelData.name; color: "#4a2436"; font { family: t.shop.theme.font; pixelSize: 14 } }
                    MouseArea { id: shm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { t.dress(sh_.modelData.o); t.shop.talk(sh_.modelData.say); } } } } } }
    Component { id: sceneTray
        Column { spacing: 10
            Item { id: shelf; width: t.width; height: 84
                readonly property real most: Math.max(0, reel.contentWidth - reel.width)
                function roll(d) { let x = Math.max(0, Math.min(most, (slide.running ? slide.to : reel.contentX) + d)); if (x === reel.contentX) return; slide.to = x; slide.restart(); Cute.sfx("tick", 0.6); }
                function toPick() { let i = t.pics.findIndex(a => a.path === t.nowPic); if (i > 0) reel.contentX = Math.max(0, Math.min(most, i * 144 + 68 - reel.width / 2)); }
                Component.onCompleted: Qt.callLater(toPick)
                NumberAnimation { id: slide; target: reel; property: "contentX"; duration: 220; easing.type: Easing.OutCubic }
                WheelHandler { acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad; property real sum: 0       // (on the shelf, not in the Flickable: in there the wheel went to the page)
                    onWheel: e => { sum += e.angleDelta.y || e.angleDelta.x; if (Math.abs(sum) >= 60) { shelf.roll(sum > 0 ? -144 : 144); sum = 0; } } }
            Flickable { id: reel; anchors.fill: parent; contentWidth: strip.width; clip: true; boundsBehavior: Flickable.StopAtBounds; flickableDirection: Flickable.HorizontalFlick; onMovementStarted: slide.stop()
                Row { id: strip; spacing: 8
                    Repeater { model: t.pics
                        Card { required property var modelData; width: 136; height: 84; on: t.nowPic === modelData.path; onHit: t.usePic(modelData.path)
                            Image { anchors { fill: parent; margins: 6 } source: "file://" + parent.parent.modelData.thumb; sourceSize: Qt.size(272, 160); fillMode: Image.PreserveAspectCrop; asynchronous: true } } }
                    Card { width: 136; height: 84; onHit: { t.shop.talk("which one?"); chooser.running = true; }
                        PixSprite { anchors.horizontalCenter: parent.horizontalCenter; y: 16; art: "camera"; c: 3; body: Cute.accent; accent: Cute.butter }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; y: 52; text: "my own"; color: t.ink; font { family: t.shop.theme.font; pixelSize: 13 } } } } }
                Repeater { model: [-1, 1]       // more pictures that way
                    Item { id: ar; required property int modelData; visible: modelData < 0 ? reel.contentX > 1 : reel.contentX < shelf.most - 1; width: 30; height: 48; x: modelData < 0 ? 4 : shelf.width - 34; y: 18; transform: Hop { press: arm.pressed }
                        PixBox { anchors.fill: parent; radius: 8; u: 4; color: arm.containsMouse ? "#fff6fa" : Cute.pink; line: "#4a2436" }
                        Repeater { model: 5; Rectangle { required property int index; width: 4; height: 4; color: "#4a2436"; x: 15 - 2 + ar.modelData * (4 - Math.abs(index - 2) * 4); y: 14 + index * 4 } }
                        MouseArea { id: arm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: shelf.roll(ar.modelData * 432) } } } }
            Row { spacing: 6
                Say { text: "in the air" }
                Repeater { model: Look.spec.falls; Btn { required property string modelData; text: modelData === "none" ? "nothing" : modelData; on: t.look.falls === modelData; width: implicitWidth_; readonly property real implicitWidth_: fw.implicitWidth + 14; Text { id: fw; visible: false; text: parent.text; font { family: t.shop.theme.font; pixelSize: 13 } } onHit: t.set("falls", modelData) } } }
            Row { spacing: 6
                Say { text: "lights" }
                Repeater { model: [[0, "on"], [25, "low"], [45, "lower"], [60, "almost out"]]; Btn { required property var modelData; text: modelData[1]; on: t.look.dim === modelData[0] || (modelData[0] === 45 && t.look.dim > 25 && t.look.dim < 60) || (modelData[0] === 25 && t.look.dim > 0 && t.look.dim < 25); onHit: t.set("dim", modelData[0]) } } } } }
    Component { id: clockTray
        Column { spacing: 10
            Row { spacing: 8
                Repeater { model: Look.spec.clockStyle
                    Card { id: sc; required property string modelData; width: 112; height: 60; on: t.look.clock && t.look.clockStyle === modelData; onHit: t.put({ clock: true, clockStyle: modelData })
                        Rectangle { anchors { fill: parent; margins: 8 } color: "#46356e" }
                        L.LockClock { x: 56; y: 37; scale: 1.5; u: 3; look: Look.clean({ clockStyle: sc.modelData, clockColour: t.look.clockColour, clockDate: false, clock24: true }) } } }
                Card { width: 88; height: 60; on: !t.look.clock; onHit: t.set("clock", false, "no clock? time to relax.")
                    Text { anchors.centerIn: parent; text: "no clock"; color: t.ink; font { family: t.shop.theme.font; pixelSize: 13 } } } 
                Btn { anchors.verticalCenter: parent.verticalCenter; visible: t.look.clockX !== 126 || t.look.clockY !== 68; text: "put it back"; onHit: { t.put({ clockX: 126, clockY: 68 }); Cute.sfx("plop"); } } }
            Paints { key: "clockColour" }
            Row { spacing: 20
                Pick { name: "size"; key: "clockSize"; names: ({ 1: "small", 1.5: "medium", 2: "big", 3: "huge" }) }
                YesNo { name: "date"; key: "clockDate" } YesNo { name: "24 hours"; key: "clock24" } } } }
    Component { id: friendTray
        Column { spacing: 8
            Row { spacing: 4
                Repeater { model: Look.spec.who
                    Card { id: wc; required property string modelData; width: Math.floor((t.width - 48) / 13); height: 52; on: t.look.who === modelData; onHit: t.set("who", modelData, modelData === "nobody" ? "a solo act..." : "hi, " + modelData + "!")
                        L.LockPal { visible: wc.modelData !== "nobody"; look: Look.clean({ who: wc.modelData, whoColour: t.look.whoColour }); c: 2; x: Math.round((wc.width - width) / 2); y: 47 - height }
                        PixSprite { visible: wc.modelData === "nobody"; anchors.centerIn: parent; art: "cross"; c: 3; body: Qt.alpha(t.ink, 0.5); accent: body } } } }
            Row { spacing: 4
                Repeater { model: t.look.who === "nobody" ? [] : Look.spec.wear
                    Card { id: hc; required property string modelData; width: Math.floor((t.width - 36) / 10); height: 66; on: t.look.wear === modelData; onHit: t.set("wear", modelData)
                        L.LockPal { look: Look.clean({ who: t.look.who, whoColour: t.look.whoColour, wear: hc.modelData }); c: 2; x: Math.round((hc.width - width) / 2); y: 61 - height } } } }
            Row { visible: t.look.who !== "nobody"; spacing: 20
                Paints { key: "whoColour" }
                Pick { tight: true; name: "size"; key: "whoSize"; names: ({ 1: "small", 1.5: "medium", 2: "big" }) } } } }
    Component { id: boxTray
        Column { spacing: 12
            Paints { key: "box" }
            Row { spacing: 20
                Pick { name: "paper"; key: "paper"; names: ({ dark: "candy" }) }
                Pick { tight: true; name: "it sits at"; key: "place"; names: ({ bottom: "the bottom", middle: "the middle", top: "the top" }) } }
            Row { spacing: 6
                Say { text: "ur letters"; height: 52 }
                Repeater { model: Look.spec.letters
                    Card { id: lc; required property string modelData; width: 76; height: 52; on: t.look.letters === modelData; onHit: { t.set("letters", modelData, modelData === "secret" ? "one heart that beats, so nobody can count ur letters." : ""); letters.text = ""; again.restart(); }
                        Row { anchors.centerIn: parent; spacing: 4
                            Repeater { model: lc.modelData === "secret" ? 0 : 2; PixSprite { required property int index; art: lc.modelData === "sparkle" ? "bigstar" : lc.modelData; c: lc.modelData === "sparkle" ? 2 : 3; body: index ? Cute.pink : Cute.accent; accent: body } }
                            Text { visible: lc.modelData === "secret"; text: "secret"; color: t.ink; font { family: t.shop.theme.font; pixelSize: 13 } } } } } } } }
    Timer { id: again; interval: 90; repeat: true; onTriggered: { letters.text = "pinxie".slice(0, letters.text.length + 1); if (letters.text.length >= 6) stop(); } }      // types a pretend word
    Component { id: wordsTray
        Column { spacing: 10
            Grid { columns: 2; columnSpacing: 12; rowSpacing: 10
                Line_ { key: "name"; name: "name tag"; usual: Quickshell.env("USER"); onBusy: t.zoomed = "" }
                Line_ { key: "hi"; name: "hello"; usual: "welcome back!"; onBusy: t.zoomed = "" }
                Line_ { key: "no"; name: "not it"; usual: "try again?"; onBusy: { t.zoomed = ""; if (!ui_.failed) { letters.text = "pinxie"; ui_.failed = true; } } }
                Line_ { key: "yay"; name: "it's u"; usual: "yay, it's you!"; onBusy: { t.zoomed = ""; pretend.isUnlocking = true; } } }
            Row { spacing: 8; visible: Look.isKirby(t.nowPic)
                Text { width: 72; height: 34; verticalAlignment: Text.AlignVCenter; text: "on the TV"; color: t.ink; font { family: t.shop.theme.font; pixelSize: 13 } }
                Repeater { model: [["tv1", "PRESS"], ["tv2", "ANY"], ["tv3", "KEY"]]; Line_ { required property var modelData; width: 110; key: modelData[0]; usual: modelData[1]; loud: true; onBusy: t.zoomed = "tv" } } } } }
    Component { id: extrasTray
        Column { spacing: 14
            Row { spacing: 8
                Repeater { model: Look.spec.enter
                    Card { id: ec; required property string modelData; required property int index; width: (t.width - 32) / 5; height: 116; on: t.look.enter === modelData; onHit: { t.set("enter", modelData); wipeGo.restart(); }
                        Rectangle { x: 10; y: 10; width: parent.width - 20; height: 72; color: "#36202a"
                            PixSprite { anchors.centerIn: parent; art: "bigstar"; c: 3; body: Cute.pink; accent: Cute.accent }
                            ShaderEffect {      // the desktop on its way out, stopped halfway; it plays when u point at it
                                id: mini
                                anchors.fill: parent
                                property variant shot: deskPic
                                property real t: 0.5
                                property real cols: 30
                                property real rim: 2 / height
                                property color rimCol: "#f7a8cb"
                                property real mode: ec.index
                                property real aspect: width / height
                                fragmentShader: Qt.resolvedUrl("lockface/melt.frag.qsb")
                                SequentialAnimation { running: ec.hovered; loops: Animation.Infinite; onRunningChanged: if (!running) mini.t = 0.5
                                    NumberAnimation { target: mini; property: "t"; from: 0; to: 1; duration: 1100 } PauseAnimation { duration: 500 } } } }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; y: 90; text: ec.modelData; color: t.ink; font { family: t.shop.theme.font; pixelSize: 13 } } } } }
            Item { width: t.width; height: 30
                Row { spacing: 28
                    YesNo { name: "show the song"; key: "song" } YesNo { visible: Look.isKirby(t.nowPic); name: "the little TV talks"; key: "tv" } }
                Btn { anchors.right: parent.right; text: "start all over"; onHit: { behind.go(() => { t.look = Look.clean({}); later.restart(); }); t.shop.talk("back to the very first show."); } } } } }
}
