// The welcome, as a little movie. Opens by itself the first time pinxie starts (shell.qml, until
// ~/.config/cute/welcomed exists), or any time with  qs -c overview ipc call welcome open  (and super + , → me → "say hi again").
// It plays: black bars slide in, "a pinxie production", the camera tilts down from the stars, bun drops in, the title.
// Then 7 chapters (name, light or dark, a colour, where u live, clipboard, the keys, a checkup): an iris closes on bun,
// a chapter card, the iris opens on a new set and bun hops in. The end: confetti, then rolling credits.
// "skip" in the top bar closes it any time; Enter speeds through. Sounds: sounds/make.py. Bun: pixel/make.py (wbun0/1).
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "pixelui" // PIXEL

PanelWindow {
    id: w
    required property var theme
    property bool open: false
    property real f: open ? 1 : 0
    Behavior on f { NumberAnimation { duration: w.open ? 250 : 450 } }
    function close() { open = false; }
    visible: open || f > 0
    color: "transparent"
    mask: open ? null : nothing
    Region { id: nothing }
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "cute-welcome"
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    readonly property color ink: Cute.isLight ? "#3a1f2b" : Cute.text
    readonly property color well: Qt.alpha(Cute.isLight ? "#d06aa8" : Cute.text, 0.1)
    readonly property color paperInk: "#3a1f2b"           // text on the cream boxes, both modes
    readonly property color film: "#120910"                // the black of the bars and the curtain
    readonly property color filmText: "#fff2f6"
    readonly property var steps: ["hi", "mode", "colour", "place", "clip", "keys", "check"]
    readonly property var titles: ["hello!", "light or dark", "ur colour", "where u live", "copy & paste", "the keys to know", "the checkup"]
    property int step: 0
    property int toStep: 0
    property int dir: 1
    property bool clipOn: false
    property var doc: null              // pinxie-doctor --json
    onDocChanged: if (doc && steps[step] === "check" && open) Cute.sfx("ok")
    property string note: ""            // bun says this after something happens
    property bool party: false
    property string phase: "intro"      // intro | scene | cut | card | credits
    property string fx: "iris"          // the cover between chapters: each chapter its own
    // each set's colours: clean (never mixed with the plum shade, that made them ashy) and soft (not neon)
    readonly property var sets: ({
        hi: { dark: {"sky": ["#40295a", "#b46495"], "hills": ["#7c54a3", "#a7619f", "#d4809f"], "ground": "#9b4e79", "edge": "#e59dbc", "tuft": "#bf6e97", "flower": "#f5dae5", "eye": "#dec683", "bush": "#683b73", "bush2": "#855090", "trunk": "#5b335b", "path": "#daa3c2", "fence": "#eacedf"},
              light: {"sky": ["#c1d6f7", "#fad8e8"], "hills": ["#d0bbf7", "#efb5de", "#95ddbf"], "ground": "#f9ccdd", "edge": "#77d0a7", "tuft": "#f4aac3", "flower": "#ffffff", "eye": "#edc76c", "bush": "#85caa8", "bush2": "#ade3c8", "trunk": "#cb8fa9", "path": "#fdf2f6", "fence": "#ffffff"} },
        mode: { dark: {"sky": ["#40295a", "#925595"], "day": ["#6390c8", "#dd93ba"], "hills": ["#7c54a3", "#a7619f", "#d4809f"], "ground": "#9b4e79", "edge": "#e59dbc", "tuft": "#bf6e97", "flower": "#f5dae5", "eye": "#dec683", "bush": "#683b73", "bush2": "#855090", "trunk": "#5b335b"},
              light: {"sky": ["#9f94e8", "#ebb8db"], "day": ["#b2d7f6", "#fce3ee"], "hills": ["#d0bbf7", "#efb5de", "#95ddbf"], "ground": "#f9ccdd", "edge": "#77d0a7", "tuft": "#f4aac3", "flower": "#ffffff", "eye": "#edc76c", "bush": "#85caa8", "bush2": "#ade3c8", "trunk": "#cb8fa9"} },
        colour: { dark: {"sky": ["#6b4192", "#e292a5"], "hills": ["#875ba4", "#439d81", "#439d81"], "ground": "#347f68", "edge": "#6fcba9", "tuft": "#5db693", "bush": "#2e6d59", "bush2": "#408e73", "petal": "#f3d2df"},
              light: {"sky": ["#dcc0f7", "#f9cfdc"], "hills": ["#d8c7f8", "#86d9b0", "#86d9b0"], "ground": "#ade7c5", "edge": "#67c89f", "tuft": "#77d0a7", "bush": "#76c9a0", "bush2": "#a5e3c4", "petal": "#f4aac3"} },
        place: { dark: {"sky": ["#364180", "#8c6dbe"], "hills": ["#585ca9"], "houses": ["#e59dbc", "#cab0ea", "#df86a4", "#efc3d9", "#ae9be4", "#87c9b7"], "roof": "#c75b83", "lamp": "#dec683", "ground": "#5e4387", "edge": "#e59dbc", "lines": "#dec683", "tree": "#5c82bb", "trunk": "#423567", "post": "#332855", "bush": "#464683", "bush2": "#5b5ba0", "smoke": "#dad5eb"},
              light: {"sky": ["#aad0f4", "#e6f1fc"], "hills": ["#c0ccf7"], "houses": ["#f7bbd3", "#d8c7f8", "#f4aac3", "#fad5e6", "#c8b9f6", "#a4e3d2"], "roof": "#ef7fa4", "lamp": "#efd07b", "ground": "#f9ccdd", "edge": "#f4aac3", "lines": "#ffffff", "tree": "#95ddbf", "trunk": "#dba5c0", "post": "#b695e9", "bush": "#95ddbf", "bush2": "#bcecd7", "smoke": "#ffffff"} },
        clip: { dark: {"wall": "#704d95", "check": "#7d59a4", "sky": ["#362b65", "#93569d"], "edge": "#e59dbc", "ground": "#b35f89", "lines": "#9b4e79", "shelf": "#ebb3ca", "books": ["#dec683", "#87c9b7", "#cdb9ec", "#e59dbc", "#fcf3f7"], "pot": "#e59dbc", "leaf": "#6dbe9c", "rug": "#efc3d9", "rug2": "#cdb9ec", "wire": "#40295a"},
              light: {"wall": "#e3d5fa", "check": "#ede3fb", "sky": ["#b2d7f6", "#fce3ee"], "edge": "#f4aac3", "ground": "#f9ccdd", "lines": "#f6b6cc", "shelf": "#f4aac3", "books": ["#efd07b", "#95ddbf", "#cbb0f5", "#f39bc1", "#ffffff"], "pot": "#f39bc1", "leaf": "#77d0a7", "rug": "#ffffff", "rug2": "#cbb0f5", "wire": "#b695e9"} },
        keys: { dark: {"sky": ["#483377", "#bf6e9a"], "hills": ["#7c54a3", "#a7619f", "#d4809f"], "ground": "#503879", "caps": ["#ebb3ca", "#fcf3f7", "#cdb9ec"], "side": ["#bf6e90", "#cdbddf", "#937cca"]},
              light: {"sky": ["#e4d8fa", "#fadbea"], "hills": ["#d0bbf7", "#efb5de", "#95ddbf"], "ground": "#dbc9f8", "caps": ["#f7bbd3", "#ffffff", "#d0bbf7"], "side": ["#e996b7", "#e4d8f3", "#b49ce9"]} },
        check: { dark: {"sky": ["#261c47", "#693a80"], "planet": ["#e292b6", "#eebfd5"], "ring": "#dec683", "ground": "#8d72c5", "crater": "#a68fdb", "far": ["#87c9b7", "#e5b49d"], "flag": "#e59dbc", "moonlet": "#cdb9ec"},
              light: {"sky": ["#cdbbf7", "#f9cfe3"], "planet": ["#f4aaca", "#f9cce0"], "ring": "#efd07b", "ground": "#c1adf5", "crater": "#d2c2f8", "far": ["#95ddbf", "#f4c3aa"], "flag": "#ef7fa4", "moonlet": "#ffffff"} }
    })
    function rnd(i) { let h = Math.sin(i * 127.1 + 311.7) * 43758.5453; return h - Math.floor(h); }      // the same "random" every paint
    function town(W) { let out = []; for (let i = 0, x = 20; x < W; i++) { let bw = 66 + (i * 37) % 36, bh = 54 + (i * 53) % 48; out.push({ i: i, x: x, bw: bw, bh: bh, chim: i % 3 === 1 }); x += bw + 26 + (i * 29) % 40; } return out; }
    readonly property var fxFor: ["iris", "dissolve", "wipe", "blinds", "diamond", "stairs", "heart"]

    // ---- sizes (the window is the whole screen)
    readonly property real sw: box.width
    readonly property real sh: box.height
    readonly property int barH: Math.round(sh * 0.09 / 4) * 4
    readonly property real frameH: sh - 2 * barH
    // the horizon moves so the scene takes all the room the talk box doesn't: nothing left empty, words stay a normal size
    property real groundY: groundTo
    property bool glide: false          // the opening's ground slides up to make room when bun starts talking
    Behavior on groundY { enabled: w.glide; NumberAnimation { duration: 800; easing.type: Easing.InOutCubic } }
    Timer { id: glideOff; interval: 900; onTriggered: w.glide = false }
    readonly property real groundTo: Math.round(Math.max(barH + frameH * 0.36, Math.min(barH + frameH * 0.76,
        phase === "credits" || phase === "intro" ? barH + frameH * 0.62
        : lay === "side" || shot.fixed ? barH + frameH * (shot.h ?? 0.5)
        : talkBelow ? Math.max(barH + frameH * 0.72, barH + 18 + stage.height + 21 * px + 44) : sh - barH - 24 - stage.height - 30)) / 4) * 4      // in window coordinates
    // each chapter is shot differently: where bun stands, how big (close: the camera zooms right up to bun's face)
    readonly property var shots: ({ hi: { x: 0.28, c: 7, lay: "bottom", h: 0.42 }, mode: { x: 0.03, c: 20, close: true, lay: "side" }, colour: { x: 0.2, c: 10, lay: "topright", h: 0.7 },
                                    place: { x: 0.2, c: 5, lay: "topleft", h: 0.7 }, clip: { x: 0.2, c: 5, lay: "bottomright", h: 0.5, fixed: true }, keys: { x: 0.5, c: 6, lay: "bottomleft", h: 0.42 },
                                    check: { x: 0.26, c: 7, lay: "bottomright", h: 0.42 } })
    // the room the talk box + controls get, so nothing is left empty: the talk box stretches and its words grow to fill it
    readonly property real stageTop: lay === "side" ? barH + 28 : talkBelow ? barH + 18 : sh - barH - 24 - stage.height
    readonly property int talkPx: 21
    // where the talk box + controls sit: under the ground, beside the big bun, up in the sky, top left by the map, bottom right in the room
    readonly property string lay: closeUp ? "side" : phase === "credits" ? "bottom" : shot.lay
    readonly property bool talkBelow: lay === "topright" || lay === "topleft"
    // bun's little acts: walking out of the door, bouncing, pacing, sitting on the shelf, running on the piano, floating
    property real act: 1
    NumberAnimation { id: actAnim; target: w; property: "act"; from: 0; to: 1; duration: 1500 }
    property real seekX: -1             // the map: bun runs to under the pin
    property real seekFrom: 0
    property real seekMix: 0
    NumberAnimation { id: seekAnim; target: w; property: "seekMix"; from: 0; to: 1; duration: 900; easing.type: Easing.InOutQuad }
    function bunPlace() {
        let st = steps[step], c = px, h = 21 * c, wd = 16 * c, t = world.drift, base = groundY - h + c, q = v => Math.round(v / c) * c;
        let e = enterT, inX = -(1 - e) * 200 * dir, inY = -Math.abs(Math.sin(Math.PI * 2 * e)) * 40, extra = dropY + joyY;
        if (closeUp) return { x: q(sw * 0.28 + (homeX - sw * 0.28) * zoomT), y: q(base + (sh - barH - h * 0.86 - base) * zoomT + joyY) };
        if (phase === "intro" || phase === "credits" || st === "hi") {          // out of the door, a few steps, then an ear wave now and then
            let x0 = (phase === "credits" ? sw * 0.1 + 110 : sw / 2) - wd / 2, x1 = sw * 0.3 - wd / 2, walk = phase === "scene" && act < 1;
            let a = phase === "intro" ? 0 : st === "hi" ? act : 1;
            return { x: q(x0 + (x1 - x0) * a), y: q(base - (walk ? Math.abs(Math.sin(Math.PI * 5 * a)) * 18 : 0) + extra), look: walk ? (x1 > x0 ? 1 : -1) : null, wave: !walk && t % 70 < 14 };
        }
        if (st === "colour") { let ph = t % 36; return { x: q(sw * 0.3 - wd / 2 + inX), y: q(base + inY - (ph < 8 ? Math.sin(Math.PI * ph / 8) * 24 : 0) + extra), look: null, wave: ph > 30 }; }
        if (st === "place") {
            let pat = sw * 0.08 + (0.5 + 0.5 * Math.sin(t / 30)) * sw * 0.3, x = seekX >= 0 ? seekFrom + (seekX - seekFrom) * seekMix : pat;
            let moving = seekX < 0 || seekMix < 1;
            return { x: q(x - wd / 2 + inX), y: q(base + inY - (moving ? Math.abs(Math.sin(t / 2.2)) * 8 : 0) + extra),
                     look: seekX >= 0 ? (seekMix < 1 ? (seekX > seekFrom ? 1 : -1) : null) : (Math.cos(t / 30) >= 0 ? 1 : -1), wave: seekX >= 0 && seekMix >= 1 && t % 40 < 10 };
        }
        if (st === "clip") {                                                        // sits up on the bookshelf; hops up there on the way in
            let sy = groundY - 250 - h + c, x = sw * 0.06 + 196;
            return { x: q(x), y: q(base + (sy - base) * e - Math.sin(Math.PI * e) * 70 + joyY), look: null };
        }
        if (st === "keys") {                                                        // runs up and down the piano
            let x = sw * (0.08 + 0.84 * (0.5 + 0.5 * Math.sin(t / 60)));
            return { x: q(x - wd / 2 + inX), y: q(base + inY - Math.abs(Math.sin(t / 1.6)) * 10 + extra), look: Math.cos(t / 60) >= 0 ? 1 : -1 };
        }
        if (st === "check") return { x: q(sw * (0.26 + 0.1 * Math.sin(t / 40)) - wd / 2 + inX), y: q(base - 80 + Math.sin(t / 20) * 30 + inY + extra), look: null };
        return { x: q(homeX + inX), y: q(base + inY + extra), look: null };
    }
    readonly property var shot: phase === "credits" ? shots.hi : shots[steps[step]]
    readonly property bool closeUp: shot.close === true
    property real zoomT: 1
    readonly property int px: closeUp ? Math.max(6, Math.round(6 + (shot.c - 6) * zoomT)) : shot.c       // bun's pixel size
    readonly property real homeX: Math.round(sw * shot.x / px) * px
    readonly property real bunCX: bun.x + bun.width / 2
    readonly property real bunCY: bun.y + bun.height * 0.3
    readonly property var worldMap: ["................................................................", "......................#######...................................", ".....................#########.....#............####............", "...........#########..#######...........#####################...", "..###################..#####.#...##############################.", "..####################..###......###############################", "...###########...######........#.##########################.....", ".......#######..########.......###########################......", ".........#############.........#########################.#......", "..........##########..........###.########################......", "..........#########...........#########################.#.......", "...........#####.#...........##########################.........", "............#######..........###############.##########.........", "..............###............##############..###.###..#.........", "...............#######.......#############....#...##..##........", "..................#####.......############........##.##.........", "..................#######........#######..........######........", "..................#########......#######...........#####.###....", "..................##########.....#######...............#####....", "...................########......######.#.............######....", "....................#######.......####..#...........########....", "....................######........####..............########....", ".....................####..........##................######.....", ".....................###.................................#...##.", ".....................##.....................................##..", ".....................##.........................................", "......................#.........................................", "................................................................", "................................................................", "..###################...########################################", "################################################################", "################################################################"]      // 64 x 32, a cell is 5.6 degrees

    // ---- the toys on each set
    property real mx: -1                // the mouse, for bun's eyes in the close-up
    property string peek: ""            // close-up: the light u hover
    property bool chestOpen: false      // the checkup waits in a chest
    property real pinX: -1              // where u clicked on the map (0..1)
    property real pinY: -1
    property real pinT: 1
    property int fed: 0                 // notes the clipboard ate
    property int refill: 0
    property real clipHop: 0
    property var notesUp: []            // music notes floating up off the piano floor
    property int tapR: -1
    property int tapC: -1
    property int tapAt: -99
    property bool played: false
    property real splatT: 1
    property color splatC: Cute.accent
    property real splatX: 0
    property real splatY: 0
    property int splatSeed: 0
    function splat(c) { splatC = c; splatX = bunCX; splatY = bunCY; splatSeed = Math.floor(Math.random() * 1000); splatAnim.restart(); Cute.sfx("splat"); }
    function dropPin(fx, fy) {
        pinX = fx; pinY = fy; pinDrop.restart(); Cute.sfx("pin");
        seekFrom = bunCX; seekX = Math.max(60, Math.min(sw - 60, map.x + 12 + fx * map.cell * 64)); seekMix = 0; seekAnim.restart();
        latIn.text = (90 - fy * 180).toFixed(1); lonIn.text = (fx * 360 - 180).toFixed(1);
        note = "there? press save if that's right, or fix the numbers first";
    }
    function feed() {
        fed++; Cute.sfx("nom"); clipChomp.restart();
        note = ["nom nom! that's how it keeps what u copy", "yum, another one!", "so full... say yes below and it keeps doing that"][(fed - 1) % 3];
        if (fed % 3 === 0) refillT.restart();
    }
    Timer { id: refillT; interval: 1800; onTriggered: w.refill++ }
    function piano(ch) {
        let i = ch.toLowerCase().charCodeAt(0) % 8; Cute.sfx("p" + i);
        tapR = i % 4; tapC = (ch.charCodeAt(0) * 7) % Math.ceil(sw / 66); tapAt = world.drift;
        notesUp = notesUp.concat([{ x: bunCX - 16 + Math.random() * 32, at: world.drift, c: i }]).slice(-8);
        cheerOnce.restart();
        if (!played) { played = true; note = "ooh, music!! keep going"; }
    }
    function openChest() {
        if (chestOpen) return;
        if (!doc) { note = "wait, i'm still checking!"; Cute.sfx("tap"); return; }
        chestOpen = true; note = ""; Cute.sfx("yay");
        pop2.go(sw * 0.62 + 54, groundY - 70, true); pop3.go(sw * 0.62 + 54, groundY - 90, true);
    }
    NumberAnimation { id: splatAnim; target: w; property: "splatT"; from: 0; to: 1; duration: 1500 }
    NumberAnimation { id: pinDrop; target: w; property: "pinT"; from: 0; to: 1; duration: 420; easing.type: Easing.OutBounce }
    SequentialAnimation { id: clipChomp
        NumberAnimation { target: w; property: "clipHop"; to: 18; duration: 100; easing.type: Easing.OutQuad }
        NumberAnimation { target: w; property: "clipHop"; to: 0; duration: 160; easing.type: Easing.InQuad } }

    // ---- the theme tune (sounds/theme.py), on a loop; "music" in the top bar mutes it
    property bool music: Cute.pref("welcomeMusic") !== false
    property bool tuneGo: false
    readonly property bool tuneShould: open && music && tuneGo && Cute.sfxVolume > 0
    onTuneShouldChanged: syncTune()
    function syncTune() { if (tune.running !== tuneShould) tune.running = tuneShould; }
    Process { id: tune
        command: ["pw-play", "-P", '{"application.id":"cute-sfx","application.name":"pinxie welcome","media.role":"music"}', "--volume=" + Math.min(1, Cute.sfxVolume * 1.5).toFixed(3), Quickshell.shellPath("sounds/theme.wav")]
        onExited: Qt.callLater(w.syncTune) }
    readonly property real maxR: Math.hypot(sw, sh)

    // ---- what bun says
    function lineFor(s) {
        let n = Cute.pref("name");
        if (s === "hi") return "hi hi!! i'm bun, i live in ur laptop now. let's make it urs real quick. first, what should i call u?";
        if (s === "mode") return "come closer!! " + (n ? "nice to meet u, " + n + ". " : "") + "do u like it light or dark? hover to peek, click to pick. super t flips it any time";
        if (s === "colour") return "pick ur colour and i'll paint everything with it! the bar, the panels, the terminal, ur apps";
        if (s === "place") return "where do u live? click near home on the map, or type the numbers. the sky in ur wallpaper follows the real sun, and the weather shows up in the bar";
        if (s === "clip") return "should i remember what u copy? try feeding my clipboard friend those notes on the wall! super c shows everything u copied";
        if (s === "keys") return "these are the keys to know! super is the windows key. psst, press some letters, this floor is a piano";
        if (s === "check") return !doc ? "one sec, let me check that everything works..." : !chestOpen ? "done! i put the results in that chest, click it open!" : doc.bad ? "almost! a few things need fixing first:" : doc.warn ? "everything works!! here are a few small tips" : "everything works perfectly!! ur all set";
        return "";
    }
    readonly property string say: party ? "yay!! that's everything. roll the credits!" : note || lineFor(steps[step])
    property int shown: 0
    readonly property bool typing: shown < say.length
    onSayChanged: { shown = 0; if (phase === "scene") typer.restart(); }
    Timer { id: typer; interval: 24; repeat: true
        onTriggered: { if (w.shown >= w.say.length) { stop(); return; } w.shown++; if (w.shown % 3 === 0 && w.say[w.shown - 1] !== " ") Cute.sfx("blip"); } }

    // ---- moving parts (all animated, all drawn in whole pixels)
    property real bars: 0               // black bars in
    property real curtain: 1            // black over everything
    property real tilt: 1               // camera: 1 = up in the stars, 0 = down at bun
    property real dropY: 0              // bun falling in
    property real enterT: 1             // bun hopping into a new set
    property real joyY: 0
    property real prodO: 0              // "a pinxie production"
    property real titleO: 0
    property real titleY: 0
    property real irisK: 1            // the iris: 1 open, 0 shut
    property real propIn: 1             // the set's props dropping in
    property real stageO: 0             // talk box + controls
    property real slideX: 0
    property real cardIn: 0
    property real credY: 0
    property real endO: 0

    function begin() {
        stopAll();
        step = 0; note = ""; doc = null; party = false; phase = "intro"; shown = 0;
        chestOpen = false; pinX = -1; fed = 0; notesUp = []; zoomT = 1; peek = ""; played = false; tuneGo = false; splatT = 1;
        bars = 0; curtain = 1; tilt = 1; dropY = -4000; enterT = 1; joyY = 0; prodO = 0; titleO = 0; irisK = 1; propIn = 1; stageO = 0; endO = 0;
        open = true; intro.restart();
        Qt.callLater(() => keys.forceActiveFocus());
    }
    function stopAll() { intro.stop(); closeAnim.stop(); openAnim.stop(); cardT.stop(); finale.stop(); credits.stop(); typer.stop(); }
    function markSeen() { Quickshell.execDetached(["sh", "-c", "mkdir -p ~/.config/cute && touch ~/.config/cute/welcomed"]); }
    onOpenChanged: if (!open) { stopAll(); markSeen(); }      // closing early counts too: it won't nag
    function skipIntro() {
        intro.stop(); tuneGo = true; bars = 1; curtain = 0; tilt = 0; dropY = 0; prodO = 0; titleO = 0; propIn = 1; enterScene();
    }
    function enterScene() {
        if (phase === "intro") { glide = true; glideOff.restart(); }
        act = 0; actAnim.restart(); seekX = -1; seekMix = 0;
        phase = "scene"; shown = 0; typer.restart(); showStage.restart(); keys.forceActiveFocus();
        if (steps[step] === "check" && !doc) doctor.running = true;
    }
    function go(d) {
        if (phase === "intro") { skipIntro(); return; }
        let s = Math.max(0, Math.min(steps.length - 1, step + d));
        if (s === step || party || phase !== "scene") return;
        dir = s > step ? 1 : -1; toStep = s; fx = fxFor[s]; closeAnim.restart();
    }
    function next() {
        if (phase === "intro") skipIntro();
        else if (phase === "card") openAnim.restart();
        else if (phase === "credits") close();
        else if (phase !== "scene") return;
        else if (typing) shown = say.length;
        else if (step === steps.length - 1) done();
        else go(1);
    }
    function done() { if (party) return; party = true; fx = "heart"; note = ""; Cute.sfx("yay"); finale.restart(); }
    function react(t, sound) { note = t; Cute.sfx(sound); cheerOnce.restart(); }
    function run(cmd) { Quickshell.execDetached(["bash", "-c", cmd]); }
    function savePlace(lat, lon) {
        let a = Number(String(lat).replace(",", ".")), o = Number(String(lon).replace(",", "."));
        if (String(lat).trim() === "" || String(lon).trim() === "" || isNaN(a) || isNaN(o) || Math.abs(a) > 90 || Math.abs(o) > 180) { note = "hmm, that doesn't look like a place. lat goes from -90 to 90, lon from -180 to 180"; Cute.sfx("bad"); return; }
        run("f=~/.config/cute/place.json; mkdir -p ~/.config/cute && jq -n --argjson lat " + a + " --argjson lon " + o + " '{lat: $lat, lon: $lon}' > \"$f.tmp\" && mv \"$f.tmp\" \"$f\" && chmod 600 \"$f\"; command -v cute-weather >/dev/null && cute-weather >/dev/null 2>&1");
        latIn.text = ""; lonIn.text = ""; react("got it!! the sun and the weather follow u now", "ok");
    }

    FileView { path: Quickshell.shellPath("clip.json"); watchChanges: true; printErrors: false; onFileChanged: reload()
        onLoaded: try { w.clipOn = JSON.parse(text()).on === true; } catch (e) { w.clipOn = false; }
        onLoadFailed: w.clipOn = false }
    Process { id: doctor; command: [Quickshell.env("HOME") + "/.local/bin/pinxie-doctor", "--json"]
        stdout: StdioCollector { onStreamFinished: try { w.doc = JSON.parse(text); } catch (e) { w.doc = { ok: 0, warn: 0, bad: 0, items: [] }; } } }

    // ---- the opening
    SequentialAnimation { id: intro
        NumberAnimation { target: w; property: "bars"; to: 1; duration: 600; easing.type: Easing.OutCubic }
        ScriptAction { script: Cute.sfx("open") }
        NumberAnimation { target: w; property: "prodO"; to: 1; duration: 500 }
        PauseAnimation { duration: 1100 }
        NumberAnimation { target: w; property: "prodO"; to: 0; duration: 400 }
        ParallelAnimation {
            NumberAnimation { target: w; property: "curtain"; to: 0; duration: 1300 }
            NumberAnimation { target: w; property: "tilt"; to: 0; duration: 2800; easing.type: Easing.InOutSine } }
        ScriptAction { script: Cute.sfx("hop") }
        NumberAnimation { target: w; property: "dropY"; from: -w.sh; to: 0; duration: 850; easing.type: Easing.OutBounce }
        ScriptAction { script: { w.titleO = 1; Cute.sfx("title"); w.tuneGo = true; } }
        NumberAnimation { target: w; property: "titleY"; from: -160; to: 0; duration: 700; easing.type: Easing.OutBack }
        PauseAnimation { duration: 2000 }
        NumberAnimation { target: w; property: "titleO"; to: 0; duration: 450 }
        ScriptAction { script: w.enterScene() }
    }
    // ---- between chapters: iris closes on bun, a chapter card, iris opens on the new set
    SequentialAnimation { id: closeAnim
        ScriptAction { script: { w.phase = "cut"; Cute.sfx("iris"); typer.stop(); } }
        ParallelAnimation {
            NumberAnimation { target: w; property: "stageO"; to: 0; duration: 150 }
            NumberAnimation { target: w; property: "irisK"; to: 0; duration: 520; easing.type: Easing.InCubic } }
        ScriptAction { script: { w.step = w.toStep; w.note = ""; w.curtain = 1; w.irisK = 1; w.phase = "card"; w.cardIn = 0; Cute.sfx("tick"); cardT.restart(); } }
        NumberAnimation { target: w; property: "cardIn"; to: 1; duration: 350; easing.type: Easing.OutCubic }
    }
    Timer { id: cardT; interval: 1300; onTriggered: openAnim.restart() }
    SequentialAnimation { id: openAnim
        ScriptAction { script: { cardT.stop(); w.curtain = 0; w.irisK = 0; w.phase = "cut"; w.enterT = 0; w.propIn = 0; w.zoomT = 0; Cute.sfx("irisup"); } }
        ParallelAnimation {
            NumberAnimation { target: w; property: "irisK"; to: 1; duration: 650; easing.type: Easing.OutCubic }
            SequentialAnimation { PauseAnimation { duration: 140 } ScriptAction { script: Cute.sfx("hop") }
                NumberAnimation { target: w; property: "enterT"; to: 1; duration: 640 } }
            SequentialAnimation { PauseAnimation { duration: 320 } NumberAnimation { target: w; property: "propIn"; to: 1; duration: 650; easing.type: Easing.OutBounce } }
            SequentialAnimation { PauseAnimation { duration: 250 } NumberAnimation { target: w; property: "zoomT"; to: 1; duration: 900; easing.type: Easing.InOutCubic } } }
        ScriptAction { script: w.enterScene() }
    }
    ParallelAnimation { id: showStage
        NumberAnimation { target: w; property: "stageO"; from: 0; to: 1; duration: 260 }
        NumberAnimation { target: w; property: "slideX"; from: 64 * w.dir; to: 0; duration: 320; easing.type: Easing.OutCubic } }
    SequentialAnimation { id: cheerOnce
        NumberAnimation { target: w; property: "joyY"; to: -18; duration: 110; easing.type: Easing.OutQuad }
        NumberAnimation { target: w; property: "joyY"; to: 0; duration: 140; easing.type: Easing.InQuad } }
    // ---- the end: jump for joy, iris out, credits
    SequentialAnimation { id: finale
        SequentialAnimation { loops: 3
            ScriptAction { script: { pop1.go(w.bunCX, w.bunCY - 40, true); pop2.go(w.sw * 0.15 + Math.random() * w.sw * 0.2, w.barH + w.frameH * 0.2, true); pop3.go(w.sw * 0.6 + Math.random() * w.sw * 0.25, w.barH + w.frameH * 0.15, true); } }
            NumberAnimation { target: w; property: "joyY"; to: -36; duration: 170; easing.type: Easing.OutQuad }
            NumberAnimation { target: w; property: "joyY"; to: 0; duration: 190; easing.type: Easing.InQuad } }
        PauseAnimation { duration: 700 }
        ScriptAction { script: { w.phase = "cut"; Cute.sfx("iris"); } }
        ParallelAnimation {
            NumberAnimation { target: w; property: "stageO"; to: 0; duration: 150 }
            NumberAnimation { target: w; property: "irisK"; to: 0; duration: 800; easing.type: Easing.InCubic } }
        ScriptAction { script: { w.curtain = 1; w.irisK = 1; w.phase = "credits"; w.credY = w.sh; w.endO = 0; credits.restart(); Cute.sfx("title"); } }
    }
    SequentialAnimation { id: credits
        NumberAnimation { target: w; property: "credY"; to: w.sh / 2 - roll.height + 40; duration: Math.max(6000, (w.sh + roll.height) * 9) }
        NumberAnimation { target: w; property: "endO"; to: 1; duration: 600 }
        ScriptAction { script: Cute.sfx("ok") }
        PauseAnimation { duration: 2600 }
        NumberAnimation { target: w; property: "bars"; to: 0; duration: 500 }
        ScriptAction { script: w.close() }
    }

    // ---- little parts
    component Btn: Item {               // a pixel button
        id: b
        property string text: ""
        property bool on: false
        property bool dark: false       // sits on the black bars
        property color tint: Cute.pink
        readonly property color fg: dark ? w.filmText : w.ink
        signal hit()
        width: Math.max(48, bt.implicitWidth + (dark ? 24 : 30)); height: dark ? 32 : 38
        transform: Hop { press: bm.pressed; high: 3 }
        PixBox { x: 0; y: 3; width: parent.width; height: parent.height; radius: 7; u: 4; color: b.dark ? "transparent" : Qt.alpha(Cute.drop, b.on ? 0.9 : 0.4) }
        PixBox { anchors.fill: parent; radius: 7; u: 4; color: b.on ? b.tint : bm.containsMouse ? Qt.alpha(b.fg, 0.18) : Qt.alpha(b.fg, 0.1); line: b.on ? w.paperInk : "transparent" }
        Text { id: bt; anchors.centerIn: parent; text: b.text; color: b.on ? w.paperInk : b.fg; font { family: w.theme.font; pixelSize: b.dark ? 14 : 16 } }
        MouseArea { id: bm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onEntered: Cute.sfx("tick"); onClicked: { Cute.sfx("tap"); b.hit(); } }
    }
    component Field: Item {             // a typing box
        id: fd
        property alias text: ti.text
        property alias input: ti
        property string hint: ""
        signal enter()
        width: 220; height: 40
        PixBox { anchors.fill: parent; radius: 7; u: 4; color: "#fff6fa"; line: ti.activeFocus ? Cute.accent : Qt.alpha(w.paperInk, 0.25) }
        Text { visible: !ti.text && !ti.activeFocus; x: 10; anchors.verticalCenter: parent.verticalCenter; text: fd.hint; color: Qt.alpha(w.paperInk, 0.45); font { family: w.theme.font; pixelSize: 16 } }
        TextInput { id: ti; x: 10; width: parent.width - 20; anchors.verticalCenter: parent.verticalCenter; clip: true; maximumLength: 40; color: w.paperInk; font { family: w.theme.font; pixelSize: 16 }
            onTextEdited: Cute.sfx("blip")
            Keys.onReturnPressed: fd.enter(); Keys.onEnterPressed: fd.enter(); Keys.onEscapePressed: keys.forceActiveFocus() }
    }
    component Small: Text { width: parent ? parent.width : 400; wrapMode: Text.Wrap; color: Qt.alpha(w.ink, 0.75); font { family: w.theme.font; pixelSize: 14 } }

    Item {
        id: box
        anchors.fill: parent
        opacity: w.f

        Item {
            id: keys
            anchors.fill: parent
            focus: true
            Keys.onPressed: e => {
                if (w.phase === "scene" && w.steps[w.step] === "keys" && /^[a-z0-9]$/i.test(e.text)) { w.piano(e.text); e.accepted = true; return; }
                let k = Vim.key(e, false);
                if (k === Qt.Key_Escape) { w.close(); e.accepted = true; }
                else if (k === Qt.Key_Right || k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space) { w.next(); e.accepted = true; }
                else if (k === Qt.Key_Left) { w.go(-1); e.accepted = true; }
            }
            MouseArea { anchors.fill: parent; hoverEnabled: true; onPositionChanged: m => w.mx = m.x; onExited: w.mx = -1
                onClicked: if (w.phase === "intro" || w.phase === "card" || w.phase === "credits") w.next() }

            // ---- the world: sky (taller than the screen, for the opening tilt), hills, ground
            Item {
                id: world
                readonly property int extra: 320
                width: w.sw; height: w.sh + extra
                y: Math.round((-extra + w.tilt * extra) / 4) * 4
                Canvas {
                    anchors.fill: parent; renderStrategy: Canvas.Immediate
                    readonly property string key: [Cute.isLight, Presets.now(Cute.isLight), width, height, w.groundY, w.step].join()
                    onKeyChanged: requestPaint()
                    onPaint: {
                        let g = getContext("2d"), Wd = width, Hd = height, L = Cute.isLight, G = world.extra + w.groundY, set = w.steps[w.step]; g.clearRect(0, 0, Wd, Hd);
                        let turn = Presets.now(L), P = c => String(Presets.turned(c, turn));       // the set's colours, turned with the palette
                        let k = w.sets[set][L ? "light" : "dark"], R = i => w.rnd(i), bottom = world.extra + w.sh - w.barH, q6 = v => Math.round(v / 6) * 6;
                        let fill = (c, x, y, ww, hh) => { g.fillStyle = P(c); g.fillRect(x, y, ww, hh); };
                        let mix = (a, b, t) => String(Qt.tint(Presets.turned(a, turn), Qt.alpha(Presets.turned(b, turn), t)));
                        let sky = (a, b, x0, x1, y0, y1) => { y0 = y0 ?? 0; y1 = y1 ?? G; let n = Math.ceil((y1 - y0) / 32); for (let i = 0; i < n; i++) { g.fillStyle = mix(a, b, i / Math.max(1, n - 1)); g.fillRect(x0, y0 + i * 32, x1 - x0, Math.min(32, y1 - y0 - i * 32)); } };
                        let hill = (c, base, amp, fq, ph) => { g.fillStyle = P(c); for (let x = 0; x < Wd; x += 12) { let h = q6(base + amp * Math.sin(x * fq + ph) + amp * 0.4 * Math.sin(x * fq * 2.7 + ph)); g.fillRect(x, G - h, 12, h + 6); } };
                        let hills = () => { hill(k.hills[0], 120, 40, 0.006, 1); hill(k.hills[1], 70, 26, 0.011, 4); hill(k.hills[2], 30, 14, 0.02, 2); };
                        let ground = () => { fill(k.ground, 0, G, Wd, Hd - G); fill(k.edge, 0, G, Wd, 6); for (let x = 9; x < Wd; x += 30) g.fillRect(x, G - 6, 6, 6); };
                        let arc = (cx, cy, r, th, c) => { g.fillStyle = String(c); for (let x = Math.ceil((cx - r) / 6) * 6; x < cx + r; x += 6) { let y = q6(cy - Math.sqrt(Math.max(0, r * r - (x + 3 - cx) * (x + 3 - cx)))); g.fillRect(x, y, 6, th); } };
                        let disc = (cx, cy, r, c, sq) => { g.fillStyle = P(c); cx = q6(cx); cy = q6(cy); r = q6(r); for (let y = -r; y < r; y += 6) { let hw = q6(Math.sqrt(Math.max(0, r * r - (y + 3) * (y + 3))) / (sq || 1)); g.fillRect(cx - hw, cy + Math.round(y * (sq ? 1 / sq * 1 : 1) / 6) * 6, hw * 2, 6); } };
                        let oval = (cx, cy, rw, rh, c) => { g.fillStyle = P(c); for (let y = -rh; y < rh; y += 6) { let hw = q6(rw * Math.sqrt(Math.max(0, 1 - ((y + 3) / rh) * ((y + 3) / rh)))); g.fillRect(q6(cx) - hw, q6(cy) + y, hw * 2, 6); } };
                        let checker = (c, y0, y1, x0, x1) => { g.fillStyle = P(c); for (let y = Math.floor(y0 / 48) * 48; y < y1; y += 48) for (let x = (y / 48) % 2 ? 48 : 0; x < x1; x += 96) { let ya = Math.max(y, y0), yb = Math.min(y + 48, y1), xa = Math.max(x, x0), xb = Math.min(x + 48, x1); if (yb > ya && xb > xa) g.fillRect(xa, ya, xb - xa, yb - ya); } };
                        let tufts = (n, c, flowers) => {         // grass and little flowers all over the ground
                            for (let i = 0; i < n; i++) {
                                let x = q6(R(i) * Wd), y = q6(G + 24 + R(i + 400) * (bottom - G - 30));
                                if (flowers && i % 4 === 0) { let f = flowers[i % flowers.length]; fill(f, x, y - 6, 6, 6); fill(f, x - 6, y, 6, 6); fill(f, x + 6, y, 6, 6); fill(f, x, y + 6, 6, 6); fill("#ffe08a", x, y, 6, 6); }
                                else { fill(c, x, y, 4, 8); fill(c, x + 6, y - 4, 4, 12); fill(c, x + 12, y, 4, 8); }
                            }
                        };
                        let bush = (cx, cy, r, c, c2) => { disc(cx - r * 0.7, cy, r * 0.8, c); disc(cx + r * 0.6, cy + 6, r * 0.7, c); disc(cx, cy - r * 0.4, r, c); disc(cx - r * 0.3, cy - r * 0.75, r * 0.3, c2); disc(cx + r * 0.5, cy - r * 0.2, r * 0.22, c2); };
                        let frameBush = () => { bush(30, bottom + 20, 100, k.bush, k.bush2); bush(Wd - 20, bottom + 30, 116, k.bush, k.bush2); };
                        let tree = (x, c, c2, trunk, s) => { s = s || 1; fill(trunk, q6(x - 8 * s), q6(G - 96 * s), q6(16 * s), q6(100 * s)); disc(x, G - 140 * s, 56 * s, c); disc(x - 40 * s, G - 106 * s, 38 * s, c); disc(x + 42 * s, G - 110 * s, 42 * s, c); disc(x - 16 * s, G - 162 * s, 18 * s, c2); disc(x + 24 * s, G - 128 * s, 12 * s, c2); };

                        if (set === "hi") {
                            sky(k.sky[0], k.sky[1], 0, Wd); hills(); ground();
                            let d = w.sw * 0.1 + 72;                                    // stepping stones from bun's door
                            for (let i = 0; i < 4; i++) oval(d + 40 + i * ((w.homeX - d) / 4), G + 26 + (i % 2) * 10, 22, 8, k.path);
                            tree(Wd * 0.88, k.bush2, k.flower, k.trunk, 1.2);
                            for (let x = q6(Wd * 0.5); x < Wd * 0.78; x += 36) fill(k.fence, x, G - 48, 8, 50);      // a little fence
                            fill(k.fence, q6(Wd * 0.5) - 6, G - 40, q6(Wd * 0.28), 6); fill(k.fence, q6(Wd * 0.5) - 6, G - 22, q6(Wd * 0.28), 6);
                            tufts(110, k.tuft, [k.flower]); frameBush();
                        } else if (set === "mode") {
                            sky(k.sky[0], k.sky[1], 0, Wd / 2); sky(k.day[0], k.day[1], Wd / 2, Wd);
                            let n = Math.ceil(G / 24);                                   // a soft checker seam between night and day
                            for (let r = 0; r < n; r++) { let t = r / Math.max(1, n - 1); for (let j = 0; j < 4; j++) { if ((r + j) % 2 === 0) continue; g.fillStyle = j < 2 ? mix(k.day[0], k.day[1], t) : mix(k.sky[0], k.sky[1], t); g.fillRect(q6(Wd / 2) - 48 + j * 24, r * 24, 24, 24); } }
                            hills(); ground();
                            tree(Wd * 0.9, k.bush2, k.flower, k.trunk, 1); tree(Wd * 0.08, k.bush, k.bush2, k.trunk, 0.8);
                            tufts(110, k.tuft, [k.flower]); frameBush();
                        } else if (set === "colour") {
                            sky(k.sky[0], k.sky[1], 0, Wd);
                            let cols = Presets.list.map(p => Presets.accent(p, L));
                            for (let i = 0; i < cols.length; i++) arc(Wd * 0.27, G + 20, 340 - i * 24, 24, Qt.alpha(cols[i], L ? 0.55 : 0.5));
                            hill(k.hills[0], 64, 22, 0.012, 3); hill(k.hills[2], 36, 16, 0.017, 0.5); ground();
                            bush(Wd * 0.44, G + 6, 40, k.bush, k.bush2); bush(Wd * 0.96, G + 6, 46, k.bush, k.bush2);
                            tufts(150, k.tuft, cols); frameBush();
                        } else if (set === "place") {
                            sky(k.sky[0], k.sky[1], 0, Wd); hill(k.hills[0], 110, 30, 0.007, 2);
                            let houses = w.town(Wd);
                            for (let h of houses) if (h.i % 2) tree(h.x - 14, k.tree, k.smoke, k.trunk, 0.55);     // trees peeking between houses
                            for (let h of houses) {
                                let x = h.x, bw = h.bw, bh = h.bh, rows = Math.ceil(bw / 12);
                                if (h.chim) fill(k.roof, x + bw - 30, G - bh - rows * 6 + 6, 14, rows * 6 + 10);
                                fill(k.houses[h.i % k.houses.length], x, G - bh, bw, bh);
                                for (let r = 0; r < rows; r++) fill(k.roof, x - 6 + r * 6, G - bh - 6 - r * 6, bw + 12 - r * 12, 6);
                                fill(k.lamp, x + 12, G - bh + 14, 12, 12); fill(k.lamp, x + bw - 24, G - bh + 14, 12, 12);
                                fill(k.roof, x + bw / 2 - 9, G - 30, 18, 30);              // a door
                            }
                            ground(); for (let x = 0; x < Wd; x += 60) fill(k.lines, x, G + 40, 30, 6);
                            for (let x = 150; x < Wd; x += 330) { fill(k.post, x, G - 90, 8, 104); fill(k.post, x - 6, G - 96, 20, 8); fill(k.lamp, x - 4, G - 90, 16, 12); }   // street lamps
                            frameBush();
                        } else if (set === "clip") {
                            let wx = q6(Wd * 0.76), wy = G - 330, ww = 210, wh = 170, top = world.extra + w.barH;
                            fill(k.wall, 0, 0, Wd, G); checker(k.check, 0, G, 0, Wd);
                            fill("#fff6fa", wx - 10, wy - 10, ww + 20, wh + 20); sky(k.sky[0], k.sky[1], wx, wx + ww, wy, wy + wh);
                            fill("#fff6fa", wx + ww / 2 - 4, wy, 8, wh); fill("#fff6fa", wx, wy + wh / 2 - 4, ww, 8);
                            disc(wx + 56, wy + 44, 22, "#ffe08a");
                            let sx = q6(Wd * 0.06), sy = G - 250, sw2 = q6(Math.max(300, Wd * 0.26));       // a shelf with books and a plant
                            fill(k.shelf, sx, sy, sw2, 12); fill(k.shelf, sx + 12, sy + 12, 8, 18); fill(k.shelf, sx + sw2 - 20, sy + 12, 8, 18);
                            for (let i = 0, x = sx + 12; i < 7; i++) { let bh2 = 48 + (i * 13) % 24, bw2 = 18 + (i * 7) % 10; fill(k.books[i % k.books.length], x, sy - bh2, bw2, bh2); x += bw2 + 4; }
                            let px = sx + sw2 - 60; fill(k.pot, px, sy - 36, 42, 36); fill(k.leaf, px + 6, sy - 66, 12, 30); fill(k.leaf, px + 18, sy - 84, 12, 48); fill(k.leaf, px + 30, sy - 60, 12, 24); fill(k.leaf, px - 6, sy - 54, 12, 12);
                            let fx0 = wx - 170, fy0 = wy + 30;                                    // a little framed heart
                            fill("#fff6fa", fx0, fy0, 96, 84); fill(k.check, fx0 + 8, fy0 + 8, 80, 68);
                            for (let [dx, dy, ww2] of [[18, 18, 18], [48, 18, 18], [12, 24, 60], [18, 36, 48], [24, 48, 36], [36, 60, 12]]) fill(k.shelf, fx0 + dx + 6, fy0 + dy, ww2, 12);
                            for (let x = 0; x < Wd; x += 12) fill(k.wire, x, q6(top + 22 + Math.sin(Math.PI * x / Wd) * 42), 12, 4);     // the string for the lights
                            fill(k.edge, 0, G - 18, Wd, 18); fill(k.ground, 0, G, Wd, Hd - G);
                            for (let y = G + 36; y < Hd; y += 36) fill(k.lines, 0, y, Wd, 4);
                            oval(Wd * 0.52, G + 96, 300, 54, k.rug); oval(Wd * 0.52, G + 96, 240, 36, k.rug2); oval(Wd * 0.52, G + 96, 180, 24, k.rug);
                        } else if (set === "keys") {
                            sky(k.sky[0], k.sky[1], 0, Wd); hills(); fill(k.ground, 0, G, Wd, Hd - G);
                            for (let r = 0, y = G + 12; y < Hd; r++, y += 48)
                                for (let i = 0, x = -((r * 22) % 66); x < Wd; i++, x += 66) { let c = (i + r) % 3; fill(k.side[c], x, y + 6, 58, 36); fill(k.caps[c], x, y, 58, 34); }
                        } else {
                            sky(k.sky[0], k.sky[1], 0, Wd);
                            disc(Wd * 0.12, world.extra + w.barH + 90, 24, k.far[0]); disc(Wd * 0.45, world.extra + w.barH + 50, 14, k.far[1]);
                            let px0 = q6(Wd * 0.8), py0 = world.extra + w.barH + 120;
                            disc(px0, py0, 72, k.planet[0]); disc(px0 + 18, py0 - 12, 54, k.planet[1]);
                            fill(k.ring, px0 - 114, py0 - 3, 228, 12); fill(k.ring, px0 - 126, py0 + 3, 24, 6); fill(k.ring, px0 + 102, py0 - 9, 24, 6);
                            g.fillStyle = P(k.ground); for (let x = 0; x < Wd; x += 12) { let h = q6(10 + 8 * Math.sin(x * 0.02) + 5 * Math.sin(x * 0.07)); g.fillRect(x, G - h, 12, Hd - G + h); }
                            for (let i = 0; i < 12; i++) { let cx = R(i + 40) * Wd, cy = G + 30 + R(i + 90) * (bottom - G - 50); oval(cx, cy, 24 + (i * 17) % 40, 12, k.crater); }
                            let fx1 = q6(Wd * 0.88); fill("#fff6fa", fx1, G - 110, 6, 112); fill(k.flag, fx1 + 6, G - 110, 48, 30); fill(k.flag, fx1 + 6, G - 80, 30, 6);     // a flag on the moon
                        }
                    }
                }
                // stars (night) twinkle; the moon or the sun
                property int twinkle: 0
                Timer { running: w.visible && !Cute.isLight; interval: 480; repeat: true; onTriggered: world.twinkle++ }
                readonly property string set: w.steps[w.step]
                readonly property bool starry: !Cute.isLight && (set === "hi" || set === "mode" || set === "check") || set === "check"
                Repeater { model: world.starry ? 60 : 0
                    Rectangle { required property int index
                        x: Math.round(((index * 0.6180339) % 1) * w.sw / 6) * 6
                        y: Math.round(((index * 0.7548776) % 1) * (world.extra + w.groundY - 180) / 6) * 6
                        visible: world.set !== "mode" || x < w.sw / 2
                        width: index % 7 === 0 ? 8 : 4; height: width; color: Cute.isLight ? "#ffffff" : "#fff6fa"
                        opacity: (index + world.twinkle) % 4 === 0 ? 0.25 : 0.9 } }
                PixSprite { visible: world.set === "hi" || world.set === "keys"; x: Math.round(w.sw * 0.78); y: world.extra + w.barH + 40; art: Cute.isLight ? "sun" : "moon"; c: Cute.isLight ? 7 : 9; body: Cute.butter; accent: Cute.peach }
                PixSprite { visible: world.set === "mode"; x: Math.round(w.sw * 0.16); y: world.extra + w.barH + 50; art: "moon"; c: 9; body: Cute.butter; accent: Cute.peach }
                PixSprite { visible: world.set === "mode" || world.set === "colour"; x: Math.round(w.sw * (world.set === "mode" ? 0.74 : 0.12)); y: world.extra + w.barH + (world.set === "mode" ? 40 : 120); art: "sun"; c: 7; body: Cute.butter; accent: Cute.peach }
                // clouds drift, a whole pixel at a time (not indoors, not in space)
                property int drift: 0
                Timer { running: w.visible; interval: 120; repeat: true; onTriggered: world.drift += 2 }
                Repeater { model: world.set === "clip" || world.set === "check" ? [] : [[0, 0.1, 7], [0.35, 0.3, 5], [0.6, 0.05, 6], [0.85, 0.36, 4], [0.2, -0.2, 6]]
                    PixSprite { required property var modelData
                        art: world.set === "place" && modelData[2] > 5 ? "rain" : "cloud"; c: modelData[2]; body: Cute.isLight ? "#ffffff" : "#f6e0ff"; opacity: Cute.isLight ? 0.95 : 0.75
                        x: Math.round(((modelData[0] * (w.sw + 200) + world.drift * modelData[2] / 6) % (w.sw + 200)) - 200)
                        y: Math.round(world.extra + w.barH + w.frameH * modelData[1]) } }
                // rain over the town
                Repeater { model: world.set === "place" ? 46 : 0
                    Rectangle { required property int index
                        readonly property real fall: world.extra + w.groundY - w.barH
                        x: Math.round((w.sw * 0.45 + ((index * 0.6180339) % 1) * w.sw * 0.55) / 6) * 6
                        y: world.extra + w.barH + Math.round((((index * 0.7548776) % 1) * fall + world.drift * 9) % fall / 6) * 6
                        width: 4; height: 14; color: Cute.isLight ? "#7aa6e0" : "#cfe6fd"; opacity: 0.6 } }

                // ---- little moving life, a different kind on each set (all in whole pixels, on the cloud ticks)
                Item {
                    id: life
                    anchors.fill: parent
                    readonly property int t: world.drift
                    readonly property real gy: world.extra + w.groundY
                    readonly property real ceil: world.extra + w.barH
                    readonly property var k: w.sets[world.set][Cute.isLight ? "light" : "dark"]
                    function q(v) { return Math.round(v / 2) * 2; }
                    // fireflies (night)
                    Repeater { model: world.set === "hi" || world.set === "mode" ? 18 : 0
                        Rectangle { required property int index
                            x: life.q(w.rnd(index) * w.sw * (world.set === "mode" ? 0.46 : 1) + Math.sin((life.t / 2 + index * 13) / 9) * 30)
                            y: life.q(life.gy - 30 - w.rnd(index + 77) * 220 + Math.cos((life.t / 2 + index * 7) / 7) * 16)
                            width: 4; height: 4; color: Presets.turned(life.k.eye || "#ffd86b", Presets.now(Cute.isLight))
                            opacity: (Math.floor(life.t / 3) + index) % 6 < 2 ? 0.25 : 1 } }
                    // birds (day)
                    Repeater { model: world.set === "mode" ? 4 : world.set === "place" ? 5 : 0
                        Item { required property int index
                            readonly property bool up: (Math.floor(life.t / 3) + index) % 2 === 0
                            readonly property real span: world.set === "mode" ? w.sw * 0.5 : w.sw + 40
                            x: life.q((world.set === "mode" ? w.sw * 0.5 : -40) + (w.rnd(index + 3) * span + life.t * (1.2 + (index % 2) * 0.6)) % span)
                            y: life.q(life.ceil + 50 + w.rnd(index + 9) * 130 + Math.sin((life.t + index * 30) / 12) * 8)
                            Rectangle { y: parent.up ? 0 : 4; width: 6; height: 4; color: Cute.isLight ? "#6a4a8a" : "#3a1d5c" }
                            Rectangle { x: 6; y: 4; width: 4; height: 4; color: Cute.isLight ? "#6a4a8a" : "#3a1d5c" }
                            Rectangle { x: 10; y: parent.up ? 0 : 4; width: 6; height: 4; color: Cute.isLight ? "#6a4a8a" : "#3a1d5c" } } }
                    // butterflies and falling petals (the garden)
                    Repeater { model: world.set === "colour" ? Presets.list.length : 0
                        Item { required property int index
                            readonly property bool open: (Math.floor(life.t / 2) + index) % 3 !== 0
                            readonly property color c: Presets.accent(Presets.list[index], Cute.isLight)
                            x: life.q(w.sw * 0.42 + w.rnd(index + 21) * w.sw * 0.52 + Math.sin((life.t + index * 20) / 16) * 70)
                            y: life.q(life.gy - 50 - w.rnd(index + 31) * 170 + Math.sin((life.t + index * 7) / 5) * 12)
                            Rectangle { x: parent.open ? 0 : 4; width: parent.open ? 8 : 4; height: 10; color: parent.c }
                            Rectangle { x: 8; width: 2; height: 12; color: Cute.isLight ? "#6a4a8a" : "#3a1d5c" }
                            Rectangle { x: 10; width: parent.open ? 8 : 4; height: 10; color: parent.c } } }
                    Repeater { model: world.set === "colour" ? 22 : 0
                        Rectangle { required property int index
                            readonly property real fall: life.gy - life.ceil + 120
                            x: life.q(w.rnd(index + 50) * w.sw + Math.sin((life.t + index * 11) / 10) * 24 - (life.t * 0.6) % 60)
                            y: life.q(life.ceil + (w.rnd(index + 60) * fall + life.t * 1.6) % fall)
                            width: 4; height: 4; color: Presets.turned(life.k.petal || "#ffffff", Presets.now(Cute.isLight)); opacity: 0.85 } }
                    // chimney smoke (the town)
                    Repeater { model: world.set === "place" ? w.town(w.sw).filter(h => h.chim).reduce((out, h) => out.concat([0, 1, 2].map(j => ({ h: h, j: j }))), []) : []
                        Rectangle { required property var modelData
                            readonly property real age: ((life.t + modelData.j * 18) % 54) / 54
                            readonly property int rows: Math.ceil(modelData.h.bw / 12)
                            width: life.q(8 + age * 12); height: width
                            x: life.q(modelData.h.x + modelData.h.bw - 23 - width / 2 + Math.sin(age * 6) * 8 + age * 18)
                            y: life.q(life.gy - modelData.h.bh - rows * 6 - 4 - age * 90)
                            color: Presets.turned(life.k.smoke || "#ffffff", Presets.now(Cute.isLight)); opacity: 0.7 * (1 - age) } }
                    // string lights (the room)
                    Repeater { model: world.set === "clip" ? 24 : 0
                        Rectangle { required property int index
                            readonly property real px: (index + 0.5) / 24 * w.sw
                            x: life.q(px - 4); y: life.q(life.ceil + 26 + Math.sin(Math.PI * px / w.sw) * 42)
                            width: 8; height: 10; color: [Cute.pink, Cute.butter, Cute.mint, Cute.mauve][index % 4]
                            opacity: (Math.floor(life.t / 4) + index) % 4 === 0 ? 0.35 : 1 } }
                    // keys pressing down by themselves, and a few floating in the sky
                    Repeater { model: world.set === "keys" ? 6 : 0
                        Item { required property int index
                            readonly property int pick: Math.floor(w.rnd(Math.floor(life.t / 6) * 7 + index) * 400)
                            readonly property int row: pick % 4
                            readonly property int col: Math.floor(pick / 4) % Math.ceil(w.sw / 66 + 1)
                            x: -((row * 22) % 66) + col * 66; y: life.gy + 12 + row * 48
                            Rectangle { width: 58; height: 6; color: Presets.turned(life.k.ground || "#ffffff", Presets.now(Cute.isLight)) }
                            Rectangle { y: 6; width: 58; height: 34; color: Presets.turned((life.k.caps || ["#ffffff", "#ffffff", "#ffffff"])[(parent.col + parent.row) % 3], Presets.now(Cute.isLight)) } } }
                    Repeater { model: world.set === "keys" ? [["esc", 0.04, 0.24], ["tab", 0.88, 0.12], ["fn", 0.92, 0.34]] : []
                        Item { required property var modelData; required property int index
                            width: 66; height: 46
                            x: Math.round(w.sw * modelData[1]); y: life.q(life.ceil + w.frameH * modelData[2] + Math.sin((life.t + index * 25) / 10) * 10)
                            Rectangle { y: 6; width: 66; height: 40; color: Presets.turned((life.k.side || ["#ffffff", "#ffffff", "#ffffff"])[index], Presets.now(Cute.isLight)) }
                            Rectangle { width: 66; height: 38; color: Presets.turned((life.k.caps || ["#ffffff", "#ffffff", "#ffffff"])[index], Presets.now(Cute.isLight))
                                Text { anchors.centerIn: parent; text: modelData[0]; color: "#3a1f2b"; font { family: w.theme.font; pixelSize: 16 } } } } }
                    // a little moon going round the planet, and shooting stars
                    Rectangle { visible: world.set === "check"
                        readonly property real a: life.t / 22
                        width: 18; height: 18; color: Presets.turned(life.k.moonlet || "#ffffff", Presets.now(Cute.isLight))
                        x: life.q(Math.round(w.sw * 0.8 / 6) * 6 + Math.cos(a) * 150 - 9); y: life.q(life.ceil + 120 + Math.sin(a) * 34 - 9)
                        z: Math.sin(a) < 0 ? -1 : 1 }
                    Repeater { model: world.set === "check" || world.set === "hi" ? 2 : 0
                        Item { required property int index
                            readonly property real p: ((life.t + index * 90) % 180) / 180 / 0.14
                            visible: p < 1
                            x: life.q(w.sw * (0.15 + index * 0.35) + p * w.sw * 0.3); y: life.q(life.ceil + 30 + index * 40 + p * 90)
                            Repeater { model: 6
                                Rectangle { required property int index; x: -index * 8; y: -index * 2.4; width: 8; height: 4; color: "#fff6fa"; opacity: 1 - index / 6 } } } }
                }
            }

            Rectangle {                         // close-up: hovering a light peeks at it
                anchors.fill: parent
                color: w.peek === "dark" ? Qt.rgba(0.08, 0.02, 0.14, 0.55) : Qt.rgba(1, 0.96, 0.98, 0.45)
                opacity: w.peek && w.steps[w.step] === "mode" ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 220 } }
            }

            // ---- the set: a few props per chapter
            Item {
                id: set
                y: world.y + world.extra
                width: w.sw; height: w.sh
                Repeater {          // a few things per chapter; they drop in with the iris
                    model: [
                        { at: "hi", art: "door", c: 9, gx: 0.1, body: Cute.isLight ? "#ffb3cf" : Cute.mauve },
                        { at: "hi", art: "letter", c: 5, gx: 0.62, body: "#fff6fa", accent: Cute.accent },
                        { at: "place", art: "umbrella", c: 5, gx: 0.75, body: Cute.mint, accent: Cute.mint },
                        { at: "clip", art: "clipper", c: 9, gx: 0.62, body: Cute.isLight ? "#ffd0e2" : Cute.pink },
                        { at: "check", art: "chest", c: 9, gx: 0.62, body: Cute.isLight ? "#f7a8cb" : Cute.mauve, accent: Cute.butter },
                        { at: "check", art: "sparkle", c: 5, gx: 0.7, lift: 110, body: Cute.butter, accent: Cute.butter },
                        { at: "check", art: "sparkle", c: 3, gx: 0.6, lift: 140, body: Cute.butter, accent: Cute.butter }
                    ].concat(Presets.list.map((p, i) => ({ at: "colour", art: "flower", c: 7, gx: 0.5 + i * 0.06, body: Cute.butter, accent: Presets.accent(p, Cute.isLight) })))
                    PixSprite { required property var modelData
                        visible: w.steps[w.step] === modelData.at
                        art: modelData.art; c: modelData.c; body: modelData.body; accent: modelData.accent ?? Cute.accent; alive: visible
                        mood: modelData.art === "clipper" && !w.clipOn ? "sleepy" : modelData.art === "clipper" && w.clipHop > 0 ? "happy" : "awake"
                        readonly property real hopY: modelData.art === "clipper" ? w.clipHop : modelData.art === "chest" && !w.chestOpen && w.doc && Math.floor(world.drift / 4) % 4 === 0 ? 12 : 0
                        x: Math.round(w.sw * modelData.gx / 4) * 4
                        y: Math.round((w.groundY - height + 4 - (modelData.lift ?? 0) - hopY - (1 - w.propIn) * 90) / 4) * 4
                        opacity: Math.min(1, w.propIn * 3) }
                }
                Repeater { model: [["super", 0.55, 0], ["/", 0.67, 0], ["d", 0.75, 0]]
                    Item { required property var modelData
                        visible: w.steps[w.step] === "keys"
                        width: modelData[0].length > 1 ? 150 : 84; height: 76
                        x: Math.round(w.sw * modelData[1] / 4) * 4
                        y: Math.round((w.groundY - height - (1 - w.propIn) * 90) / 4) * 4
                        opacity: Math.min(1, w.propIn * 3)
                        PixBox { y: 10; width: parent.width; height: parent.height - 10; radius: 12; u: 6; color: Qt.darker(Cute.butter, 1.3); line: w.paperInk }
                        PixBox { width: parent.width; height: parent.height - 14; radius: 12; u: 6; color: Cute.butter; line: w.paperInk }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; y: 14; text: modelData[0]; color: w.paperInk; font { family: w.theme.font; pixelSize: 26 } } } }

                // knock on bun's door
                MouseArea { visible: w.steps[w.step] === "hi" && w.phase === "scene"; x: Math.round(w.sw * 0.1); y: w.groundY - 144; width: 144; height: 144; cursorShape: Qt.PointingHandCursor
                    onClicked: w.react(["who's there? oh, it's u!! hi hi", "that's my house! it's tiny inside", "knock knock!"][Math.floor(Math.random() * 3)], "knock") }
                // the chest with the checkup in it
                MouseArea { visible: w.steps[w.step] === "check" && w.phase === "scene"; x: Math.round(w.sw * 0.62); y: w.groundY - 90; width: 108; height: 90; cursorShape: Qt.PointingHandCursor; onClicked: w.openChest() }
                // the clipboard friend's snacks: click a note on the wall and it flies in
                Repeater { model: w.steps[w.step] === "clip" ? [["hello!", Cute.butter], ["todo", Cute.pink], ["a link", Cute.mint]] : []
                    Item { id: nt; required property var modelData; required property int index
                        property real f: 0
                        property bool going: false
                        Behavior on f { NumberAnimation { duration: nt.going ? 560 : 420; easing.type: nt.going ? Easing.InQuad : Easing.OutBack } }
                        onFChanged: if (going && f >= 1) { going = false; w.feed(); }
                        Connections { target: w; function onRefillChanged() { nt.f = 0; } }
                        readonly property real x0: w.sw * (0.4 + nt.index * 0.085)
                        readonly property real y0: w.groundY - 270 + (nt.index % 2) * 34
                        readonly property real tx: w.sw * 0.62 + 44
                        readonly property real ty: w.groundY - 64
                        visible: f < 0.97
                        width: Math.round(84 * (1 - f * 0.7) / 4) * 4; height: Math.round(64 * (1 - f * 0.7) / 4) * 4
                        x: Math.round((x0 + (tx - x0) * f) / 4) * 4
                        y: Math.round((y0 + (ty - y0) * f - Math.sin(Math.PI * f) * 90 - (1 - w.propIn) * 60) / 4) * 4
                        opacity: Math.min(1, w.propIn * 2)
                        PixBox { y: 4; width: parent.width; height: parent.height; radius: 4; u: 4; color: Qt.alpha("#2a1420", 0.3) }
                        PixBox { width: parent.width; height: parent.height; radius: 4; u: 4; color: nt.modelData[1]; line: w.paperInk }
                        Rectangle { visible: nt.f === 0; anchors.horizontalCenter: parent.horizontalCenter; y: -6; width: 12; height: 12; color: Cute.accent }
                        Text { visible: nt.f < 0.4; anchors.centerIn: parent; text: nt.modelData[0]; color: w.paperInk; font { family: w.theme.font; pixelSize: 15 } }
                        MouseArea { anchors.fill: parent; enabled: nt.f === 0 && w.phase === "scene"; cursorShape: Qt.PointingHandCursor
                            onClicked: { nt.going = true; nt.f = 1; Cute.sfx("tap"); } } } }
                // music notes off the piano floor
                Repeater { model: w.steps[w.step] === "keys" ? w.notesUp : []
                    PixSprite { required property var modelData
                        readonly property int age: world.drift - modelData.at
                        visible: age < 40
                        art: "note"; c: 4; body: [Cute.pink, Cute.butter, Cute.mint, Cute.mauve][modelData.c % 4]; accent: [Cute.pink, Cute.butter, Cute.mint, Cute.mauve][modelData.c % 4]
                        x: Math.round((modelData.x + Math.sin(age / 4) * 14) / 2) * 2; y: Math.round((w.bunCY - 40 - age * 5) / 2) * 2
                        opacity: age < 28 ? 1 : (40 - age) / 12 } }
                Item {                              // the key under bun's feet
                    visible: w.steps[w.step] === "keys" && w.phase === "scene" && world.drift % 6 < 3
                    readonly property var k: w.sets.keys[Cute.isLight ? "light" : "dark"]
                    x: Math.floor(w.bunCX / 66) * 66; y: w.groundY + 12
                    Rectangle { width: 58; height: 6; color: Presets.turned(parent.k.ground, Presets.now(Cute.isLight)) }
                    Rectangle { y: 6; width: 58; height: 34; color: Presets.turned(parent.k.caps[Math.floor(w.bunCX / 66) % 3], Presets.now(Cute.isLight)) } }
                Item {                              // the floor key u pressed
                    visible: w.steps[w.step] === "keys" && w.tapR >= 0 && world.drift - w.tapAt < 3
                    readonly property var k: w.sets.keys[Cute.isLight ? "light" : "dark"]
                    x: -((w.tapR * 22) % 66) + w.tapC * 66; y: w.groundY + 12 + w.tapR * 48
                    Rectangle { width: 58; height: 6; color: Presets.turned(parent.k.ground, Presets.now(Cute.isLight)) }
                    Rectangle { y: 6; width: 58; height: 34; color: Cute.butter } }

                // the map: click near home
                Item {
                    id: map
                    visible: w.steps[w.step] === "place"
                    readonly property int cell: Math.max(4, Math.floor(Math.min(w.sw * 0.46 / 64, (w.groundY - w.barH - 80) / 32) / 2) * 2)
                    width: cell * 64 + 24; height: cell * 32 + 24
                    x: Math.round((w.sw * 0.5) / 4) * 4
                    y: Math.round((w.barH + 22 - (1 - w.propIn) * 320) / 4) * 4
                    opacity: Math.min(1, w.propIn * 2)
                    PixBox { y: 6; width: parent.width; height: parent.height; radius: 10; u: 4; color: Qt.alpha("#2a1420", 0.3) }
                    PixBox { anchors.fill: parent; radius: 10; u: 4; color: "#fff6fa"; line: w.paperInk }
                    Canvas {
                        id: mapArt
                        x: 12; y: 12; width: map.cell * 64; height: map.cell * 32; renderStrategy: Canvas.Immediate
                        readonly property string key: [map.cell, Cute.isLight].join()
                        onKeyChanged: requestPaint()
                        onPaint: {
                            let g = getContext("2d"), c = map.cell; g.clearRect(0, 0, width, height);
                            g.fillStyle = Cute.isLight ? "#bfe0f7" : "#8fb0e8"; g.fillRect(0, 0, width, height);
                            g.fillStyle = Cute.isLight ? "#aad4f2" : "#82a3dc"; for (let x = 0; x < 64; x += 8) g.fillRect(x * c, 0, 2, height); for (let y = 0; y < 32; y += 8) g.fillRect(0, y * c, width, 2);
                            for (let y = 0; y < 32; y++) for (let x = 0; x < 64; x++) if (w.worldMap[y][x] === "#") {
                                g.fillStyle = y >= 29 ? "#ffffff" : Cute.isLight ? "#8fdcb8" : "#9fe0c4"; g.fillRect(x * c, y * c, c, c);
                                if (y < 31 && w.worldMap[y + 1][x] !== "#") { g.fillStyle = Cute.isLight ? "#5fc49a" : "#6fc8a4"; g.fillRect(x * c, y * c + c - 2, c, 2); }
                            }
                        }
                        MouseArea { id: mapMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.CrossCursor; enabled: w.phase === "scene"
                            onClicked: m => w.dropPin(Math.max(0, Math.min(1, m.x / width)), Math.max(0, Math.min(1, m.y / height))) }
                        Rectangle { visible: mapMouse.containsMouse; x: Math.floor(mapMouse.mouseX / map.cell) * map.cell; y: Math.floor(mapMouse.mouseY / map.cell) * map.cell; width: map.cell; height: map.cell; color: "transparent"; border { width: 2; color: Cute.accent } }
                        PixSprite { visible: w.pinX >= 0; art: "pushpin"; c: 4; body: Cute.accent; accent: Cute.accent
                            x: Math.round(w.pinX * mapArt.width - width / 2); y: Math.round(w.pinY * mapArt.height - height + 2 - (1 - w.pinT) * 70) }
                    }
                    Text { anchors { right: parent.right; rightMargin: 14; bottom: parent.bottom; bottomMargin: 14 } text: "click near home"; color: "#3a1f2b"; opacity: 0.7; font { family: w.theme.font; pixelSize: 12 } }
                }

                // bun
                PixSprite {
                    id: bun
                    readonly property var p: w.bunPlace()
                    art: w.typing && w.phase === "scene" && Math.floor(w.shown / 3) % 2 ? "wbun1" : p.wave && Math.floor(world.drift / 3) % 2 ? "wbunear" : "wbun0"
                    c: w.px; body: "#fff6fa"; accent: Cute.accent; alive: w.open
                    mood: w.party || w.note && !w.typing ? "happy" : "awake"
                    look: w.enterT < 1 && !w.closeUp ? w.dir : p.look !== null && p.look !== undefined ? p.look : w.mx >= 0 ? (w.mx < x + width * 0.25 ? -1 : w.mx > x + width * 0.75 ? 1 : 0) : 0
                    x: p.x
                    y: p.y
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        onClicked: { cheerOnce.restart(); if (w.phase === "scene") w.react(["hehe, that tickles!", "boop!", "hi again!!", "that's my ear!", "wheee"][Math.floor(Math.random() * 5)], "hop"); else Cute.sfx("hop"); } }
                }
            }

            // ---- the title: "pinxie" made of pixel clouds, same blocks and colours as the clouds in the sky, puffing in one letter at a time
            Item {
                id: sign
                visible: w.titleO > 0
                readonly property int u: 14
                readonly property var glyphs: ({
                    p: ["....", "....", "###.", "#..#", "#..#", "#..#", "###.", "#...", "#..."],
                    i: [".#", "..", "##", ".#", ".#", ".#", ".#", "..", ".."],
                    n: ["....", "....", "###.", "#..#", "#..#", "#..#", "#..#", "....", "...."],
                    x: ["....", "....", "#..#", "#..#", ".##.", "#..#", "#..#", "....", "...."],
                    e: ["....", "....", ".##.", "#..#", "####", "#...", ".###", "....", "...."] })
                readonly property var word: "pinxie".split("")
                property real k: 0
                onVisibleChanged: if (visible) { k = 0; puff.restart(); }
                NumberAnimation { id: puff; target: sign; property: "k"; from: 0; to: 1; duration: 900 }
                width: row.width; height: 9 * u + 12
                x: Math.round((w.sw - width) / 2 / 2) * 2
                y: Math.round((w.barH + Math.max(28, (w.groundY - w.barH - height) / 2 - 24) + w.titleY) / 2) * 2
                Row {
                    id: row
                    spacing: 6
                    Repeater { model: sign.word
                        Canvas { id: gl; required property string modelData; required property int index
                            readonly property var g: sign.glyphs[modelData]
                            readonly property bool shown: sign.k * 6.4 > index
                            readonly property real bob: Math.round(Math.sin(world.drift / 6 - index * 0.8) * 1.5) * 4
                            width: g[0].length * sign.u + 10; height: 9 * sign.u + 22
                            y: shown ? bob : 24
                            opacity: shown ? 1 : 0
                            Behavior on opacity { NumberAnimation { duration: 160 } }
                            renderStrategy: Canvas.Immediate
                            readonly property string key: [Cute.isLight, sign.u].join()
                            onKeyChanged: requestPaint()
                            onPaint: {
                                let c = getContext("2d"), u = sign.u, on = (r, q) => r >= 0 && r < 9 && q >= 0 && q < g[0].length && g[r][q] === "#";
                                c.clearRect(0, 0, width, height);
                                let body = "#fff3fa", shade = Cute.isLight ? "#f4c6e2" : "#e7b9e6", deep = Cute.isLight ? "#c785b8" : "#8b5a9e", m = 5;
                                let puff = (col, dx, dy) => { c.fillStyle = col;                 // a cell, puffed out with pixel-rounded corners
                                    for (let r = 0; r < 9; r++) for (let q = 0; q < g[0].length; q++) if (on(r, q)) {
                                        let x = q * u + m + dx, y = r * u + m + dy;
                                        c.fillRect(x - m, y, u + 2 * m, u); c.fillRect(x, y - m, u, u + 2 * m);
                                        c.fillRect(x - m + 2, y - m + 2, u + 2 * m - 4, u + 2 * m - 4);
                                    } };
                                puff(deep, 0, 8);                       // soft shadow under the cloud
                                puff(shade, 0, 4);                      // the cloud's shaded underside
                                puff(body, 0, 0);
                                c.fillStyle = "#ffffff";                // a little shine on the tops
                                for (let r = 0; r < 9; r++) for (let q = 0; q < g[0].length; q++) if (on(r, q) && !on(r - 1, q)) c.fillRect(q * u + m + 2, r * u + 2, u - 4, 4);
                            } } }
                }
            }

            // ---- bun's talk box and what u can do, under the ground line
            Item {
                id: stage
                visible: w.stageO > 0
                opacity: w.stageO
                width: w.lay === "side" ? w.sw * 0.52 : w.lay === "topleft" ? w.sw * 0.46 : w.lay === "bottom" ? w.sw - 96 : w.sw * 0.66
                height: talk.height + 12 + panel.height
                x: Math.round(((w.lay === "side" ? w.sw * 0.44 : w.lay === "topleft" || w.lay === "bottomleft" ? 48 : w.lay === "bottom" ? (w.sw - width) / 2 : w.sw - width - 48) + w.slideX) / 4) * 4
                y: Math.round((w.lay === "side" ? w.barH + Math.max(24, (w.frameH - height) / 2) : w.stageTop) / 4) * 4

                Item {
                    id: talk
                    readonly property bool face: w.lay !== "side"
                    readonly property real textX: face ? 26 + (height - 40) + 22 : 26
                    readonly property real textW: width - textX - 30
                    y: w.talkBelow ? panel.height + 12 : 0
                    width: parent.width; height: Math.round(Math.max(w.lay === "side" ? 80 : 128, m17.height + 48) / 4) * 4
                    Behavior on height { NumberAnimation { duration: 120 } }
                    PixBox { x: 0; y: 5; width: parent.width; height: parent.height - 4; radius: 12; u: 4; color: Qt.alpha(w.film, 0.45) }
                    PixBox { width: parent.width; height: parent.height - 4; radius: 12; u: 4; color: Cute.paper; line: w.paperInk }
                    Repeater { model: w.closeUp ? [] : [[16, 4], [12, 8], [8, 12], [4, 16]]           // the tail, up (or down) to bun
                        Item { required property var modelData; required property int index
                            x: Math.round(Math.max(24, Math.min(talk.width - 40, w.bunCX - stage.x)) / 4) * 4 - modelData[0] / 2 - 3
                            y: w.talkBelow ? talk.height - 5 + 4 * index : -4 * (index + 1) + 3
                            Rectangle { width: modelData[0] + 6; height: 4; color: w.paperInk }
                            Rectangle { x: 3; width: modelData[0]; height: 4; color: Cute.paper } } }
                    Repeater { model: w.closeUp ? [[16, 4], [12, 8], [8, 12], [4, 16]] : []      // the tail, sideways to the big bun
                        Item { required property var modelData; required property int index
                            x: -4 * (index + 1) + 3; y: 34 - modelData[0] / 2 - 3
                            Rectangle { width: 4; height: modelData[0] + 6; color: w.paperInk }
                            Rectangle { y: 3; width: 4; height: modelData[0]; color: Cute.paper } } }
                    PixBox { x: 18; y: -14; width: tag.implicitWidth + 20; height: 24; radius: 6; u: 2; color: Cute.accent; line: w.paperInk      // name tag
                        Text { id: tag; anchors.centerIn: parent; text: "bun"; color: w.paperInk; font { family: w.theme.font; pixelSize: 13 } } }
                    Item {                                                  // bun's face, like an rpg dialogue box
                        visible: talk.face
                        x: 22; y: 20; width: talk.height - 40; height: talk.height - 40
                        PixBox { anchors.fill: parent; radius: 8; u: 4; color: Qt.lighter(Cute.accent, 1.35); line: w.paperInk }
                        Item {
                            x: 4; y: 4; width: parent.width - 8; height: parent.height - 8; clip: true
                            PixSprite {
                                readonly property int cc: Math.max(4, Math.floor(parent.height / 15))
                                art: bun.art; c: cc; body: "#fff6fa"; accent: Cute.accent; alive: w.open; mood: bun.mood; look: bun.look
                                x: Math.round((parent.width - width) / 2); y: Math.round(parent.height - cc * 14.6)
                            }
                        }
                    }
                    Text { id: m17; visible: false; width: talk.textW; wrapMode: Text.Wrap; lineHeight: 1.2; text: w.say; font { family: w.theme.font; pixelSize: w.talkPx } }
                    Text { x: talk.textX; y: 22; width: talk.textW; wrapMode: Text.Wrap; lineHeight: 1.2; color: w.paperInk; text: w.say.substring(0, w.shown); font { family: w.theme.font; pixelSize: w.talkPx } }
                    Item {                                                  // ▼ when bun is done talking
                        visible: !w.typing && !w.party; x: parent.width - 28; y: parent.height - 22
                        property bool blink: false
                        Timer { running: parent.visible; interval: 420; repeat: true; onTriggered: parent.blink = !parent.blink }
                        Repeater { model: [10, 6, 2]
                            Rectangle { required property int modelData; required property int index; x: (10 - modelData) / 2; y: index * 2 + (parent.blink ? 2 : 0); width: modelData; height: 2; color: Cute.accent } } }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: w.next() }
                }

                Item {
                    id: panel
                    y: w.talkBelow ? 0 : talk.height + 12
                    width: parent.width; height: Math.max(40, [pHi, pMode, pColour, pPlace, pClip, pKeys, pCheck][w.step].height) + 32
                    Behavior on height { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                    PixBox { y: 5; width: parent.width; height: parent.height; radius: 12; u: 4; color: Qt.alpha(w.film, 0.4) }
                    PixBox { anchors.fill: parent; radius: 12; u: 4; color: Qt.alpha(Cute.base, 0.96); line: Qt.alpha(w.ink, 0.25) }
                    Item {
                        x: 18; y: 16; width: parent.width - 36; height: parent.height - 32

                        // 0: name
                        Column { id: pHi; visible: w.steps[w.step] === "hi"; width: parent.width; spacing: 12
                            Row { spacing: 8
                                Field { id: nameIn; width: 280; hint: Cute.pref("name") || "ur name"; onEnter: nameBtn.hit() }
                                Btn { id: nameBtn; text: "that's me"; tint: Cute.mint; on: !!nameIn.text.trim()
                                    onHit: { let t = nameIn.text.trim(); if (!t) return; Cute.setPref("name", t); nameIn.text = ""; w.react("hi " + t + "!! what a cute name", "ok"); keys.forceActiveFocus(); } } }
                        }
                        // 1: light or dark
                        Row { id: pMode; visible: w.steps[w.step] === "mode"; spacing: 16
                            Repeater { model: [["dark", "#482a37", "#ff8fb1", "cosy plum, easy on the eyes", "moon"], ["light", "#fff0f6", "#ff5c93", "strawberry milk, bright and sweet", "sun"]]
                                Item { id: md; required property var modelData; readonly property bool on: (modelData[0] === "light") === Cute.isLight
                                    readonly property color fg: modelData[0] === "light" ? "#3a1f2b" : "#fff2f6"
                                    width: (panel.width - 36 - 16) / 2; height: 140
                                    transform: Hop { press: mdm.pressed; high: 4 }
                                    PixBox { x: 0; y: 4; width: parent.width; height: parent.height - 4; radius: 10; u: 4; color: Qt.alpha(Cute.drop, 0.6) }
                                    PixBox { width: parent.width; height: parent.height - 4; radius: 10; u: 4; color: md.modelData[1]; line: md.on ? Cute.accent : mdm.containsMouse ? Qt.alpha(w.ink, 0.6) : Qt.alpha(w.ink, 0.25) }
                                    PixSprite { x: parent.width - width - 18; y: 16; art: md.modelData[4]; c: md.modelData[4] === "sun" ? 4 : 5; body: "#ffd98a"; accent: "#ffb38a" }
                                    Rectangle { x: 16; y: 18; width: 64; height: 8; color: md.modelData[2] }
                                    Rectangle { x: 16; y: 32; width: 120; height: 4; color: Qt.alpha(md.modelData[2], 0.5) }
                                    Rectangle { x: 16; y: 40; width: 90; height: 4; color: Qt.alpha(md.modelData[2], 0.5) }
                                    Text { x: 16; y: 62; text: md.modelData[0]; color: md.fg; font { family: w.theme.font; pixelSize: 18 } }
                                    PixBox { visible: md.on; x: 80; y: 62; width: 48; height: 22; radius: 5; u: 2; color: md.modelData[2]
                                        Text { anchors.centerIn: parent; text: "now"; color: "#3a1f2b"; font { family: w.theme.font; pixelSize: 12 } } }
                                    Text { x: 16; y: 96; width: parent.width - 32; wrapMode: Text.Wrap; text: md.modelData[3]; color: Qt.alpha(md.fg, 0.75); font { family: w.theme.font; pixelSize: 13 } }
                                    MouseArea { id: mdm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onEntered: { Cute.sfx("tick"); w.peek = md.modelData[0]; } onExited: w.peek = ""
                                        onClicked: { if (md.on) { w.react("that's the one u have now!", "tap"); return; } w.run("theme-toggle " + md.modelData[0]); w.react(md.modelData[0] === "light" ? "ooh bright! turning on the lights..." : "cosy! turning the lights down...", "on"); } } } }
                        }
                        // 2: a colour
                        Column { id: pColour; visible: w.steps[w.step] === "colour"; width: parent.width; spacing: 12
                            Row { spacing: 10
                                Repeater { model: Presets.list
                                    Item { id: pc; required property var modelData; required property int index
                                        readonly property bool on: Presets.isOn(modelData, Cute.isLight)
                                        width: (panel.width - 36 - 60) / 7; height: 96
                                        transform: Hop { press: pcm.pressed; high: 5 }
                                        property real bob: 0
                                        SequentialAnimation { running: w.steps[w.step] === "colour" && w.stageO > 0.5
                                            PauseAnimation { duration: pc.index * 60 }
                                            NumberAnimation { target: pc; property: "bob"; to: -10; duration: 110; easing.type: Easing.OutQuad }
                                            NumberAnimation { target: pc; property: "bob"; to: 0; duration: 140; easing.type: Easing.InQuad } }
                                        PixBox { anchors.fill: parent; radius: 9; u: 4; color: pc.on ? Qt.alpha(Cute.accent, 0.22) : pcm.containsMouse ? Qt.alpha(w.ink, 0.14) : w.well; line: pc.on ? Cute.accent : "transparent" }
                                        PixSprite { anchors.horizontalCenter: parent.horizontalCenter; y: 14 + Math.round(pc.bob / 5) * 5; art: "heart"; c: 6; body: Presets.accent(pc.modelData, Cute.isLight); accent: Presets.accent(pc.modelData, Cute.isLight) }
                                        Text { anchors.horizontalCenter: parent.horizontalCenter; y: 68; text: pc.modelData.name; color: w.ink; font { family: w.theme.font; pixelSize: 13 } }
                                        MouseArea { id: pcm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onEntered: Cute.sfx("tick")
                                            onClicked: { Presets.use(pc.modelData); w.splat(Presets.accent(pc.modelData, Cute.isLight)); w.react("ooh " + pc.modelData.name + "!! splat! painting everything...", "splat"); } } } } }
                        }
                        // 3: where u live
                        Column { id: pPlace; visible: w.steps[w.step] === "place"; width: parent.width; spacing: 12
                            Row { spacing: 8
                                Field { id: latIn; width: 180; hint: "lat (like 51.5)"; onEnter: lonIn.input.forceActiveFocus() }
                                Field { id: lonIn; width: 180; hint: "lon (like -0.12)"; onEnter: w.savePlace(latIn.text, lonIn.text) }
                                Btn { text: "save"; tint: Cute.mint; on: !!latIn.text && !!lonIn.text; onHit: w.savePlace(latIn.text, lonIn.text) } }
                        }
                        // 4: clipboard
                        Column { id: pClip; visible: w.steps[w.step] === "clip"; width: parent.width; spacing: 12
                            Row { spacing: 10
                                Btn { text: "yes pls"; on: w.clipOn; tint: Cute.mint; onHit: { w.run("~/.local/bin/cute-clip on"); w.react("ok! i'll remember what u copy", "on"); } }
                                Btn { text: "no thanks"; on: !w.clipOn; onHit: { w.run("~/.local/bin/cute-clip off"); w.react("ok, nothing gets kept", "off"); } } }
                        }
                        // 5: keys
                        Grid { id: pKeys; visible: w.steps[w.step] === "keys"; columns: 2; columnSpacing: 20; rowSpacing: 9
                            Repeater { model: [["super /", "all the shortcuts"], ["super d", "apps"], ["super enter", "terminal"], ["super ,", "settings"], ["super i", "island"], ["super tab", "workspaces"], ["super ctrl alt r", "when smth breaks"]]
                                Row { id: kr; required property var modelData; required property int index; spacing: 10; width: (panel.width - 56) / 2
                                    opacity: 0
                                    SequentialAnimation { running: w.steps[w.step] === "keys" && w.stageO > 0.5
                                        PropertyAction { target: kr; property: "opacity"; value: 0 }
                                        PauseAnimation { duration: 60 + kr.index * 70 }
                                        PropertyAction { target: kr; property: "opacity"; value: 1 }
                                        ScriptAction { script: Cute.sfx("tick") } }
                                    Item { width: kt.implicitWidth + 16; height: 28
                                        PixBox { y: 3; width: parent.width; height: 24; radius: 6; u: 2; color: Qt.darker(Cute.butter, 1.3) }
                                        PixBox { width: parent.width; height: 24; radius: 6; u: 2; color: Cute.butter; line: w.paperInk }
                                        Text { id: kt; x: 8; y: 3; text: kr.modelData[0]; color: w.paperInk; font { family: w.theme.font; pixelSize: 13 } } }
                                    Text { y: 4; width: kr.width - kt.implicitWidth - 26; elide: Text.ElideRight; text: kr.modelData[1]; color: w.ink; font { family: w.theme.font; pixelSize: 14 } } } }
                        }
                        // 6: checkup
                        Column { id: pCheck; visible: w.steps[w.step] === "check"; width: parent.width; spacing: 8
                            Row { visible: !w.doc; spacing: 6
                                Repeater { model: 3
                                    Rectangle { required property int index; width: 8; height: 8; color: Cute.accent
                                        opacity: (world.drift / 4 + index) % 3 < 1 ? 1 : 0.3 } } }
                            Small { visible: !!w.doc && !w.chestOpen; text: "the chest is waiting..." }
                            Repeater { model: w.doc && w.chestOpen ? w.doc.items.filter(i => i.kind !== "ok").slice(0, 3) : []
                                Item { id: ci; required property var modelData; width: parent.width; height: wt.height + wf.height + 12
                                    PixBox { anchors.fill: parent; radius: 7; u: 4; color: ci.modelData.kind === "bad" ? Qt.alpha(Cute.warn, 0.25) : w.well }
                                    PixSprite { x: 10; y: 8; art: ci.modelData.kind === "bad" ? "cross" : "sparkle"; c: 2; body: ci.modelData.kind === "bad" ? Cute.warn : Cute.butter; accent: ci.modelData.kind === "bad" ? Cute.warn : Cute.butter }
                                    Text { id: wt; x: 34; y: 5; width: parent.width - 44; wrapMode: Text.Wrap; text: ci.modelData.what; color: w.ink; font { family: w.theme.font; pixelSize: 13 } }
                                    Text { id: wf; x: 34; y: wt.y + wt.height + 1; width: parent.width - 44; wrapMode: Text.Wrap; text: ci.modelData.fix ? "→ " + ci.modelData.fix : ""; color: Qt.alpha(w.ink, 0.7); font { family: w.theme.font; pixelSize: 12 } } } }
                            Small { visible: !!w.doc && w.chestOpen; text: (w.doc ? w.doc.ok : 0) + " things are fine <3" }
                        }
                    }
                }
            }

            // paint splat (colour chapter)
            Item {
                anchors.fill: parent
                visible: w.splatT < 1
                Repeater { model: 26
                    Item { required property int index
                        readonly property real a: w.rnd(index + w.splatSeed) * Math.PI * 2
                        readonly property real dist: 160 + w.rnd(index + w.splatSeed + 7) * 760
                        readonly property int sz: Math.round((18 + w.rnd(index + w.splatSeed + 3) * 46) / 4) * 4
                        readonly property real e: 1 - Math.pow(1 - Math.min(1, w.splatT * 3.2), 3)
                        readonly property real drip: Math.max(0, w.splatT - 0.3) * 1.3
                        x: Math.round((w.splatX + Math.cos(a) * dist * e - sz / 2) / 4) * 4
                        y: Math.round((w.splatY + Math.sin(a) * dist * e * 0.6 - sz / 2) / 4) * 4
                        opacity: w.splatT < 0.6 ? 1 : (1 - w.splatT) / 0.4
                        Rectangle { width: parent.sz; height: parent.sz; color: w.splatC }
                        Rectangle { x: 4; y: -4; width: parent.sz - 8; height: 4; color: w.splatC }
                        Rectangle { x: -4; y: 4; width: 4; height: parent.sz - 8; color: w.splatC }
                        Rectangle { x: parent.sz; y: 4; width: 4; height: parent.sz - 8; color: w.splatC }
                        Rectangle { x: Math.round(parent.sz / 3 / 4) * 4; y: parent.sz; width: 8; height: Math.round(parent.drip * parent.sz * 1.4 / 4) * 4; color: w.splatC }
                        Rectangle { x: 6; y: 6; width: 8; height: 8; color: "#ffffff"; opacity: 0.5 } } }
            }

            // confetti
            Burst { id: pop1; art: "heart"; tint: Cute.accent }
            Burst { id: pop2; art: "star"; tint: Cute.butter }
            Burst { id: pop3; art: "star"; tint: Cute.mint }

            // ---- the cover between chapters, a different one each time (w.fx), drawn in whole blocks
            Canvas {
                id: iris
                anchors.fill: parent; renderStrategy: Canvas.Immediate
                visible: w.irisK < 1
                readonly property real cx: Math.round(w.bunCX / 8) * 8
                readonly property real cy: Math.round(w.bunCY / 8) * 8
                readonly property string key: [w.irisK, w.fx, w.dir].join()
                onKeyChanged: requestPaint()
                onPaint: {
                    let g = getContext("2d"), Wd = width, Hd = height, k = 1 - w.irisK, st = w.fx; g.clearRect(0, 0, Wd, Hd);
                    if (k <= 0) return;
                    g.fillStyle = String(w.film);
                    if (k >= 1) { g.fillRect(0, 0, Wd, Hd); return; }
                    let cover = (cell, f) => { for (let y = 0; y < Hd; y += cell) { let run = -1; for (let x = 0; x <= Wd; x += cell) { let on = x < Wd && f(x + cell / 2, y + cell / 2); if (on && run < 0) run = x; else if (!on && run >= 0) { g.fillRect(run, y, x - run, cell); run = -1; } } } };
                    if (st === "iris") { let r = (1 - k) * w.maxR; cover(8, (x, y) => (x - cx) * (x - cx) + (y - cy) * (y - cy) > r * r); }
                    else if (st === "heart") { let r = Math.max(1, (1 - k) * w.maxR * 0.8); cover(8, (x, y) => { let a = (x - cx) / r, b = -(y - cy) / r + 0.25, q = a * a + b * b - 1; return q * q * q - a * a * b * b * b > 0; }); }
                    else if (st === "dissolve") cover(24, (x, y) => { let h = Math.sin(x * 12.9898 + y * 78.233) * 43758.5453; return h - Math.floor(h) < k; });
                    else if (st === "wipe") cover(24, (x, y) => ((w.dir > 0 ? x : Wd - x) / Wd) * 0.8 + (Math.floor(y / 24) % 2 ? 0.04 : 0) + (y / Hd) * 0.16 < k);
                    else if (st === "blinds") { let h = Math.round(k * 48 / 4) * 4; for (let y = 0; y < Hd; y += 48) g.fillRect(0, y, Wd, h); }
                    else if (st === "diamond") {
                        let c = 48, cols = Math.ceil(Wd / c), rows = Math.ceil(Hd / c);
                        for (let j = 0; j < rows; j++) for (let i = 0; i < cols; i++) {
                            let s = Math.max(0, Math.min(1, k * 2 - (i / cols + j / rows) / 2)), rr = Math.round(s * c / 4) * 4;
                            if (rr <= 0) continue;
                            let mx = i * c + c / 2, my = j * c + c / 2;
                            for (let dy = -rr; dy < rr; dy += 4) { let hw = rr - Math.abs(dy + 2); if (hw > 0) g.fillRect(mx - hw, my + dy, hw * 2, 4); }
                        }
                    } else {                                // stairs: columns of tiles falling from the top
                        let c = 40, cols = Math.ceil(Wd / c);
                        for (let i = 0; i < cols; i++) { let d = (i % 2 ? 0.08 : 0) + i / cols * 0.25, t = Math.max(0, Math.min(1, (k - d) / 0.67)); g.fillRect(i * c, 0, c, Math.round(t * Hd / c) * c); }
                    }
                }
            }
            // ---- the curtain: fades, chapter cards, credits
            Rectangle { anchors.fill: parent; color: w.film; opacity: w.curtain; visible: opacity > 0 }
            Text {
                visible: w.prodO > 0; opacity: w.prodO; anchors.centerIn: parent
                text: "a  pinxie  production"; color: w.filmText; font { family: w.theme.font; pixelSize: 34; letterSpacing: 3 } }
            Column {
                visible: w.phase === "card"; opacity: w.cardIn
                anchors.horizontalCenter: parent.horizontalCenter; y: Math.round((w.sh / 2 - 50 + (1 - w.cardIn) * 20) / 4) * 4; spacing: 10
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: "chapter " + (w.step + 1); color: Qt.alpha(w.filmText, 0.6); font { family: w.theme.font; pixelSize: 18; letterSpacing: 2 } }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: w.titles[w.step]; color: Cute.pink; font { family: w.theme.font; pixelSize: 48 } }
                Row { anchors.horizontalCenter: parent.horizontalCenter; spacing: 8; topPadding: 8
                    Repeater { model: w.steps.length
                        Rectangle { required property int index; width: 8; height: 8; color: index <= w.step ? Cute.accent : Qt.alpha(w.filmText, 0.25) } } }
            }
            Item {                              // credits
                visible: w.phase === "credits"
                anchors.fill: parent
                Column {
                    id: roll
                    y: Math.round(w.credY / 2) * 2; width: w.sw
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: "pinxie"; color: Cute.pink; font { family: w.theme.font; pixelSize: 72 } }
                    Item { width: 1; height: 60 }
                    Repeater { model: [["starring", "bun"], ["and", Cute.pref("name") || "u"], ["set in", "a desktop near u"], ["lights", Cute.isLight ? "strawberry milk" : "cosy plum"], ["clipboard", w.clipOn ? "remembering" : "forgetting on purpose"], ["the one key to remember", "super /"], ["music and tiny sounds", "bun's little synth"], ["made with", "pixels, pink and a lot of love"]]
                        Column { required property var modelData; width: w.sw; spacing: 6
                            Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData[0]; color: Qt.alpha(w.filmText, 0.6); font { family: w.theme.font; pixelSize: 15 } }
                            Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData[1]; color: w.filmText; font { family: w.theme.font; pixelSize: 26 } }
                            Item { width: 1; height: 30 } } }
                    Item { width: 1; height: 80 }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: "the end"; color: w.filmText; font { family: w.theme.font; pixelSize: 40 } }
                }
                Text { anchors.horizontalCenter: parent.horizontalCenter; y: w.sh / 2 + 60; opacity: w.endO; text: "now go have fun!"; color: Cute.pink; font { family: w.theme.font; pixelSize: 22 } }
                PixSprite {                     // bun waves goodbye at the bottom
                    art: "wbun0"; c: 4; body: "#fff6fa"; accent: Cute.accent; mood: "happy"
                    x: Math.round(w.sw * 0.82); y: w.sh - w.barH - height - 20 - (Math.floor(world.drift / 8) % 2 ? 8 : 0) }
            }

            // ---- the black bars, with the controls of the film
            Rectangle {
                width: w.sw; height: Math.round(w.barH * w.bars); color: w.film
                Text { x: 36; anchors.verticalCenter: parent.verticalCenter; visible: w.bars > 0.9; text: "pinxie"; color: Qt.alpha(w.filmText, 0.5); font { family: w.theme.font; pixelSize: 16; letterSpacing: 2 } }
                Btn { id: skipBtn; anchors { right: parent.right; rightMargin: 36; verticalCenter: parent.verticalCenter } visible: w.bars > 0.9 && w.phase !== "credits"; dark: true; text: "skip"; onHit: w.close() }
                Btn { anchors { right: skipBtn.left; rightMargin: 10; verticalCenter: parent.verticalCenter } visible: w.bars > 0.9 && Cute.sfxVolume > 0; dark: true
                    text: w.music ? "music on" : "music off"; onHit: { w.music = !w.music; Cute.setPref("welcomeMusic", w.music); } }
            }
            Rectangle {
                y: w.sh - height; width: w.sw; height: Math.round(w.barH * w.bars); color: w.film
                visible: height > 0
                Btn { anchors { left: parent.left; leftMargin: 36; verticalCenter: parent.verticalCenter } visible: w.phase === "scene" && w.step > 0 && !w.party; dark: true; text: "back"; onHit: w.go(-1) }
                Row {
                    visible: w.phase === "scene" || w.phase === "cut"
                    anchors.centerIn: parent; spacing: 10
                    Repeater { model: w.steps.length
                        Item { id: dotI; required property int index; width: 16; height: 16; anchors.verticalCenter: parent.verticalCenter
                            PixSprite { visible: dotI.index === w.step; anchors.centerIn: parent; art: "heart"; c: 2; body: Cute.accent; accent: Cute.accent }
                            Rectangle { visible: dotI.index !== w.step; anchors.centerIn: parent; width: 8; height: 8; color: dotI.index < w.step ? Cute.accent : Qt.alpha(w.filmText, 0.3) }
                            MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor; onClicked: w.go(dotI.index - w.step) } } }
                }
                Btn { anchors { right: parent.right; rightMargin: 36; verticalCenter: parent.verticalCenter } visible: w.phase === "scene" && !w.party
                    text: w.step === w.steps.length - 1 ? "all done!" : w.step === 0 ? "let's go!" : "next"; tint: Cute.mint; on: true; dark: true; onHit: w.next() }
                Text { anchors { right: parent.right; rightMargin: 36; verticalCenter: parent.verticalCenter } visible: w.phase === "intro" || w.phase === "credits"
                    text: "enter to " + (w.phase === "intro" ? "skip ahead" : "close"); color: Qt.alpha(w.filmText, 0.45); font { family: w.theme.font; pixelSize: 13 } }
            }
        }
    }
}
