import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import qs

// The top bar as one little pixel island in the middle (setting barMode: "island").
// Small: just the workspace number, or only the dancer while music plays.
// Click it and it grows into a grid of tiles: workspaces, weather / clock / battery, the song, quick buttons.
// Opened with Super+I (or a click) it also takes the keyboard: arrows or h j k l move the little frame, Enter presses, Space = play / pause,
// 1-0 = workspace, Esc closes. The other letters do what they do with Super (`letters_`): S calendar, M music, V volume...
Item {
    id: isl
    required property var bar                  // CuteBar's Scope: workspaces, weather, battery, player...
    property color edge: Cute.mint
    property bool plain: false
    // it opens when the mouse comes over it, and closes a moment after the mouse leaves;
    // a click keeps it open ("pinned") until you click somewhere else
    property bool pinned: false
    property bool edgeHot: false                // the mouse is in the gap above it, at the very top of the screen (set by CuteBar)
    readonly property bool hot: hov.hovered || edgeHot
    onHotChanged: if (!hot) bye.restart(); else bye.stop()
    readonly property bool open: pinned || hot || bye.running
    readonly property bool busy: grow.running
    function toggle() { Cute.click(); pinned = !pinned; }
    function shut() { pinned = false; bye.stop(); }
    // ---- the keyboard (CuteBar gives it to us while pinned): `row` / `col` = the tile with the frame round it
    property int row: 0
    property int col: 0
    property int redo: 0                        // buttons were made anew (play / pause, quiet): look again where the frame is
    property bool keysOn: false                 // a key was used: show the frame
    onPinnedChanged: { if (pinned) { row = 0; col = Math.max(0, line_(0).findIndex(x => x.here)); keysOn = false; keys.forceActiveFocus(); } else keysOn = false; }
    readonly property var lanes: tileList.filter(k => ["ws", "info", "song", "quick"].includes(k))
    function line_(r) {                         // the things you can press in that row
        let k = lanes[r], kids = q => { let l = []; for (let i = 0; i < q.count; i++) l.push(q.itemAt(i)); return l; };
        return k === "ws" ? kids(roomsR) : k === "info" ? [wxT, clk, batT] : k === "song" ? (songT.p ? [songT].concat(kids(songKeys)) : [songT]) : k === "quick" ? kids(quicks) : [];
    }
    function spot() { return line_(row)[col] ?? null; }
    function midX(it) { return it.mapToItem(grid, it.width / 2, 0).x; }
    // the same letters as my Super shortcuts (keybinds.lua), without Super; h j k l move, so those four stay out
    readonly property string qs_: "qs -c overview ipc call "
    readonly property var letters_: ({
        [Qt.Key_S]: qs_ + "panel toggle calendar", [Qt.Key_M]: qs_ + "panel toggle music", [Qt.Key_V]: qs_ + "panel toggle volume", [Qt.Key_N]: qs_ + "panel toggle network", [Qt.Key_B]: qs_ + "panel toggle system",
        [Qt.Key_W]: "$HOME/.local/bin/cute-wall pick", [Qt.Key_Comma]: qs_ + "workshop toggle ''", [Qt.Key_O]: "quiet",
        [Qt.Key_C]: "$HOME/.local/bin/cute-clip toggle", [Qt.Key_D]: qs_ + "launcher toggle", [Qt.Key_Period]: qs_ + "emoji toggle", [Qt.Key_Slash]: qs_ + "keys toggle",
        [Qt.Key_Z]: "$HOME/.local/bin/focus-mode", [Qt.Key_T]: "$HOME/.local/bin/theme-toggle", [Qt.Key_E]: "$HOME/.local/bin/burrow", [Qt.Key_F]: "zen-browser", [Qt.Key_X]: "$HOME/.local/bin/dropterm" })
    readonly property var tileOf: ({ [Qt.Key_O]: "dnd", [Qt.Key_S]: "calendar", [Qt.Key_M]: "music", [Qt.Key_W]: "wall", [Qt.Key_Comma]: "workshop" })
    property string goes: ""
    Timer { id: hopT; interval: 170; onTriggered: { isl.shut(); goT.restart(); } }        // the frame hops to its tile, the island closes...
    Timer { id: goT; interval: 90; onTriggered: { let c = isl.goes; isl.goes = ""; if (c) Quickshell.execDetached(["env", "-u", "MALLOC_CONF", "-u", "__EGL_VENDOR_LIBRARY_FILENAMES", "sh", "-c", c]); } }       // ...and it opens once the keyboard is free
    function goLetter(k) {
        let c = letters_[k]; if (!c) return false;
        if (goes) return true;
        Cute.click();
        let r = lanes.indexOf("quick"), i = tileOf[k] && ready && r >= 0 ? line_(r).findIndex(x => x.modelData.act === tileOf[k]) : -1;
        if (i >= 0) { row = r; col = i; keysOn = true; mark.bump(); }
        if (c === "quiet") { bar.quiet(); return true; }                                   // that one you want to see change
        goes = c; if (i >= 0) hopT.restart(); else { shut(); goT.restart(); }
        return true;
    }
    function press(e) {
        let k = Vim.key(e, false), l = line_(row);
        if (!pinned || e.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier)) return false;
        if (k === Qt.Key_Escape) { shut(); Cute.sfx("off"); return true; }
        if (k >= Qt.Key_0 && k <= Qt.Key_9) { if (!e.isAutoRepeat) { let n = k === Qt.Key_0 ? 10 : k - Qt.Key_0; Cute.click(); if (n !== bar.here) bar.go(n); } return true; }
        if (k === Qt.Key_Space) { if (!e.isAutoRepeat && bar.player) { Cute.click(); bar.player.togglePlaying(); } return true; }
        if (k === Qt.Key_I && !e.isAutoRepeat) { shut(); Cute.sfx("off"); return true; }
        if (letters_[k]) return e.isAutoRepeat || goLetter(k);
        if (!ready || !l.length) return false;
        if (k === Qt.Key_Return || k === Qt.Key_Enter) { if (e.isAutoRepeat) return true; if (!keysOn) { keysOn = true; return true; } let it = spot(); if (it) { mark.bump(); it.hit(); } return true; }
        if (![Qt.Key_Left, Qt.Key_Right, Qt.Key_Up, Qt.Key_Down].includes(k)) return false;
        Cute.sfx("tick");
        if (!keysOn) { keysOn = true; return true; }              // the first key only shows where you are
        if (k === Qt.Key_Left || k === Qt.Key_Right) col = (col + (k === Qt.Key_Right ? 1 : -1) + l.length) % l.length;
        else {                                                    // up / down: whatever is nearest below or above
            let from = midX(spot() ?? l[0]), r = (row + (k === Qt.Key_Down ? 1 : -1) + lanes.length) % lanes.length, to = line_(r), best = 0;
            to.forEach((it, i) => { if (Math.abs(midX(it) - from) < Math.abs(midX(to[best]) - from)) best = i; });
            row = r; col = best;
        }
        return true;
    }
    readonly property bool keysHere: keys.activeFocus
    Item { id: keys; Keys.onPressed: e => { e.accepted = isl.press(e); } }
    // the tiles show only once the box has finished growing
    property bool ready: false
    onOpenChanged: { ready = false; if (open) { settle.restart(); news = ""; newsT.stop(); } else settle.stop(); }
    Timer { id: settle; interval: 300; onTriggered: isl.ready = isl.open }
    HoverHandler { id: hov }
    Timer { id: bye; interval: 350 }

    // ---- news (setting islandNews): a new song or a new letter widens the small island for a moment, like a real dynamic island
    readonly property bool newsOn: Cute.pref("islandNews") ?? true
    property string news: ""                    // "" | song | letter | quiet
    property string said: ""                    // the last news, kept while it fades away (so it never flashes something else)
    onNewsChanged: if (news) said = news
    property var letter: null
    function tell(k) { if (!newsOn || open) return; news = k; newsT.interval = k === "ws" ? 1400 : 3800; newsT.restart(); }
    Timer { id: newsT; interval: 3800; onTriggered: isl.news = "" }
    property int wsWas: bar.here
    property int wsDir: 1
    property int wsTick: 0
    property int wsLast: bar.here
    Connections { target: isl.bar; function onHereChanged() {       // a new workspace pops out for a moment
        isl.wsWas = isl.wsLast; isl.wsDir = isl.bar.here >= isl.wsLast ? 1 : -1; isl.wsLast = isl.bar.here; isl.wsTick++;
        if (isl.news !== "song" && isl.news !== "letter") isl.tell("ws"); } }      // a new workspace pops out for a moment
    Connections { target: isl.bar
        function onTrackChanged() { if (isl.bar.track && isl.bar.playing) isl.tell("song"); }
        function onLettersChanged() { if (isl.bar.letters > isl.seen && !Cute.dnd && !isl.own.includes(isl.news)) { isl.letter = Notes.list[0] ?? null; isl.tell("letter"); } isl.seen = isl.bar.letters; } }
    Connections { target: Cute; function onDndChanged() { isl.tell("quiet"); } }
    Connections { target: isl.bar; function onIslandSayChanged() { let k = isl.bar.islandSay, ex = { timer: ["bigstar", Cute.butter, "ding! it's ready", "5:00 is over"], pomo: ["tomato", Cute.warn, "break time", "5 minutes of rest"], event: ["pushpin", Cute.pink, "dentist", "in 10 mins"], low: ["heart", Cute.warn, "feed me!", "15% left"], plug: ["bolt", Cute.butter, "charging", "42%"], update: ["flower", Cute.pink, "pinxie has 3 new things", "super , → me to update"], phones: ["note", Cute.mint, "my headphones", "here! 80%"], net: ["antenna", Cute.warn, "no internet", "i'll tell u when it's back"] }[k];
            if (ex) { isl.tellOwn(k, ex[0], ex[1], ex[2], ex[3]); return; }      // test: bar islandNews timer|pomo|event|low|plug|update|phones|net (and osd, shot)
            if (k === "live" || k === "buddy") { isl.liveTest = true; isl.buddyTest = k === "buddy"; liveTestT.restart(); return; }
            if (k === "party") { isl.partyTest = true; partyT.restart(); return; }
            if (k === "osd") { Cute.osdPing = { kind: "volume", value: 60, off: false, caps: false }; return; }
            if (isl.bar.islandSay) { if (isl.bar.islandSay === "letter") isl.letter = Notes.list[0] ?? null; if (isl.bar.islandSay === "ws") { isl.wsWas = isl.bar.here - 1; isl.wsDir = 1; isl.wsTick++; } isl.tell(isl.bar.islandSay); } } }
    property int seen: bar.letters

    // ---- more news: a calendar thing soon, the oven, the battery, a pinxie update
    readonly property var own: ["timer", "pomo", "event", "low", "plug", "update", "shot", "phones", "net"]     // news a letter about the same thing shouldn't push away
    property string newsTitle: ""
    property string newsSub: ""
    property string newsArt: ""
    property color newsTint: Cute.accent
    function tellOwn(k, art, tint, title, sub) { if (!newsOn || open || (Cute.dnd && (k === "update" || k === "plug" || k === "phones"))) return;      // quiet mode: only what u asked for (timers, events, low battery)
        newsArt = art; newsTint = tint; newsTitle = title; newsSub = sub; tell(k); newsT.interval = k === "shot" ? 4200 : 5200; newsT.restart(); }
    Connections { target: Kitchen
        function onBaked(what, full) { isl.tellOwn("timer", "bigstar", Cute.butter, what ? what + " is ready!" : "ding! it's ready", Kitchen.clock(full) + " is over"); }
        function onPhaseChanged() { isl.tellOwn("pomo", "tomato", Cute.warn, Kitchen.phase === 0 ? "back to work" : "break time", Kitchen.phase === 0 ? Kitchen.plan[0] + " minutes" : Kitchen.plan[Kitchen.phase] + " minutes of rest"); } }
    property var toldEvents: ({})               // "date title time" -> told, so each thing pops once
    Timer { interval: 30000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: {
            let d = new Date(), today = Events.iso(d), mins = d.getHours() * 60 + d.getMinutes();
            for (let e of Events.on(today)) {
                if (!e.time) continue;
                let p = e.time.split(":").map(Number), left = p[0] * 60 + p[1] - mins, key = today + " " + e.time + " " + e.title;
                if (left > 0 && left <= 10 && !isl.toldEvents[key]) {
                    let t = Object.assign({}, isl.toldEvents); t[key] = true; isl.toldEvents = t;
                    isl.tellOwn("event", "pushpin", Cute.pink, e.title, "in " + left + " min" + (left > 1 ? "s" : ""));
                    break;
                }
            }
        } }
    property bool toldLow: false
    Connections { target: isl.bar
        function onChargeChanged() { if (!isl.bar.plugged && isl.bar.charge <= 0.15 && !isl.toldLow) { isl.toldLow = true; isl.tellOwn("low", "heart", Cute.warn, "feed me!", Math.round(isl.bar.charge * 100) + "% left"); } }
        function onPluggedChanged() { if (isl.bar.plugged) { isl.toldLow = false; isl.tellOwn("plug", "bolt", Cute.butter, "charging", Math.round(isl.bar.charge * 100) + "%"); } } }
    property int toldBehind: 0
    Process { id: updChk; command: ["pinxie-update", "check"]
        stdout: StdioCollector { onStreamFinished: { let j = {}; try { j = JSON.parse(text); } catch (e) { return; }
            if (j.repo && j.behind > isl.toldBehind) { isl.toldBehind = j.behind; isl.tellOwn("update", "flower", Cute.pink, "pinxie has " + j.behind + " new thing" + (j.behind > 1 ? "s" : ""), "super , → me to update"); } } } }
    Timer { interval: 120000; running: true; onTriggered: { updChk.running = true; interval = 6 * 3600000; restart(); } }     // a little after login, then every 6 hours

    // ---- the volume / brightness / caps lock pop-up shows in the island (setting islandOsd); CuteOsd.qml hands it over while the island is closed
    readonly property bool osdOn: Cute.pref("islandOsd") ?? true
    Binding { target: Cute; property: "islandOsd"; value: isl.osdOn && !isl.open; when: isl.visible }
    property var osd: ({ kind: "volume", value: 0, off: false, caps: false })
    Connections { target: Cute; function onOsdPingChanged() { if (!isl.visible || isl.open || !Cute.osdPing) return; isl.osd = Cute.osdPing; isl.news = "osd"; newsT.interval = 1500; newsT.restart(); } }

    // ---- a screenshot: its tiny picture pops out; click it to open (cute-cam's shot.sh calls  bar islandShot FILE)
    property string shotFile: ""
    Connections { target: isl.bar; function onIslandTintChanged() { if (!isl.bar.islandTint) return; isl.tintTest = isl.bar.islandTint; artPick.running = false; artPick.running = true; tintT.restart(); } }
    Connections { target: isl.bar; function onIslandPicChanged() { if (!isl.bar.islandPic) return; isl.shotFile = isl.bar.islandPic; isl.tellOwn("shot", "camera", Cute.mint, "snap! saved", "click to open it"); } }

    // ---- headphones and wifi come and go
    property bool btReady: false
    Timer { interval: 6000; running: true; onTriggered: isl.btReady = true }       // what's already connected at login stays quiet
    Instantiator { model: Bluetooth.devices
        delegate: QtObject { required property var modelData
            readonly property bool on: modelData.connected
            onOnChanged: { if (!isl.btReady) return; let ic = modelData.icon || "";
                isl.tellOwn("phones", ic.indexOf("mouse") >= 0 ? "mouse" : ic.indexOf("audio") >= 0 || ic.indexOf("head") >= 0 ? "note" : "antenna", on ? Cute.mint : Cute.mauve,
                    modelData.name || "bluetooth", on ? (modelData.batteryAvailable ? "here! " + Math.round(modelData.battery * 100) + "%" : "here!") : "bye bye"); } } }
    property string netWas: "full"
    Process { running: true; command: ["nmcli", "monitor"]
        stdout: SplitParser { onRead: l => { let m = /Connectivity is now '(\w+)'/.exec(l); if (!m) return; let c = m[1];
            if (c === "full" && isl.netWas !== "full") isl.tellOwn("net", "antenna", Cute.mint, "back online", "yay!");
            else if ((c === "none" || c === "limited") && isl.netWas === "full") isl.tellOwn("net", "antenna", Cute.warn, c === "none" ? "no internet" : "the internet is wobbly", "i'll tell u when it's back");
            isl.netWas = c; } } }

    // ---- live: a running timer, pomodoro or stopwatch stays in the small island (setting islandLive)
    readonly property bool liveOn: Cute.pref("islandLive") ?? true
    property bool liveTest: false              // bar islandNews live: a make-believe timer for 10 s
    Timer { id: liveTestT; interval: 10000; onTriggered: { isl.liveTest = false; isl.buddyTest = false; } }
    readonly property string act: liveTest ? "timer" : !liveOn ? "" : Kitchen.soon ? "timer" : Kitchen.pEnd > 0 ? "pomo" : Kitchen.t0 > 0 ? "watch" : ""
    readonly property string actArt: act === "pomo" ? (Kitchen.phase === 0 ? "tomato" : "mug") : act === "watch" ? "chick" : "egg"
    readonly property color actTint: act === "pomo" && Kitchen.phase === 0 ? Cute.warn : act === "pomo" ? Cute.mint : Cute.butter
    readonly property string actTime: liveTest ? "04:32" : act === "timer" ? Kitchen.clock(Kitchen.soon ? Math.max(0, Kitchen.soon.end - Kitchen.now) : 0) : act === "pomo" ? Kitchen.clock(Kitchen.pomoLeft) : act === "watch" ? Kitchen.clock(Kitchen.watch) : ""
    readonly property real actFrac: liveTest ? 0.6 : act === "timer" ? (Kitchen.soon ? Math.max(0, Kitchen.soon.end - Kitchen.now) / Math.max(1, Kitchen.soon.full) : 0) : act === "pomo" ? Kitchen.pomoLeft / Math.max(1, Kitchen.phaseLen) : act === "watch" ? Kitchen.watch / 1000 % 60 / 60 : 0
    property bool buddyTest: false
    readonly property bool buddy: !!act && (dancing || buddyTest) && !open          // two things at once: the timer hops into its own little bubble
    function openTimer() { Cute.click(); Quickshell.execDetached(["qs", "-c", "overview", "ipc", "call", "tools", "toggle", "timer"]); }

    // ---- a dot in the corner while something listens to the mic (peach) or films the screen (red)
    PwObjectTracker { objects: Pipewire.nodes.values.filter(n => n.isStream || !n.isSink) }
    readonly property bool micBusy: Pipewire.nodes.values.some(n => { let p = n.properties || {}; return p["media.class"] === "Stream/Input/Audio" && p["stream.capture.sink"] !== "true" && !/cava|cute-beat/i.test((p["application.name"] || "") + (p["node.name"] || "")); })
    readonly property bool castBusy: Pipewire.nodes.values.some(n => { let p = n.properties || {}; return p["media.class"] === "Video/Source" && !/^v4l2/.test(p["node.name"] || n.name || ""); })
    property bool filming: false
    Process { id: recChk; command: ["sh", "-c", "f=${XDG_CACHE_HOME:-$HOME/.cache}/cute/recording/rec_pid; [ -s \"$f\" ] && kill -0 \"$(cat \"$f\")\" 2>/dev/null && echo y"]
        stdout: StdioCollector { onStreamFinished: isl.filming = text.indexOf("y") >= 0 } }
    Timer { interval: 3000; running: true; repeat: true; onTriggered: recChk.running = true }

    // ---- the outline takes the colour of the song's cover (setting islandSongColor), kept soft so it never goes neon or muddy
    readonly property bool tintOn: Cute.pref("islandSongColor") ?? true
    property color songTint: "transparent"
    property string tintTest: ""               // bar islandTint FILE: tint from that picture for 10 s
    Timer { id: tintT; interval: 10000; onTriggered: { isl.tintTest = ""; isl.songTint = "transparent"; } }
    readonly property bool songTinted: tintOn && (bar.playing || !!tintTest) && songTint.a > 0
    property color edgeShow: songTinted ? songTint : edge
    Behavior on edgeShow { ColorAnimation { duration: 600 } }
    readonly property string artUrl: bar.player ? bar.player.trackArtUrl || "" : ""
    onArtUrlChanged: { songTint = "transparent"; if (artUrl && tintOn) { artPick.running = false; artPick.running = true; } }
    Component.onCompleted: if (artUrl && tintOn) artPick.running = true
    Process { id: artPick
        command: ["sh", "-c", "case \"$1\" in file://*) cat \"${1#file://}\";; *) curl -sfL --max-time 6 \"$1\";; esac | magick - -resize '12x12!' -depth 8 txt:- 2>/dev/null", "art", isl.tintTest ? "file://" + isl.tintTest : isl.artUrl]
        stdout: StdioCollector { onStreamFinished: isl.songTint = isl.cleanTint(text) } }
    function cleanTint(t) {
        let x = 0, y = 0, w = 0, n = 0, re = /#([0-9A-Fa-f]{6})/g, m;
        while ((m = re.exec(t)) !== null) {
            n++; let v = parseInt(m[1], 16), c = Qt.rgba((v >> 16 & 255) / 255, (v >> 8 & 255) / 255, (v & 255) / 255, 1);
            let sa = c.hsvSaturation, va = c.hsvValue; if (sa < 0.2 || va < 0.3) continue;
            let k = sa * va, a = c.hsvHue * 2 * Math.PI; x += Math.cos(a) * k; y += Math.sin(a) * k; w += k;
        }
        if (!n || w < n * 0.05) return "transparent";              // a grey cover: keep the usual colour
        let h = (Math.atan2(y, x) / (2 * Math.PI) + 1) % 1;
        if (h > 0.04 && h < 0.10) h = 0.98; else if (h >= 0.10 && h < 0.17) h = 0.15; else if (h >= 0.17 && h < 0.25) h = 0.33;      // no brown, beige or olive
        return Qt.hsva(h, Cute.isLight ? 0.45 : 0.38, Cute.isLight ? 0.9 : 0.95, 1);
    }

    // ---- seasons (setting islandSeason): snow on top in winter, fireworks on new year's eve
    readonly property bool seasonOn: Cute.pref("islandSeason") ?? true
    readonly property bool snowy: seasonOn && (now.getMonth() === 11 || now.getMonth() <= 1)
    property bool partyTest: false             // bar islandNews party: fireworks for 12 s
    Timer { id: partyT; interval: 12000; onTriggered: isl.partyTest = false }
    readonly property bool party: seasonOn && (partyTest || now.getMonth() === 11 && now.getDate() === 31 && now.getHours() >= 18 || now.getMonth() === 0 && now.getDate() === 1 && now.getHours() < 2)
    readonly property bool midnight: party && now.getMonth() === 0 && now.getHours() === 0 && now.getMinutes() < 2

    // ---- size: a pill when closed, a card when open
    readonly property real smallW: Math.ceil((news ? live.implicitWidth : peek.implicitWidth) + 28)
    readonly property real bigW: 452
    readonly property real bigH: grid.implicitHeight + 28
    property real wGo: open ? bigW : smallW
    property real hGo: open ? bigH : news ? 36 : 32
    width: Math.round(wGo / 2) * 2                    // grows in whole pixels
    height: Math.round(hGo / 2) * 2
    readonly property real extraL: bub.visible ? -bub.x : 0        // the timer bubble pokes out on the left (CuteBar's click area follows)
    // opening bounces; closing just slides shut (a bounce there looks like a hiccup)
    Behavior on wGo { NumberAnimation { id: grow; duration: isl.open ? 300 : 200; easing.type: isl.open ? Easing.OutBack : Easing.OutCubic; easing.overshoot: 1.4 } }
    Behavior on hGo { NumberAnimation { duration: isl.open ? 300 : 200; easing.type: isl.open ? Easing.OutBack : Easing.OutCubic; easing.overshoot: 1.2 } }

    property date now: new Date()
    Timer { interval: 1000; running: true; repeat: true; onTriggered: isl.now = new Date() }
    function two(n) { return String(n).padStart(2, "0"); }
    readonly property string time: two(now.getHours()) + ":" + two(now.getMinutes())

    // settings (Super + , → top bar → style)
    readonly property var smallList: Cute.pref("islandSmall") || ["ws"]                      // ws, time, weather, battery, letters
    readonly property string musicWay: Cute.pref("islandMusic") || "add"                     // add (the dancer joins), only (the dancer takes over), off
    readonly property var tileList: Cute.pref("islandTiles") || ["ws", "info", "song", "quick"]
    readonly property bool dancing: bar.playing && musicWay !== "off"
    function small(k) { return smallList.includes(k) && !(dancing && musicWay === "only"); }
    readonly property bool nothing: !["ws", "time", "weather", "battery", "letters"].some(k => smallList.includes(k))
    function tile(k) { return tileList.includes(k); }

    // ---- the box: stepped pixel corners, soft outline, hard shadow (like the bar's windows)
    PixBox { x: 0; y: 3; width: parent.width; height: parent.height; radius: isl.open ? 12 : 8; u: 2; color: Qt.alpha(Cute.crust, 0.55); z: -1 }      // its shadow, the same shape
    PixBox {
        anchors.fill: parent; radius: isl.open ? 12 : 8; u: 2
        color: Cute.isLight ? Qt.alpha("#fff6fa", 0.96) : Qt.alpha(Cute.base, 0.96)
        line: isl.plain ? "transparent" : Cute.isLight ? Qt.alpha(Qt.darker(isl.edgeShow, 1.2), isl.songTinted ? 0.75 : 0.5) : Qt.alpha(isl.edgeShow, isl.songTinted ? 0.65 : 0.4)
    }
    Rectangle { x: 10; y: 2; width: parent.width - 20; height: 2; color: Qt.alpha("#ffffff", Cute.isLight ? 0.5 : 0.06) }     // a little shine on top
    readonly property color line: isl.plain ? Cute.surface1 : Cute.isLight ? Qt.darker(isl.edgeShow, 1.2) : isl.edgeShow
    // a tiny squish when it lands open
    transform: Scale { id: squ; origin.x: isl.width / 2; origin.y: 0 }
    SequentialAnimation { id: squish
        NumberAnimation { target: squ; property: "yScale"; to: 0.97; duration: 70 } NumberAnimation { target: squ; property: "yScale"; to: 1; duration: 140; easing.type: Easing.OutBack } }
    onReadyChanged: if (ready) squish.restart()
    Repeater {                                  // snow on top (winter)
        model: isl.snowy ? [[0, 10, 4], [0.3, 6, 2], [0.55, 12, 4], [1, 8, 2]] : []
        Item { required property var modelData
            x: Math.round((28 + (isl.width - 62 - modelData[1]) * modelData[0]) / 2) * 2; y: -modelData[2] + 2; width: modelData[1]; height: modelData[2] + 2
            Rectangle { x: 2; width: parent.width - 4; height: 2; color: "#ffffff" }
            Rectangle { y: 2; width: parent.width; height: parent.height - 2; color: "#ffffff" }
            Rectangle { y: parent.height - 2; width: parent.width; height: 2; color: "#dce8fa" } } }
    Rectangle {                                 // mic / screen dot
        visible: !isl.open && (isl.micBusy || isl.castBusy || isl.filming)
        x: isl.width - 10; y: 6; width: 4; height: 4; z: 4
        color: isl.castBusy || isl.filming ? Cute.warn : Cute.peach
        SequentialAnimation on opacity { running: parent.visible; loops: Animation.Infinite; NumberAnimation { to: 0.4; duration: 900 } NumberAnimation { to: 1; duration: 900 } } }
    Item {                                      // the timer's own bubble while a song plays
        id: bub
        readonly property bool on: isl.buddy
        width: bubRow.implicitWidth + 20; height: 28; y: 2; z: -1
        property real bx: on ? -width - 6 : 0
        Behavior on bx { NumberAnimation { duration: 320; easing.type: bub.on ? Easing.OutBack : Easing.InCubic; easing.overshoot: 1.6 } }
        x: Math.round(bx / 2) * 2
        opacity: on ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 180 } }
        visible: opacity > 0
        PixBox { x: 0; y: 3; width: parent.width; height: parent.height; radius: 8; u: 2; color: Qt.alpha(Cute.crust, 0.55) }
        PixBox { anchors.fill: parent; radius: 8; u: 2; color: Cute.isLight ? Qt.alpha("#fff6fa", 0.96) : Qt.alpha(Cute.base, 0.96)
            line: isl.plain ? "transparent" : Cute.isLight ? Qt.alpha(Qt.darker(isl.edgeShow, 1.2), 0.5) : Qt.alpha(isl.edgeShow, 0.4) }
        Row { id: bubRow; anchors.centerIn: parent; spacing: 6
            PixSprite { anchors.verticalCenter: parent.verticalCenter; art: isl.actArt; c: 1; body: isl.actTint; accent: Cute.accent }
            Text { anchors.verticalCenter: parent.verticalCenter; width: Math.ceil(bubW.advanceWidth); text: isl.actTime; color: Cute.text; font { family: Cute.font; pixelSize: 13 }
                TextMetrics { id: bubW; font { family: Cute.font; pixelSize: 13 } text: isl.actTime.replace(/\d/g, "0") } } }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: isl.openTimer() }
    }
    Repeater {                                  // fireworks (new year's eve)
        model: isl.party ? 3 : 0
        Burst { id: fw; required property int index
            art: ["star", "sparkle", "heart"][index]; tint: [Cute.butter, Cute.mint, Cute.pink][index]; z: -3; pace: 85
            Timer { running: isl.party && !isl.open; repeat: true; triggeredOnStart: index === 0
                interval: (isl.midnight ? 900 : 9000) + index * (isl.midnight ? 300 : 2600)
                onTriggered: fw.go(index === 1 ? isl.width + 26 : index === 0 ? -26 : isl.width / 2 + (Math.random() - 0.5) * isl.width, index === 2 ? isl.height + 30 : 20 + Math.random() * 10, true) } } }
    Repeater {                                  // ears (settings barEars, barEarStyle); they twitch when the mouse comes by
        model: Cute.pref("barEars") && (Cute.pref("barEarStyle") || "cat") !== "none" ? [0, 1] : []
        Item {
            id: ear
            required property int modelData
            readonly property string kind: Cute.pref("barEarStyle") || "cat"
            x: modelData ? isl.width - 24 : 14; y: -7; width: 10; height: 10
            transformOrigin: Item.Bottom
            SequentialAnimation on rotation { id: twitch; running: false
                NumberAnimation { to: ear.modelData ? 14 : -14; duration: 70 } NumberAnimation { to: ear.modelData ? -6 : 6; duration: 90 } NumberAnimation { to: 0; duration: 110 } }
            Connections { target: isl; function onHotChanged() { if (isl.hot) twitch.restart(); } }
            Rectangle { visible: ear.kind === "cat"; x: 4; y: 0; width: 2; height: 2; color: isl.line }
            Rectangle { visible: ear.kind === "cat"; x: 2; y: 2; width: 6; height: 3; color: isl.line }
            Rectangle { visible: ear.kind === "cat"; x: 0; y: 5; width: 10; height: 5; color: isl.line }
            Rectangle { visible: ear.kind === "cat"; x: 4; y: 4; width: 2; height: 4; color: Cute.pink }
            Rectangle { visible: ear.kind === "bunny"; x: 3; y: 0; width: 4; height: 10; color: isl.line }
            Rectangle { visible: ear.kind === "bunny"; x: 2; y: 2; width: 6; height: 8; color: isl.line }
            Rectangle { visible: ear.kind === "bunny"; x: 4; y: 2; width: 2; height: 6; color: Cute.pink }
            Rectangle { visible: ear.kind === "bear"; x: 2; y: 2; width: 6; height: 8; color: isl.line }
            Rectangle { visible: ear.kind === "bear"; x: 0; y: 4; width: 10; height: 6; color: isl.line }
            Rectangle { visible: ear.kind === "bear"; x: 3; y: 5; width: 4; height: 3; color: Cute.pink }
        }
    }

    // ---- the pet (setting islandPet): a bunny peeking out from under the island; bobs to music, naps when you're away, pat it for a heart
    readonly property bool petOn: Cute.pref("islandPet") ?? true
    Item {
        id: pet
        visible: isl.petOn
        z: -2
        width: 18; height: 18
        x: isl.width - 40          // follows the box's own (already animated) width, so it never lags behind
        readonly property bool bob: isl.bar.playing && isl.bar.tick % 2 === 0
        y: isl.height - 8 + (bob ? -2 : 0) + (hop.running ? 0 : 0)
        property bool chew: false
        Timer { running: pet.visible; repeat: true; interval: 3000 + Math.random() * 3000; onTriggered: { pet.chew = true; unchew.restart(); } }
        Timer { id: unchew; interval: 500; onTriggered: pet.chew = false }
        PixSprite { id: bun; art: pet.chew || hop.running ? "bun1" : "bun0"; c: 2; body: Cute.isLight ? "#ffffff" : "#f6eef4"; accent: Cute.pink
            transform: Translate { id: lift } }
        SequentialAnimation { id: hop
            NumberAnimation { target: lift; property: "y"; to: 7; duration: 120; easing.type: Easing.OutQuad }
            NumberAnimation { target: lift; property: "y"; to: 0; duration: 220; easing.type: Easing.OutBounce } }
        Text { visible: ScreenTime.away && !hop.running; x: 16; y: 8; text: "z"; color: Cute.mauve; font { family: Cute.font; pixelSize: 11 }
            SequentialAnimation on y { loops: Animation.Infinite; running: parent.visible; NumberAnimation { to: 14; duration: 900 } NumberAnimation { to: 8; duration: 0 } } }
        MouseArea { anchors.fill: parent; anchors.margins: -2; cursorShape: Qt.PointingHandCursor; onClicked: { Cute.click(); hop.restart(); love.go(); } }
        // news: it hops out holding the picture (a letter, the star, the heart...)
        readonly property string holds: !isl.news || isl.open ? "" : isl.said === "net" ? "" : isl.own.includes(isl.said) ? isl.newsArt : isl.said === "letter" ? "letter" : isl.said === "song" ? "note" : ""
        onHoldsChanged: if (holds) hop.restart()
        PixSprite { visible: !!pet.holds; x: 17; y: 9; art: pet.holds || "heart"; c: 1; body: isl.said === "song" ? Cute.mauve : isl.said === "letter" ? Cute.butter : isl.newsTint; accent: Cute.accent
            transform: Translate { y: lift.y } }
        PixSprite { id: heartUp; art: "love"; c: 2; body: Cute.accent; accent: Cute.accent; x: 2; y: 18; opacity: 0
            function go() {} }
        ParallelAnimation { id: loveA
            NumberAnimation { target: heartUp; property: "y"; from: 20; to: 34; duration: 700; easing.type: Easing.OutQuad }
            SequentialAnimation { NumberAnimation { target: heartUp; property: "opacity"; to: 1; duration: 80 } PauseAnimation { duration: 350 } NumberAnimation { target: heartUp; property: "opacity"; to: 0; duration: 270 } } }
        QtObject { id: love; function go() { loveA.restart(); } }
    }

    // ---- sparkles fly out of the corners when it opens
    Repeater {
        model: 4
        PixSprite {
            id: sp
            required property int index
            art: "sparkle"; c: 2; body: [Cute.butter, Cute.pink, Cute.mint, Cute.mauve][index]; accent: body
            readonly property real sx: index % 2 ? isl.bigW - 10 : -4
            readonly property real sy: index < 2 ? -4 : isl.bigH - 10
            x: sx; y: sy; opacity: 0; z: 3
            Connections { target: isl; function onReadyChanged() { if (isl.ready) fly.restart(); } }
            ParallelAnimation { id: fly
                NumberAnimation { target: sp; property: "x"; from: sp.sx; to: sp.sx + (sp.index % 2 ? 12 : -12); duration: 520; easing.type: Easing.OutCubic }
                NumberAnimation { target: sp; property: "y"; from: sp.sy; to: sp.sy + (sp.index < 2 ? -6 : 12); duration: 520; easing.type: Easing.OutCubic }
                SequentialAnimation { NumberAnimation { target: sp; property: "opacity"; to: 1; duration: 60 } PauseAnimation { duration: 240 } NumberAnimation { target: sp; property: "opacity"; to: 0; duration: 220 } } }
        }
    }

    // ---- closed: the little row
    Row {
        id: peek
        anchors.centerIn: parent; spacing: 8
        opacity: isl.open || isl.busy || isl.news ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: 120 } }
        visible: opacity > 0
        // what shows (settings islandSmall, islandMusic): pieces when quiet; while music plays the dancer joins, or takes over
        Item {                                          // the workspace you're on, in a tiny box
            visible: isl.small("ws") || (isl.nothing && !isl.dancing)
            id: wsBox
            width: 20; height: 20; anchors.verticalCenter: parent.verticalCenter
            SequentialAnimation on scale { id: wsPop; running: false; NumberAnimation { to: 1.35; duration: 90 } NumberAnimation { to: 0.9; duration: 110 } NumberAnimation { to: 1; duration: 120 } }
            Connections { target: isl.bar; function onHereChanged() { wsPop.restart(); } }
            PixBox { anchors.fill: parent; radius: 5; u: 2; color: bar.shout[String(bar.here)] ? Cute.accent : Cute.pink }
            Text { anchors.centerIn: parent; text: bar.here; color: Cute.crust; font { family: Cute.font; pixelSize: 13 } }
        }
        Row { visible: !!isl.act && !isl.buddy; anchors.verticalCenter: parent.verticalCenter; spacing: 6        // a running timer, inline
            PixSprite { anchors.verticalCenter: parent.verticalCenter; art: isl.actArt; c: 2; body: isl.actTint; accent: Cute.accent }
            Text { anchors.verticalCenter: parent.verticalCenter; width: Math.ceil(actW.advanceWidth); text: isl.actTime; color: Cute.text; font { family: Cute.font; pixelSize: 15 }
                TextMetrics { id: actW; font { family: Cute.font; pixelSize: 15 } text: isl.actTime.replace(/\d/g, "0") } }
            Row { anchors.verticalCenter: parent.verticalCenter; spacing: 2
                Repeater { model: 5; Rectangle { required property int index; width: 4; height: 8; color: index < Math.ceil(isl.actFrac * 5) ? isl.actTint : Qt.alpha(Cute.text, 0.18) } } } }
        Text { visible: isl.small("time"); anchors.verticalCenter: parent.verticalCenter; text: isl.time; color: Cute.text; font { family: Cute.font; pixelSize: 15 } }
        Row { visible: isl.small("weather"); anchors.verticalCenter: parent.verticalCenter; spacing: 4
            PixSprite { anchors.verticalCenter: parent.verticalCenter; art: bar.sky; c: 1; body: bar.sky === "sun" ? Cute.butter : "#d8d0e0"; accent: Cute.accent }
            Text { anchors.verticalCenter: parent.verticalCenter; text: bar.wx ? Math.round(Number(bar.wx.current_temp)) + "°" : ""; color: Cute.text; font { family: Cute.font; pixelSize: 15 } } }
        Row { visible: isl.small("battery"); anchors.verticalCenter: parent.verticalCenter; spacing: 4
            PixSprite { anchors.verticalCenter: parent.verticalCenter; art: "heart"; c: 2; body: bar.plugged ? Cute.mint : bar.charge <= 0.2 ? Cute.warn : Cute.pink; accent: Cute.accent }
            Text { anchors.verticalCenter: parent.verticalCenter; text: Math.round(bar.charge * 100) + "%"; color: Cute.text; font { family: Cute.font; pixelSize: 15 } } }
        Item { visible: isl.small("letters"); width: Cute.dnd ? 14 : 6; height: 14; anchors.verticalCenter: parent.verticalCenter
            Rectangle { visible: !Cute.dnd && bar.letters > 0; anchors.centerIn: parent; width: 6; height: 6; color: Cute.butter }
            Text { visible: Cute.dnd; anchors.centerIn: parent; text: "󰂛"; color: Cute.mauve; font { family: Cute.font; pixelSize: 13 } } }
        Row {                                           // the dancer while music plays
            visible: isl.dancing; anchors.verticalCenter: parent.verticalCenter; spacing: 2; height: 14
            Repeater { model: 4
                Rectangle { required property int index; anchors.bottom: parent.bottom; width: 3
                    height: 2 + Math.round((bar.eqLive ? (bar.eq[index] ?? 0) : [0.5, 0.9, 0.3, 0.7][(index + bar.tick) % 4]) * 5) * 2
                    color: isl.songTinted ? (index % 2 ? Qt.lighter(isl.songTint, 1.12) : isl.songTint) : [Cute.accent, Cute.butter, Cute.mint, Cute.mauve][index] } }
        }
    }
    Row {
        id: live
        anchors.centerIn: parent; spacing: 8
        opacity: isl.news && !isl.open && !isl.busy ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 140 } }
        visible: opacity > 0 && !!isl.news                    // gone at once when the news ends
        Item { visible: isl.said === "song"; width: 24; height: 24; anchors.verticalCenter: parent.verticalCenter
            PixBox { anchors.fill: parent; radius: 5; u: 2; color: Cute.surface1 }
            Image { anchors { fill: parent; margins: 2 } source: isl.said === "song" && bar.player ? (bar.player.trackArtUrl || "") : ""; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(48, 48); asynchronous: true } }
        PixSprite { visible: isl.said === "letter"; anchors.verticalCenter: parent.verticalCenter; art: "letter"; c: 2; body: Cute.butter; accent: Cute.accent
            SequentialAnimation on rotation { running: isl.said === "letter"; loops: 3; NumberAnimation { to: -12; duration: 80 } NumberAnimation { to: 12; duration: 120 } NumberAnimation { to: 0; duration: 80 } } }
        Item {                                          // workspace news: the number slides into a pink box from the side you went
            visible: isl.said === "ws"; anchors.verticalCenter: parent.verticalCenter
            width: 24; height: 24; clip: true
            PixBox { anchors.fill: parent; radius: 6; u: 2; color: Cute.pink }
            Text { id: wsOld; anchors.verticalCenter: parent.verticalCenter; width: 24; horizontalAlignment: Text.AlignHCenter; text: isl.wsWas; color: Cute.crust; font { family: Cute.font; pixelSize: 15 } }
            Text { id: wsNew; anchors.verticalCenter: parent.verticalCenter; width: 24; horizontalAlignment: Text.AlignHCenter; text: bar.here; color: Cute.crust; font { family: Cute.font; pixelSize: 15 } }
            ParallelAnimation { id: wsSlide
                NumberAnimation { target: wsNew; property: "x"; from: 24 * isl.wsDir; to: 0; duration: 260; easing.type: Easing.OutBack }
                NumberAnimation { target: wsOld; property: "x"; from: 0; to: -24 * isl.wsDir; duration: 200; easing.type: Easing.InQuad } }
            Connections { target: isl; function onWsTickChanged() { wsSlide.restart(); } }
        }
        Row {                                           // and the page dots: you're the long pink one, rooms with windows are brighter
            visible: isl.said === "ws"; anchors.verticalCenter: parent.verticalCenter; spacing: 4
            Repeater {
                model: Math.min(10, Math.max(5, Math.max(...bar.mine)))
                Rectangle {
                    required property int index
                    readonly property bool here: index + 1 === bar.here
                    width: here ? 14 : 4; height: 4
                    Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }
                    color: here ? Cute.pink : (bar.rooms[index + 1] || 0) > 0 ? Qt.alpha(Cute.text, 0.6) : Qt.alpha(Cute.text, 0.2)
                }
            }
        }
        Item { visible: isl.said === "shot"; width: 38; height: 24; anchors.verticalCenter: parent.verticalCenter        // the screenshot, tiny
            PixBox { anchors.fill: parent; radius: 4; u: 2; color: Cute.mint }
            Image { anchors { fill: parent; margins: 2 } source: isl.said === "shot" && isl.shotFile ? "file://" + isl.shotFile : ""; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(80, 50); asynchronous: true; cache: false } }
        Row { visible: isl.said === "osd"; anchors.verticalCenter: parent.verticalCenter; spacing: 8        // volume, mic, brightness, caps lock
            readonly property bool bars: isl.osd.kind !== "caps"
            Text { visible: isl.osd.kind === "volume" || isl.osd.kind === "mic"; anchors.verticalCenter: parent.verticalCenter; width: 18
                text: isl.osd.kind === "mic" ? (isl.osd.off ? "󰍭" : "󰍬") : isl.osd.off || isl.osd.value === 0 ? "󰝟" : "󰕾"
                color: isl.osd.off ? Cute.overlay0 : Cute.text; font { family: Cute.font; pixelSize: 15 } }
            PixSprite { visible: isl.osd.kind === "light" || isl.osd.kind === "caps"; anchors.verticalCenter: parent.verticalCenter; art: isl.osd.kind === "light" ? "sun" : "shift"; c: isl.osd.kind === "light" ? 1 : 2
                body: Cute.butter; accent: isl.osd.kind === "light" || isl.osd.caps ? Cute.butter : Cute.overlay0 }
            Item { visible: parent.bars; width: 10 * 7 - 2; height: 14; anchors.verticalCenter: parent.verticalCenter
                Repeater { model: 10
                    Rectangle { required property int index
                        readonly property int lit: Math.ceil(Math.min(100, isl.osd.value) / 10 - 0.1)
                        readonly property bool tip: index === lit - 1
                        x: index * 7; width: 5; height: tip ? 14 : 8; y: (14 - height) / 2
                        color: index >= lit ? Qt.alpha(Cute.text, 0.18) : tip && !isl.osd.off ? Cute.text : isl.osd.off ? Cute.overlay0 : ({ volume: Cute.accent, mic: Cute.mint, light: Cute.butter })[isl.osd.kind] ?? Cute.accent } } }
            Text { anchors.verticalCenter: parent.verticalCenter; width: parent.bars ? 34 : implicitWidth; horizontalAlignment: parent.bars ? Text.AlignRight : Text.AlignLeft
                text: !parent.bars ? (isl.osd.caps ? "caps on" : "caps off") : isl.osd.off ? "off" : isl.osd.value + "%"; color: Cute.text; font { family: Cute.font; pixelSize: 13 } } }
        Text { visible: isl.said === "net"; anchors.verticalCenter: parent.verticalCenter; text: isl.netWas === "full" ? "󰖩" : "󰖪"; color: isl.newsTint; font { family: Cute.font; pixelSize: 17 } }
        PixSprite { visible: isl.own.includes(isl.said) && isl.said !== "shot" && isl.said !== "net"; anchors.verticalCenter: parent.verticalCenter; art: isl.newsArt || "heart"; c: 2; body: isl.newsTint; accent: Cute.accent
            transform: Translate { id: newsHop }
            SequentialAnimation { running: isl.own.includes(isl.said) && !!isl.news; loops: 2
                NumberAnimation { target: newsHop; property: "y"; to: -4; duration: 120 } NumberAnimation { target: newsHop; property: "y"; to: 0; duration: 220; easing.type: Easing.OutBounce } } }
        Text { visible: isl.said === "quiet"; anchors.verticalCenter: parent.verticalCenter; text: Cute.dnd ? "󰂛" : "󰂚"; color: Cute.dnd ? Cute.mauve : Cute.butter; font { family: Cute.font; pixelSize: 15 } }
        Column { visible: isl.said !== "ws" && isl.said !== "osd"; anchors.verticalCenter: parent.verticalCenter
            Text { width: Math.min(implicitWidth, 220); elide: Text.ElideRight; color: Cute.text; font { family: Cute.font; pixelSize: 13 }
                text: isl.own.includes(isl.said) ? isl.newsTitle : isl.said === "song" ? bar.track : isl.said === "letter" ? "new letter" + (isl.letter && isl.letter.app ? " from " + isl.letter.app : "") : Cute.dnd ? "shh, quiet time" : "letters are back on" }
            Text { visible: isl.said === "song" || (isl.own.includes(isl.said) && !!isl.newsSub); width: Math.min(implicitWidth, 220); elide: Text.ElideRight; color: Cute.subtext; font { family: Cute.font; pixelSize: 11 }
                text: isl.own.includes(isl.said) ? isl.newsSub : bar.player ? bar.player.trackArtist || "" : "" } }
        Row { visible: isl.said === "song"; anchors.verticalCenter: parent.verticalCenter; spacing: 2; height: 14
            Repeater { model: 4
                Rectangle { required property int index; anchors.bottom: parent.bottom; width: 3
                    height: 2 + Math.round((bar.eqLive ? (bar.eq[index] ?? 0) : [0.5, 0.9, 0.3, 0.7][(index + bar.tick) % 4]) * 5) * 2
                    color: [Cute.accent, Cute.butter, Cute.mint, Cute.mauve][index] } } }
    }
    // small island: click = open and stay, scroll = next / previous workspace, right click = quiet mode, middle click = pause the song
    MouseArea {
        anchors.fill: parent; enabled: !isl.pinned; z: -0.5; cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        property int sum: 0
        onClicked: e => {
            if (e.button === Qt.RightButton) isl.bar.quiet();
            else if (e.button === Qt.MiddleButton) { if (isl.bar.player) { Cute.click(); isl.bar.player.togglePlaying(); } }
            else if (isl.news === "shot" && isl.shotFile) { Cute.click(); Quickshell.execDetached(["xdg-open", isl.shotFile]); isl.news = ""; }
            else isl.toggle();
        }
        onWheel: e => { if (isl.open) return; sum += e.angleDelta.y; if (Math.abs(sum) >= 120) { let n = Math.max(1, Math.min(10, isl.bar.here + (sum > 0 ? -1 : 1))); sum = 0; if (n !== isl.bar.here) isl.bar.go(n); } }
    }

    // ---- open: the grid of tiles
    Item { anchors.fill: parent; clip: true          // nothing pokes out of the box while it grows or shrinks
    Item {
        id: grid
        x: 14; y: 14; width: isl.bigW - 28
        // the rows stack in the order of the setting islandTiles (Super + , → top bar → layout)
        readonly property int spacing: 8
        readonly property var rows: ({ ws: wsBar, info: infoRow, song: songT, quick: quickRow })
        function rowY(k) { let y = 0; for (let r of isl.tileList) { if (r === k) return y; let it = rows[r]; if (it) y += it.height + spacing; } return 0; }
        implicitHeight: { let h = 0, n = 0; for (let r of isl.tileList) { let it = rows[r]; if (it) { h += it.height; n++; } } return h + Math.max(0, n - 1) * spacing; }
        opacity: isl.ready ? 1 : 0
        Behavior on opacity { enabled: isl.ready; NumberAnimation { duration: 140 } }      // fades in; gone at once on closing
        visible: isl.ready

        // workspaces: a track with every number spaced evenly; a pink pill slides to the one you're on,
        // a tiny dot under a number = it has windows; one that wants you blinks pink
        Item {
            id: wsBar
            visible: isl.tile("ws"); y: grid.rowY("ws")
            width: parent.width; height: 34
            readonly property int count: Math.min(10, Math.max(5, Math.max(...bar.mine)))
            readonly property real step: width / count
            PixBox { anchors.fill: parent; radius: 8; u: 2; color: Cute.isLight ? Qt.alpha(Cute.accent, 0.08) : Qt.alpha(Cute.surface1, 0.55) }
            PixBox {                                    // the pill
                x: (bar.here - 1) * wsBar.step + 4; y: 4; width: wsBar.step - 8; height: parent.height - 8; radius: 6; u: 2
                color: Cute.pink; visible: bar.here <= wsBar.count
                Behavior on x { NumberAnimation { duration: 260; easing.type: Easing.OutBack; easing.overshoot: 1.2 } }
            }
            Repeater {
                id: roomsR; onItemAdded: isl.redo++
                model: wsBar.count
                Item {
                    id: room
                    signal hit()
                    onHit: { Cute.click(); if (!room.here) bar.go(room.n); }
                    required property int index
                    readonly property int n: index + 1
                    readonly property bool here: n === bar.here
                    readonly property bool used: (bar.rooms[n] || 0) > 0
                    readonly property bool calls: !!bar.shout[String(n)]
                    x: index * wsBar.step; width: wsBar.step; height: wsBar.height
                    Text { anchors.centerIn: parent; anchors.verticalCenterOffset: room.used && !room.here ? -2 : 0; text: room.n
                        color: room.here ? Cute.crust : room.calls ? Cute.accent : room.used ? Cute.text : Qt.alpha(Cute.text, rm.containsMouse ? 0.6 : 0.3)
                        font { family: Cute.font; pixelSize: 15 } }
                    Rectangle { visible: room.used && !room.here; anchors.horizontalCenter: parent.horizontalCenter; y: parent.height - 9; width: 4; height: 2; color: room.calls ? Cute.accent : Cute.pink }
                    SequentialAnimation on opacity { running: room.calls && !room.here; loops: Animation.Infinite; NumberAnimation { to: 0.35; duration: 400 } NumberAnimation { to: 1; duration: 400 } }
                    MouseArea { id: rm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { Cute.click(); bar.go(room.n); }
                        property int sum: 0
                        onWheel: e => { sum += e.angleDelta.y; if (Math.abs(sum) >= 120) { let m = Math.max(1, Math.min(10, bar.here + (sum > 0 ? -1 : 1))); sum = 0; if (m !== bar.here) bar.go(m); } } }
                }
            }
        }

        // weather, clock, battery
        Row {
            id: infoRow
            visible: isl.tile("info"); y: grid.rowY("info")
            spacing: 8

            Tile {                                      // weather: it rains / snows / shines inside the tile; click for today's high & low, then tomorrow
                id: wxT
                width: 128; height: 84; clip: true
                tint: bar.sky === "sun" ? Cute.butter : bar.sky === "moon" ? Cute.mauve : "#8fb4e8"
                property int page: 0
                onHit: { Cute.click(); page = (page + 1) % 3; }
                readonly property var day: bar.wx && bar.wx.forecast ? bar.wx.forecast[page === 2 ? 1 : 0] : null
                Repeater {                              // falling bits
                    model: ["rain", "storm", "snow"].includes(bar.sky) ? 9 : 0
                    Rectangle {
                        required property int index
                        readonly property bool snow: bar.sky === "snow"
                        width: 2; height: snow ? 2 : 6; color: Qt.alpha(snow ? "#ffffff" : "#9fc0f0", 0.5)
                        x: 6 + index * 13 + (index % 2) * 5
                        NumberAnimation on y { running: isl.ready; loops: Animation.Infinite; from: -10 - index * 7; to: 90; duration: (snow ? 2600 : 900) + (index % 3) * 260 }
                    }
                }
                PixSprite { id: wxPic; x: 12; y: 16; art: bar.sky; c: 3; body: bar.sky === "sun" ? Cute.butter : Cute.isLight ? "#9fb7d9" : "#d8d0e0"; accent: Cute.accent
                    SequentialAnimation on y { running: isl.ready; loops: Animation.Infinite; NumberAnimation { to: 13; duration: 1100; easing.type: Easing.InOutSine } NumberAnimation { to: 16; duration: 1100; easing.type: Easing.InOutSine } } }
                Column { x: 62; y: 14; spacing: 1
                    Text { text: wxT.page === 0 ? (bar.wx ? Math.round(Number(bar.wx.current_temp)) + "°" : "--") : wxT.day ? Math.round(Number(wxT.day.max)) + "°" : "--"; color: Cute.text; font { family: Cute.font; pixelSize: 21 } }
                    Text { text: wxT.page === 0 ? (({ sun: "sunny", moon: "clear", cloud: "cloudy", rain: "rainy", storm: "storm!", snow: "snowy" })[bar.sky] ?? "") : wxT.day ? "low " + Math.round(Number(wxT.day.min)) + "°" : ""; color: Cute.subtext; font { family: Cute.font; pixelSize: 12 } } }
                Row { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 8 } spacing: 4
                    Repeater { model: 3; Rectangle { required property int index; width: index === wxT.page ? 8 : 4; height: 4; color: index === wxT.page ? Cute.accent : Qt.alpha(Cute.text, 0.25) } } }
                Text { anchors { right: parent.right; rightMargin: 8; bottom: parent.bottom; bottomMargin: 5 } visible: wxT.page > 0; text: wxT.page === 1 ? "today" : "tmrw"; color: Cute.subtext; font { family: Cute.font; pixelSize: 10 } }
            }

            Tile {                                      // clock: the sun (or moon) walks across a little sky from sunrise to sunset; click for seconds
                id: clk
                width: 152; height: 84
                tint: Cute.pink
                property bool secs: false
                onHit: { Cute.click(); secs = !secs; }
                function mins(t) { let a = String(t || "").split(":"); return a.length < 2 ? -1 : Number(a[0]) * 60 + Number(a[1]); }
                readonly property var today: bar.wx && bar.wx.forecast ? bar.wx.forecast[0] : null
                readonly property real rise: today ? mins(today.sunrise) : 360
                readonly property real set: today ? mins(today.sunset) : 1080
                readonly property real nowM: isl.now.getHours() * 60 + isl.now.getMinutes()
                readonly property bool day: nowM >= rise && nowM < set
                readonly property real f: day ? (nowM - rise) / (set - rise) : ((nowM - set + 1440) % 1440) / (1440 - (set - rise))
                Text { anchors.horizontalCenter: parent.horizontalCenter; y: 8; text: isl.time + (clk.secs ? ":" + isl.two(isl.now.getSeconds()) : ""); color: Cute.text; font { family: Cute.font; pixelSize: 24 } }
                Text { anchors.horizontalCenter: parent.horizontalCenter; y: 37; text: ["sun", "mon", "tue", "wed", "thu", "fri", "sat"][isl.now.getDay()] + " " + isl.now.getDate() + " " + ["jan", "feb", "mar", "apr", "may", "jun", "jul", "aug", "sep", "oct", "nov", "dec"][isl.now.getMonth()]
                    color: Cute.accent; font { family: Cute.font; pixelSize: 12 } }
                Item { x: 14; y: 58; width: parent.width - 28; height: 16           // the little sky path
                    Repeater { model: 16; Rectangle { required property int index; x: index * (parent.width / 16) + 2; y: 12 - Math.round(Math.sin(index / 15 * Math.PI) * 8 / 2) * 2; width: 2; height: 2; color: Qt.alpha(Cute.text, 0.22) } }
                    PixSprite { x: clk.f * (parent.width - width); y: 12 - Math.round(Math.sin(clk.f * Math.PI) * 8 / 2) * 2 - 5; art: clk.day ? "sun" : "moon"; c: 1; body: clk.day ? Cute.butter : Cute.mauve; accent: Cute.mauve } }
            }

            Tile {                                      // battery: the heart beats (faster when it's hungry); click for how long it lasts
                id: batT
                width: 128; height: 84
                tint: bar.plugged ? Cute.mint : bar.charge <= 0.2 ? Cute.warn : Cute.peach
                property bool more: false
                onHit: { Cute.click(); more = !more; }
                Item { id: heartBox; x: 14; anchors.verticalCenter: parent.verticalCenter; width: 28; height: 28
                    SequentialAnimation on scale { running: isl.ready; loops: Animation.Infinite
                        NumberAnimation { to: 1.18; duration: 110 } NumberAnimation { to: 1; duration: 140 } NumberAnimation { to: 1.1; duration: 100 } NumberAnimation { to: 1; duration: 160 }
                        PauseAnimation { duration: bar.charge <= 0.2 && !bar.plugged ? 250 : 800 } }
                    PixSprite { art: "heart"; c: 4; body: Cute.surface1; accent: Cute.surface1 }
                    Item { y: Math.round(28 * (1 - bar.charge) / 4) * 4; width: 28; height: 28 - y; clip: true
                        PixSprite { y: -parent.y; art: "heart"; c: 4; body: bar.plugged ? Cute.mint : bar.charge <= 0.2 ? Cute.warn : Cute.pink; accent: Cute.accent } } }
                PixSprite { visible: bar.plugged; x: 36; y: 14; art: "bolt"; c: 2; body: Cute.butter; accent: Cute.butter
                    SequentialAnimation on opacity { running: bar.plugged && isl.ready; loops: Animation.Infinite; NumberAnimation { to: 0.3; duration: 500 } NumberAnimation { to: 1; duration: 500 } } }
                Column { x: 54; anchors.verticalCenter: parent.verticalCenter; spacing: 1
                    readonly property var b: bar.bat
                    Text { text: Math.round(bar.charge * 100) + "%"; color: Cute.text; font { family: Cute.font; pixelSize: 21 } }
                    Text { color: Cute.subtext; font { family: Cute.font; pixelSize: 12 }
                        text: !batT.more ? (bar.plugged ? "charging" : bar.charge <= 0.2 ? "feed me!" : "on battery")
                            : parent.b && bar.plugged && parent.b.timeToFull ? "full " + bar.span(parent.b.timeToFull) : parent.b && !bar.plugged && parent.b.timeToEmpty ? bar.span(parent.b.timeToEmpty) + " left" : "all good" } }
            }
        }

        // the song: the cover bops to the beat; click the bar under it to jump; scroll for louder / softer
        Tile {
            id: songT
            visible: isl.tile("song"); y: grid.rowY("song")
            width: grid.width; height: 84
            tint: Cute.mauve
            onHit: { isl.shut(); Panels.toggle("music"); }
            onRolled: s => Quickshell.execDetached(["wpctl", "set-volume", "-l", "1", "@DEFAULT_AUDIO_SINK@", s > 0 ? "5%+" : "5%-"])
            readonly property var p: bar.player
            property real pos: 0
            readonly property real len: p && p.lengthSupported ? Math.max(0, p.length) : 0
            Timer { running: isl.ready && !!songT.p; repeat: true; interval: 1000; triggeredOnStart: true; onTriggered: songT.pos = songT.p ? songT.p.position : 0 }
            Item { x: 10; y: 10; width: 50; height: 50
                scale: 1 + (bar.playing && bar.eqLive ? (bar.eq[0] ?? 0) * 0.08 : 0)
                PixBox { anchors.fill: parent; radius: 6; u: 2; color: Cute.surface1 }
                Image { anchors { fill: parent; margins: 3 } source: songT.p ? (songT.p.trackArtUrl || "") : ""; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(96, 96); visible: status === Image.Ready }
                PixSprite { anchors.centerIn: parent; visible: !songT.p || !songT.p.trackArtUrl; art: "note"; c: 3; body: Cute.subtext; accent: Cute.subtext } }
            Column { x: 72; y: 14; width: parent.width - 72 - 120; spacing: 3
                Text { width: parent.width; elide: Text.ElideRight; text: bar.track || "nothing playing"; color: Cute.text; font { family: Cute.font; pixelSize: 15 } }
                Text { width: parent.width; elide: Text.ElideRight; text: songT.p ? (songT.p.trackArtist || "") : ""; color: Cute.subtext; font { family: Cute.font; pixelSize: 12 } } }
            Row { visible: !!songT.p; anchors { right: parent.right; rightMargin: 10 } y: 12; spacing: 6
                Repeater { id: songKeys; onItemAdded: isl.redo++; model: [["󰒮", "prev"], [bar.playing ? "󰏤" : "󰐊", "play"], ["󰒭", "next"]]
                    Tile { id: pb; required property var modelData; width: 32; height: 32; hue: modelData[1] === "play" ? Cute.pink : "transparent"
                        onHit: { if (modelData[1] === "prev") songT.p.previous(); else if (modelData[1] === "next") songT.p.next(); else songT.p.togglePlaying(); }
                        Text { anchors.centerIn: parent; text: pb.modelData[0]; color: pb.filled ? Cute.crust : Cute.text; font { family: Cute.font; pixelSize: 15 } } } } }
            Item {                                      // the song bar is the visualizer: its blocks dance to the song (cava), the played part in colour; a heart walks along; click to jump
                id: track
                visible: songT.len > 0
                x: 72; y: 52; width: parent.width - 84; height: 24
                readonly property int blocks: Math.max(0, Math.floor(width / 6))
                readonly property real f: songT.len ? Math.min(1, songT.pos / songT.len) : 0
                readonly property int base: 14          // the blocks stand on this line
                function lvl(i) {                       // spread the few cava bands smoothly along the bar
                    let k = bar.eqBars, t = i / Math.max(1, blocks - 1) * (k - 1), a = Math.floor(t), b = Math.min(k - 1, a + 1), q = t - a;
                    let g = j => bar.eqLive ? (bar.eq[j] ?? 0) : [0.5, 0.9, 0.3, 0.7][(j + bar.tick) % 4];
                    return g(a) * (1 - q) + g(b) * q;
                }
                Repeater { model: track.blocks
                    Rectangle { required property int index
                        readonly property int hgt: bar.playing ? 4 + Math.round(track.lvl(index) * 5) * 2 : 4
                        x: index * 6; y: track.base - hgt; width: 4; height: hgt
                        color: index / track.blocks < track.f ? (isl.songTinted ? (Math.floor(index / 4) % 2 ? Qt.lighter(isl.songTint, 1.12) : isl.songTint) : [Cute.accent, Cute.butter, Cute.mint, Cute.mauve][Math.floor(index / 4) % 4]) : Qt.alpha(Cute.text, 0.18) } }
                PixSprite { x: Math.round(track.f * (track.width - 8)); y: track.base + 2; art: "love"; c: 1; body: Cute.accent; accent: Cute.accent }
                MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor
                    onClicked: e => { if (songT.p && songT.p.canSeek && songT.len) { let s = Math.max(0, Math.min(songT.len - 1, (e.x - 4) / track.width * songT.len)); songT.p.position = s; songT.pos = s; Cute.click(); } } }
            }
        }

        // quick buttons: just pictures; letters carries a little count
        Row {
            id: quickRow
            visible: isl.tile("quick"); y: grid.rowY("quick")
            spacing: 6
            Repeater {
                id: quicks; onItemAdded: isl.redo++
                model: [
                    { icon: Cute.dnd ? "󰂛" : "󰂚", c: Cute.butter, on: Cute.dnd, act: "dnd" },
                    { icon: "󰃭", c: Cute.mint, on: false, act: "calendar" },
                    { icon: "󰝚", c: Cute.accent, on: false, act: "music" },
                    { icon: "󰸉", c: "#8fb4e8", on: false, act: "wall" },
                    { icon: "󰒓", c: Cute.mauve, on: false, act: "workshop" }
                ]
                Tile {
                    id: qb
                    required property var modelData
                    width: Math.floor((grid.width - 24) / 5); height: 40; hue: modelData.on ? Cute.mauve : "transparent"; tint: modelData.c
                    onHit: {
                        let a = modelData.act;
                        if (a === "dnd") { bar.quiet(); return; }
                        isl.shut();
                        if (a === "workshop") Quickshell.execDetached(["qs", "-c", "overview", "ipc", "call", "workshop", "toggle", "bar"]);
                        else if (a === "wall") Quickshell.execDetached(["qs", "-c", "overview", "ipc", "call", "workshop", "toggle", "wallpaper"]);
                        else Panels.toggle(a);
                    }
                    Text { anchors.centerIn: parent; text: qb.modelData.icon; color: qb.filled ? Cute.crust : qb.hovered ? qb.modelData.c : Cute.text; font { family: Cute.font; pixelSize: 19 }
                        scale: qb.hovered ? 1.2 : 1; Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutBack } } }
                    Rectangle { visible: qb.modelData.act === "dnd" && bar.letters > 0 && !Cute.dnd; anchors { right: parent.right; top: parent.top; margins: 5 }
                        width: Math.max(14, cnt.implicitWidth + 6); height: 14; color: Cute.accent
                        Text { id: cnt; anchors.centerIn: parent; text: bar.letters > 99 ? "99" : bar.letters; color: Cute.crust; font { family: Cute.font; pixelSize: 10 } } }
                }
            }
        }
        Item {                          // the frame that hops from tile to tile (keyboard)
            id: mark
            readonly property Item on: isl.keysOn && isl.ready && isl.pinned && isl.redo >= 0 ? isl.spot() : null
            readonly property point at: { if (!on) return Qt.point(0, 0); let p = on, x = 0, y = 0; while (p && p !== grid) { x += p.x; y += p.y; p = p.parent; } return Qt.point(x, y); }      // follows the rows by itself
            visible: !!on; z: 9
            property real mx: at.x - 2
            property real my: at.y - 2
            property real mw: (on ? on.width : 40) + 4
            property real mh: (on ? on.height : 40) + 4
            Behavior on mx { enabled: mark.settled; NumberAnimation { duration: 130; easing.type: Easing.OutCubic } } Behavior on my { enabled: mark.settled; NumberAnimation { duration: 130; easing.type: Easing.OutCubic } }
            Behavior on mw { enabled: mark.settled; NumberAnimation { duration: 130; easing.type: Easing.OutCubic } } Behavior on mh { enabled: mark.settled; NumberAnimation { duration: 130; easing.type: Easing.OutCubic } }
            x: Math.round(mx / 2) * 2; y: Math.round(my / 2) * 2; width: Math.round(mw / 2) * 2; height: Math.round(mh / 2) * 2
            property bool settled: false        // appears in place, glides only after that
            onVisibleChanged: if (visible) setl.restart(); else settled = false
            Timer { id: setl; interval: 40; onTriggered: mark.settled = mark.visible }
            property bool down: false
            function bump() { down = true; upT.restart(); }
            Timer { id: upT; interval: 110; onTriggered: mark.down = false }
            readonly property color ink: Cute.isLight ? Cute.accent : Cute.butter
            Repeater { model: 4; Item {         // four pixel corners
                required property int index
                readonly property bool r_: index % 2 === 1
                readonly property bool b_: index > 1
                readonly property int in_: mark.down ? 2 : 0
                x: r_ ? mark.width - 10 - in_ : in_; y: b_ ? mark.height - 10 - in_ : in_; width: 10; height: 10
                Rectangle { y: parent.b_ ? 8 : 0; width: 10; height: 2; color: mark.ink } Rectangle { x: parent.r_ ? 8 : 0; width: 2; height: 10; color: mark.ink } } }
            PixSprite { art: "love"; c: 1; body: mark.ink; accent: mark.ink; x: Math.round(mark.width / 2 - width / 2); y: -4 + (isl.bar.tick % 2 ? 0 : -2) }
        }
    }
    }
}
