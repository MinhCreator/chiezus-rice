// My own top bar (replaces Serpantinum's). Switch between the two with:  cute-bar on | off
// Left: Pac-Man eats his way to the workspace you're on (only the ones with windows), ghosts are Alt+Z / A / X, then the song.
// Middle: weather, the clock on hover. Right: tray, notifications, battery (the rest has hotkeys).
// Beside the tray lives Mochi the capybara: naps when I'm away, runs when the processor is busy, frets when the battery is low.
// Super+Alt+B hides it:  qs -c overview ipc call bar autohide
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Mpris
import Quickshell.Services.SystemTray
import Quickshell.Services.UPower

Scope {
    id: bar
    property var player: null               // the one the music panel shows
    property bool on: false
    property bool autohide: false

    FileView {
        id: conf
        path: Quickshell.shellPath("bar.json")
        watchChanges: true
        onFileChanged: reload()
        onLoaded: try { let j = JSON.parse(text()); bar.on = j.on !== false; bar.autohide = j.autohide === true; } catch (e) { bar.on = true; }
        onLoadFailed: bar.on = true
    }
    IpcHandler {
        target: "bar"
        function autohide(): void { bar.autohide = !bar.autohide; conf.setText(JSON.stringify({ on: bar.on, autohide: bar.autohide }) + "\n"); }
        function island(): void { bar.islandTap++; }
        function islandTint(file: string): void { bar.islandTint = ""; bar.islandTint = file; }      // test: the island takes its colour from that picture for 10 s
        function islandShot(file: string): void { bar.islandPic = ""; bar.islandPic = file; }      // a new screenshot (cute-cam's shot.sh): its tiny picture pops out of the island
        function islandNews(kind: string): void { bar.islandSay = ""; bar.islandSay = kind; }      // song | letter | quiet: shows that news on the island, for testing      // opens / closes the island (island mode), like a click
        function look(name: string): void { bar.peek = name; }      // opens a label as if the mouse was there ("" = none), for testing
        function pet(mood: string): string { bar.petTest = mood; return bar.petMood + " (cpu " + Math.round(bar.cpu * 100) + "%)"; }      // show a mood: nap / run / worry / "" = live, for testing
        function quiet(): void { bar.quiet(); }
        function tray(n: int): void { bar.trayAsk(n); }             // menu of the nth tray icon, again = close
        function go(n: int): void { bar.go(n); }
        function secret(name: string): void { bar.peekaboo(name); }
        function status(): string { return JSON.stringify({ on: bar.on, autohide: bar.autohide, here: bar.here, rooms: bar.rooms, secret: bar.secret, secretOpen: bar.secretOpen, island: bar.islandNow }); }
    }
    property string peek: ""
    property string islandNow: ""           // open | open, keys | closed (for testing: bar status)
    property int islandTap: 0               // ipc bar island
    property string islandTint: ""          // ipc bar islandTint
    property string islandPic: ""           // ipc bar islandShot
    property string islandSay: ""           // ipc bar islandNews
    signal trayAsk(int n)
    // Super+O: do not disturb on/off; the bell says so for a moment
    property bool ring: false
    Timer { id: ringOff; interval: 2200; onTriggered: bar.ring = false }
    function quiet() { Cute.sfx(Cute.dnd ? "on" : "off"); Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/cute-set", "dnd", Cute.dnd ? "off" : "on"]); ring = true; ringOff.restart(); }

    // ---- workspaces ----
    property int here: 1
    property var rooms: ({})                // id -> number of windows
    property var secret: ({})               // special workspace -> number of windows
    property string secretOpen: ""
    property var shout: ({})                // workspace name ("3", "special:z") -> true while a window there wants attention
    Process {                               // an app asked for attention: find its workspace
        id: who
        property string addr: ""
        command: ["hyprctl", "-j", "clients"]
        stdout: StdioCollector {
            onStreamFinished: {
                let cs; try { cs = JSON.parse(text); } catch (e) { return; }
                let c = cs.find(x => x.address === "0x" + who.addr || x.address === who.addr); if (!c) return;
                let n = String(c.workspace.name);
                if (n === String(bar.here) || n === "special:" + bar.secretOpen) return;      // you're already looking at it
                let o = Object.assign({}, bar.shout); o[n] = true; bar.shout = o;
            }
        }
    }
    function calm(n) { if (bar.shout[n]) { let o = Object.assign({}, bar.shout); delete o[n]; bar.shout = o; } }
    onHereChanged: calm(String(here))
    onSecretOpenChanged: if (secretOpen) calm("special:" + secretOpen)
    // a slow tick for the little idle animations (ghosts float, weather moves); only while the bar shows
    property int tick: 0
    Timer { running: bar.on; repeat: true; interval: 350; onTriggered: bar.tick = (bar.tick + 1) % 1200 }
    // only workspaces with windows, plus the one you're on (as text, so the dots aren't rebuilt when nothing changed)
    // which workspaces the bar shows (setting barWsCount): 0 = the ones in use (+ where you are), 5 or 10 = always that many, so they never jump around
    readonly property int wsCount: Cute.pref("barWsCount") || 0
    readonly property string mineKey: { let used = Object.keys(rooms).map(Number).filter(k => rooms[k] > 0 && k !== here).concat([here]);
        if (wsCount) for (let i = 1; i <= wsCount; i++) if (!used.includes(i)) used.push(i);
        return used.sort((a, b) => a - b).join(); }
    readonly property var mine: mineKey.split(",").map(Number)
    Process {
        id: look
        property bool again: false
        command: ["sh", "-c", "printf '{\"w\":'; hyprctl -j workspaces; printf ',\"m\":'; hyprctl -j monitors; printf '}'"]
        stdout: StdioCollector {
            onStreamFinished: {
                let d;
                try { d = JSON.parse(text); } catch (e) { return; }
                let r = {}, s = {};
                for (let w of d.w) { let n = String(w.name); if (n.startsWith("special:")) s[n.slice(8)] = w.windows; else if (Number(n) > 0 && Number(n) <= 10) r[Number(n)] = w.windows; }
                let m = d.m.find(x => x.focused) || d.m[0];
                bar.rooms = r; bar.secret = s;
                if (m) { bar.here = Number(m.activeWorkspace.name) || bar.here; bar.secretOpen = String(m.specialWorkspace?.name ?? "").replace("special:", ""); }
            }
        }
        onExited: if (again) { again = false; running = true; }
    }
    function refresh() { if (look.running) look.again = true; else look.running = true; }
    Timer { id: soon; interval: 60; onTriggered: bar.refresh() }

    // a film being recorded (Serpantinum's screenshot.sh writes these): REC and the time; click = stop
    readonly property string recDir: (Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache") + "/cute/recording/"
    property real recFrom: 0
    property int recNow: 0
    FileView { id: recFile; path: bar.recDir + "rec_start_epoch"; watchChanges: true; printErrors: false; onFileChanged: reload(); onLoaded: bar.recFrom = parseInt(text()) || 0; onLoadFailed: bar.recFrom = 0 }
    Timer { interval: 1000; repeat: true; running: true; triggeredOnStart: true; onTriggered: { if (bar.recFrom > 0) bar.recNow = Math.floor(Date.now() / 1000); recFile.reload(); } }
    readonly property bool rec: recFrom > 0
    readonly property string recTime: { let t = Math.max(0, recNow - recFrom); return Math.floor(t / 60) + ":" + String(t % 60).padStart(2, "0"); }
    function stopRec() { Cute.click(); Quickshell.execDetached(["bash", Quickshell.env("HOME") + "/.local/share/cute-cam/shot.sh"]); }
    Component.onCompleted: refresh()
    Connections {
        target: Hyprland
        enabled: bar.on
        function onRawEvent(e) {
            if (e.name === "workspacev2") { let n = Number(e.data.split(",")[1]); if (n > 0) bar.here = n; }     // at once, the rest a moment later
            if (e.name === "urgent") { who.addr = e.data; if (!who.running) who.running = true; }
            if (e.name === "closewindow" && Object.keys(bar.shout).length) bar.shout = ({});     // simplest: a window left, start fresh
            if (e.name === "activespecial") bar.secretOpen = e.data.split(",")[0].replace("special:", "");
            if (/^(workspacev2|openwindow|closewindow|movewindowv2|activespecial|focusedmon|createworkspacev2|destroyworkspacev2|configreloaded)$/.test(e.name)) soon.restart();
        }
    }
    function go(n) { Cute.click(); Hyprland.dispatch('hl.dsp.focus({workspace="' + n + '"})'); }
    function peekaboo(n) { Cute.click(); Hyprland.dispatch('hl.dsp.workspace.toggle_special("' + n + '")'); }

    // ---- weather ----
    property var wx: null
    FileView { path: Quickshell.env("HOME") + "/.cache/cute/weather.json"; watchChanges: true; printErrors: false; onFileChanged: reload(); onLoaded: try { bar.wx = JSON.parse(text()); } catch (e) {} }
    readonly property int code: wx ? wx.current_code : 3
    readonly property string sky: code <= 1 ? (wx && wx.current_is_day === 0 ? "moon" : "sun") : code <= 48 ? "cloud" : code >= 95 ? "storm" : code >= 71 && code <= 77 ? "snow" : "rain"

    // ---- battery, notifications ----
    readonly property var bat: UPower.displayDevice
    readonly property real charge: bat && bat.ready ? bat.percentage : 1
    readonly property bool plugged: !UPower.onBattery
    readonly property int letters: Notes.list.length
    // ---- Mochi, the desk pet ----
    property real cpu: 0                    // 0..1, from /proc/stat every 4 s (read as a file: no process)
    property var cpuWas: null
    FileView {
        id: stat; path: "/proc/stat"; printErrors: false
        onLoaded: {
            let n = text().split("\n")[0].trim().split(/\s+/).slice(1).map(Number), idle = n[3] + (n[4] || 0), all = n.reduce((a, b) => a + b, 0);
            if (bar.cpuWas) { let da = all - bar.cpuWas[0], di = idle - bar.cpuWas[1]; if (da > 0) bar.cpu = 1 - di / da; }
            bar.cpuWas = [all, idle];
        }
    }
    Timer { interval: 4000; repeat: true; running: true; triggeredOnStart: true; onTriggered: stat.reload() }
    property string petTest: ""             // ipc bar pet nap|run|worry|"" to see a mood
    readonly property string petMood: petTest || (bar.charge <= 0.2 && !bar.plugged ? "worry" : ScreenTime.away ? "nap" : bar.cpu > 0.6 ? "run" : "stroll")
    function span(s) { let m = Math.round(s / 60); return m >= 60 ? Math.floor(m / 60) + "h " + m % 60 + "m" : m + " min"; }

    readonly property bool playing: !!player && player.isPlaying
    property bool song: false               // stays for a minute after pausing
    onPlayingChanged: if (playing) { song = true; hush.stop(); } else hush.restart()
    Timer { id: hush; interval: 60000; onTriggered: bar.song = false }
    // the tiny equalizer by the song: cava, 4 bars, 30 times a second, only while music plays and the song shows
    // something happened (a new song, the bell toggled): the window opens up for a few seconds
    property bool flash: flashT.running
    Timer { id: flashT; interval: 4000 }
    readonly property string track: player ? player.trackTitle || "" : ""
    onTrackChanged: if (track && playing) flashT.restart()
    onRingChanged: if (ring) flashT.restart()
    // bar skins (setting barSkin): who runs along the workspaces, what they eat, what hidden workspaces look like
    readonly property var skin: ({
        pac:   { run: ["pac0", "pac1"], food: "", hide: "boo", body: Cute.accent, accent: Cute.accent },
        kitty: { run: ["kit0", "kit1"], food: "fish", foodBody: "#9fc4ff", hide: "yarn", body: "#f6c08f", accent: Cute.pink },
        bunny: { run: ["bun0", "bun1"], food: "carrot", foodBody: Cute.mint, foodAccent: "#ffb38a", hide: "shroom", body: "#fff6fa", accent: Cute.pink }
    })[Cute.pref("barSkin")] ?? ({ run: ["pac0", "pac1"], food: "", hide: "boo", body: Cute.accent, accent: Cute.accent })
    readonly property int eqBars: Math.max(2, Math.min(24, Cute.pref("barEqBars") || 4))      // how many little bars (setting barEqBars)
    property var eq: []
    property bool eqLive: false
    Process {
        id: eqv
        running: bar.on && bar.playing && !!bar.player && (Cute.pref("barMode") === "island" ? (Cute.pref("islandMusic") || "add") !== "off" : bar.song && Cute.pref("barSong"))
        // cava-bar.conf with its "bars" set to the chosen number (a copy in the runtime folder)
        command: ["sh", "-c", "c=${XDG_RUNTIME_DIR:-/tmp}/cava-bar-$1.conf; sed \"s/^bars = .*/bars = $1/\" \"$2\" > \"$c\" && exec cava -p \"$c\"", "sh", String(bar.eqBars), Quickshell.env("HOME") + "/.config/quickshell/overview/cava-bar.conf"]
        onCommandChanged: if (running) { running = false; Qt.callLater(() => eqv.running = Qt.binding(() => bar.on && bar.playing && bar.song && !!bar.player && Cute.pref("barSong"))); }     // new number: start again
        onRunningChanged: if (!running) { bar.eqLive = false; bar.eq = []; }
        stdout: SplitParser { onRead: line => { let a = line.split(";"); if (a.length < bar.eqBars) return; let v = []; for (let i = 0; i < bar.eqBars; i++) v.push(Math.min(1, (Number(a[i]) || 0) / 100)); bar.eq = v; bar.eqLive = true; } }
    }

    // a group of things on the bar
    component Pill: PixBox {
        default property alias kids: r.data
        property alias gap: r.spacing
        property real pad: 8
        // a little pixel window like the panels: stepped corners, an outline, a shine on top, a hard shadow under
        id: pl
        width: Math.max(0, r.width + pad * 2 - lead); height: 32; radius: 8; u: 2
        color: Cute.isLight ? Qt.alpha(Cute.mantle, 0.97) : Qt.alpha(Cute.base, 0.95)      // light: clearly pink, not white
        property color edge: Cute.mauve         // each window has its own candy outline
        property bool ears: false               // the window wears cat ears, like the panels
        property bool plain: false              // no outline
        property string earStyle: Cute.pref("barEarStyle") || "cat"
        property real earL: 5
        property real earR: width - 15
        line: plain ? "transparent" : Cute.isLight ? Qt.alpha(Qt.darker(edge, 1.2), 0.5) : Qt.alpha(edge, 0.4)      // soft: a hint of candy, the wallpaper stays the star
        PixBox { z: -1; y: 3; width: pl.width; height: pl.height; radius: pl.radius; u: pl.u; color: Cute.isLight ? Qt.alpha(Cute.accent, 0.28) : Qt.alpha(Cute.crust, 0.75) }
        Rectangle { x: 9; y: 3; width: pl.width - 18; height: 2; color: Qt.alpha("#ffffff", Cute.isLight ? 0.7 : 0.1) }
        property real lead: 0                   // the parts bring their own gap in front; take the first one back
        Row { id: r; x: parent.pad - parent.lead; height: parent.height; spacing: 6 }
        readonly property bool empty: r.width < 1
        // the whole box counts as "under the mouse" (padding too), and it waits a moment before closing, so it doesn't flicker
        // "under the mouse": the bar window works it out (so it reaches the very top edge), it waits a moment before closing
        property bool hot: false
        onHotChanged: if (hot) bye.stop(); else bye.restart()
        Timer { id: bye; interval: 350 }
        readonly property bool hovered: hot || bye.running
        Repeater {
            model: pl.ears ? [pl.earL, pl.earR] : []
            Item {                              // a little pixel ear (setting barEarStyle): cat = stepped triangle, bunny = tall and narrow, bear = round
                required property int modelData
                x: modelData; y: -7; width: 10; height: 10
                // cat
                Rectangle { visible: pl.earStyle === "cat"; x: 4; y: 0; width: 2; height: 2; color: pl.line }
                Rectangle { visible: pl.earStyle === "cat"; x: 2; y: 2; width: 6; height: 3; color: pl.line }
                Rectangle { visible: pl.earStyle === "cat"; x: 0; y: 5; width: 10; height: 5; color: pl.line }
                Rectangle { visible: pl.earStyle === "cat"; x: 4; y: 4; width: 2; height: 4; color: Cute.pink }
                // bunny
                Rectangle { visible: pl.earStyle === "bunny"; x: 3; y: 0; width: 4; height: 10; color: pl.line }
                Rectangle { visible: pl.earStyle === "bunny"; x: 2; y: 2; width: 6; height: 8; color: pl.line }
                Rectangle { visible: pl.earStyle === "bunny"; x: 4; y: 2; width: 2; height: 6; color: Cute.pink }
                // bear
                Rectangle { visible: pl.earStyle === "bear"; x: 2; y: 2; width: 6; height: 8; color: pl.line }
                Rectangle { visible: pl.earStyle === "bear"; x: 0; y: 4; width: 10; height: 6; color: pl.line }
                Rectangle { visible: pl.earStyle === "bear"; x: 3; y: 5; width: 4; height: 3; color: Cute.pink }
            }
        }
    }
    component Words: Text { color: Cute.text; textFormat: Text.PlainText; font { family: Cute.font; pixelSize: 15 } }

    // a round button; its label slides out to the left while the mouse is on it
    component Bit: Item {
        id: b
        property string name
        property string icon
        property string label
        property bool lit: true
        property color tint: Cute.pink
        property bool show: false
        readonly property bool over: m.containsMouse || show || bar.peek === name
        signal tapped(); signal other(); signal rolled(int by)
        anchors.verticalCenter: parent ? parent.verticalCenter : undefined
        width: 27 + slip.width; height: 33
        Item {
            id: slip
            width: b.over && b.label !== "" ? words.width + 12 : 0; height: parent.height; clip: true
            Behavior on width { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
            Words { id: words; x: 5; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, 190); elide: Text.ElideRight; text: b.label }
        }
        PixBox {
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            width: 27; height: 27; radius: 13; u: 3
            color: b.lit ? b.over ? Qt.lighter(b.tint, 1.08) : b.tint : b.over ? (Cute.isLight ? Cute.surface2 : Cute.surface1) : (Cute.isLight ? Cute.surface1 : Cute.surface0)
            transform: Hop { press: m.pressed; high: 3 }
            PixIcon { anchors.centerIn: parent; icon: b.icon; size: 16; color: b.lit ? Cute.crust : Cute.subtext }
        }
        MouseArea {
            id: m
            property int sum: 0
            anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: e => { if (e.button === Qt.RightButton) b.other(); else b.tapped(); }
            onWheel: e => { sum += e.angleDelta.y; while (Math.abs(sum) >= 120) { b.rolled(sum > 0 ? 1 : -1); sum -= sum > 0 ? 120 : -120; } }
        }
    }

    Variants {
        model: bar.on ? Quickshell.screens : []
        PanelWindow {
            id: win
            required property var modelData
            // where each part of the bar lives: left / middle / right (setting: barPlace)
            // island mode (setting barMode): one little box in the middle that opens into a grid (Island.qml); the usual pieces all rest
            readonly property bool island: Cute.pref("barMode") === "island"
            readonly property var scope: bar          // for the island (inside it, "bar" is its own property)
            readonly property var where: island ? { ws: "off", sky: "off", song: "off", bell: "off", tray: "off", bat: "off" } : Object.assign({ ws: "middle", sky: "middle", song: "middle", bell: "middle", tray: "middle", bat: "middle" }, Cute.pref("barPlace") || {})
            // the order of the pieces (setting: barOrder); each window has 6 spots in a row, a piece takes the spot of its place in the order
            readonly property var order: { let all = ["ws", "sky", "song", "bat", "bell", "tray"]; let o = (Cute.pref("barOrder") || []).filter(k => all.includes(k)); for (let k of all) if (!o.includes(k)) o.push(k); return o; }
            function spots(side) { return side === "left" ? [hL_ws, hL_sky, hL_song, hL_bell, hL_tray, hL_bat] : side === "right" ? [hR_ws, hR_sky, hR_song, hR_bell, hR_tray, hR_bat] : [hM_ws, hM_sky, hM_song, hM_bell, hM_tray, hM_bat]; }
            function slot(k) { let s = where[k]; if (s === "off") return null; return spots(s)[order.indexOf(k)]; }
            // which box is the mouse over? only left-right matters, so the very top edge of the screen counts too
            function hovAt(p) { if (!near.hovered || !p) return false; let x = near.point.position.x; return x >= p.x - 4 && x <= p.x + p.width + 4; }
            function opened(k) { let s = where[k]; let h = s === "left" ? pL.hovered : s === "right" ? pR.hovered : pM.hovered; return h || (rests(s) && (near.hovered || linger.running)) || ((k === "song" || k === "bell") && bar.flash) || (k === "song" && bar.peek === "music"); }
            // a box where every piece only shows on hover is empty, so there's nothing to point at: it opens when the mouse is anywhere on the bar
            function rests(side) {
                let has = k => where[k] === side;
                let always = k => Cute.pref(k) === "always";
                if (has("ws") || has("sky") || (has("song") && always("barSong") && bar.song) || (has("bell") && always("barBell")) || (has("tray") && always("barTray") && SystemTray.items.values.length > 0) || (has("bat") && always("barBattery") && bar.bat && bar.bat.isLaptopBattery)) return false;
                return ["song", "bell", "tray", "bat"].some(has);
            }
            // the clock shows while the mouse is anywhere over the weather's box (up to the very top edge of the screen)
            function hotAt(k) { let s = where[k]; return s === "left" ? pL.hot : s === "right" ? pR.hot : pM.hot; }      // the mouse is over the box this piece lives in (to the very top edge)
            readonly property bool over: hotAt("sky") || mm.containsMouse || bar.peek === "clock" || Cute.pref("barClock") === "always"
            readonly property color edge: ({ mint: Cute.mint, pink: Cute.accent, butter: Cute.butter, lilac: Cute.mauve, peach: Cute.peach })[Cute.pref("barEdge")] ?? Cute.mint
            readonly property bool plain: Cute.pref("barEdge") === "none"
            readonly property bool up: !bar.autohide || near.hovered || bar.ring || menu.item !== null || linger.running || isl.open
            screen: modelData
            WlrLayershell.namespace: "cute-bar"
            WlrLayershell.layer: island && isl.pinned ? WlrLayer.Overlay : WlrLayer.Top        // opened with Super+I it also shows over a fullscreen window
            // the open island takes the keyboard, through the focus grab below (Exclusive would end that grab at once and close the island); it hands it back politely (straight to None makes Hyprland open the last hidden workspace)
            WlrLayershell.keyboardFocus: island && isl.pinned || handBack.running ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
            Timer { id: handBack; interval: 500 }
            Binding { target: win.scope; property: "islandNow"; value: !isl.pinned ? "closed" : isl.keysHere ? "open, keys" : "open"; when: win.island }
            Connections { target: isl; function onPinnedChanged() { if (!isl.pinned) handBack.restart(); } }
            exclusiveZone: bar.autohide ? 0 : 40
            color: "transparent"
            anchors { top: true; left: true; right: true }
            // island: tall only while it is open or growing / shrinking (a tall window is repainted every frame the dancer moves);
            // 56 leaves room for the bunny peeking under the small island
            implicitHeight: !island ? 42 : isl.open || isl.busy || isl.height > 40 ? 380 : isl.party ? 110 : 56          // 3px of headroom on top for the weather window's cat ears; tall while the island is open
            // only the pills catch the mouse (and the top edge while hidden), so the focus bunny stays clickable
            mask: Region {
                Region { x: 0; y: 0; width: bar.autohide ? win.width : 0; height: win.up ? 42 : 2 }
                Region { x: pL.x; y: 0; width: pL.empty ? (win.rests("left") ? 120 : 0) : pL.width; height: !win.up ? 0 : pL.empty ? 2 : 42 }      // (an empty one still feels the mouse at the very top edge)
                Region { x: pM.x; y: 0; width: pM.empty ? 0 : pM.width; height: win.up ? 42 : 0 }
                Region { x: pR.empty ? win.width - 152 : pR.x; y: 0; width: pR.empty ? (win.rests("right") ? 120 : 0) : pR.width; height: !win.up ? 0 : pR.empty ? 2 : 42 }
                Region { x: isl.x - isl.extraL; y: 0; width: win.island ? isl.width + isl.extraL : 0; height: win.up && win.island ? isl.height + 24 : 0 }
            }
            HoverHandler { id: near; onHoveredChanged: if (!hovered) linger.restart() }
            HyprlandFocusGrab { active: isl.pinned; windows: [win]; onCleared: isl.shut() }      // a click anywhere else closes a pinned island
            Timer { id: linger; interval: 900 }
            LazyLoader { id: menu; property var entry: null; property real at: 0; active: entry !== null; CuteTrayMenu { entry: menu.entry; at: menu.at; barWindow: win; onGone: menu.entry = null } }

            Item {
                id: all
                width: parent.width; height: 37
                y: win.up ? 3 : -40
                Behavior on y { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

                Island {                                        // island mode: the one box in the middle
                    id: isl
                    bar: win.scope
                    visible: win.island
                    x: Math.round((parent.width - width) / 2); y: 4
                    edge: win.edge; plain: win.plain
                    edgeHot: win.island && win.hovAt(isl)
                    onVisibleChanged: if (!visible) shut()
                    Connections { target: bar; function onIslandTapChanged() { if (win.island) isl.toggle(); } }
                }
                Pill {                                          // the left window: shows only when something lives in it
                    id: pL
                    hot: win.hovAt(pL)
                    opacity: empty ? 0 : 1; lead: 10
                    x: 32
                    y: 4; pad: 10; gap: 0
                    edge: win.edge; plain: win.plain
                    ears: Cute.pref("barEars") && win.where.sky === "left"
                    readonly property Item skyH: win.spots("left")[win.order.indexOf("sky")]
                    earL: pad - lead + skyH.x + skyH.leftPadding - 6; earR: pad - lead + skyH.x + skyH.width - 4      // the ears sit over the weather
                    Row { id: hL_ws; height: 33; leftPadding: Array.from(children).some(c => c.width > 0.5) ? 10 : 0 }
                    Row { id: hL_sky; height: 33; leftPadding: Array.from(children).some(c => c.width > 0.5) ? 10 : 0 }
                    Row { id: hL_song; height: 33; leftPadding: Array.from(children).some(c => c.width > 0.5) ? 10 : 0 }
                    Row { id: hL_bell; height: 33; leftPadding: Array.from(children).some(c => c.width > 0.5) ? 10 : 0 }
                    Row { id: hL_tray; height: 33; leftPadding: Array.from(children).some(c => c.width > 0.5) ? 10 : 0 }
                    Row { id: hL_bat; height: 33; leftPadding: Array.from(children).some(c => c.width > 0.5) ? 10 : 0 }
                }
                Pill {                                          // the middle window: shows only when something lives in it
                    id: pM
                    hot: win.hovAt(pM)
                    opacity: empty ? 0 : 1; lead: 10
                    x: Math.round((parent.width - width) / 2)
                    y: 4; pad: 10; gap: 0
                    edge: win.edge; plain: win.plain
                    ears: Cute.pref("barEars") && win.where.sky === "middle"
                    readonly property Item skyH: win.spots("middle")[win.order.indexOf("sky")]
                    earL: pad - lead + skyH.x + skyH.leftPadding - 6; earR: pad - lead + skyH.x + skyH.width - 4      // the ears sit over the weather
                    Row { id: hM_ws; height: 33; leftPadding: Array.from(children).some(c => c.width > 0.5) ? 10 : 0 }
                    Row { id: hM_sky; height: 33; leftPadding: Array.from(children).some(c => c.width > 0.5) ? 10 : 0 }
                    Row { id: hM_song; height: 33; leftPadding: Array.from(children).some(c => c.width > 0.5) ? 10 : 0 }
                    Row { id: hM_bell; height: 33; leftPadding: Array.from(children).some(c => c.width > 0.5) ? 10 : 0 }
                    Row { id: hM_tray; height: 33; leftPadding: Array.from(children).some(c => c.width > 0.5) ? 10 : 0 }
                    Row { id: hM_bat; height: 33; leftPadding: Array.from(children).some(c => c.width > 0.5) ? 10 : 0 }
                }
                Pill {                                          // the right window: shows only when something lives in it
                    id: pR
                    hot: win.hovAt(pR)
                    opacity: empty ? 0 : 1; lead: 10
                    x: parent.width - width - 32
                    y: 4; pad: 10; gap: 0
                    edge: win.edge; plain: win.plain
                    ears: Cute.pref("barEars") && win.where.sky === "right"
                    readonly property Item skyH: win.spots("right")[win.order.indexOf("sky")]
                    earL: pad - lead + skyH.x + skyH.leftPadding - 6; earR: pad - lead + skyH.x + skyH.width - 4      // the ears sit over the weather
                    Row { id: hR_ws; height: 33; leftPadding: Array.from(children).some(c => c.width > 0.5) ? 10 : 0 }
                    Row { id: hR_sky; height: 33; leftPadding: Array.from(children).some(c => c.width > 0.5) ? 10 : 0 }
                    Row { id: hR_song; height: 33; leftPadding: Array.from(children).some(c => c.width > 0.5) ? 10 : 0 }
                    Row { id: hR_bell; height: 33; leftPadding: Array.from(children).some(c => c.width > 0.5) ? 10 : 0 }
                    Row { id: hR_tray; height: 33; leftPadding: Array.from(children).some(c => c.width > 0.5) ? 10 : 0 }
                    Row { id: hR_bat; height: 33; leftPadding: Array.from(children).some(c => c.width > 0.5) ? 10 : 0 }
                }
                Row {                                   // workspaces
                    parent: win.slot("ws")
                        spacing: 0
                    Item {                              // the maze
                        id: maze
                        readonly property int step: 20
                        width: bar.mine.length * step; height: 33
                        Repeater {
                            model: bar.mine
                            Item {
                                id: dot
                                required property int index
                                required property int modelData
                                readonly property int n: modelData
                                readonly property bool full: (bar.rooms[n] ?? 0) > 0
                                readonly property bool calls: !!bar.shout[String(n)]       // a window here wants you: it hops and goes pink
                                x: index * maze.step; width: maze.step; height: 33
                                PixBox {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    y: (parent.height - height) / 2 - (dot.calls && bar.tick % 2 ? 4 : 0)
                                    visible: Math.abs(pac.x + 9 - (dot.x + 10)) > 11      // eaten while Pac-Man is on it
                                    width: dot.full ? 10 : 4; height: width; u: 2; radius: dot.full ? 4 : 0
                                    color: dm.containsMouse ? Cute.text : dot.calls ? Cute.accent : dot.full ? Cute.butter : Cute.overlay0
                                    opacity: dot.full && bar.skin.food && !dot.calls ? 0 : 1      // the skin's snack is drawn instead
                                }
                                PixSprite {                     // the snack (fish, carrot...) on a workspace with windows
                                    visible: dot.full && !!bar.skin.food && !dot.calls && Math.abs(pac.x + 9 - (dot.x + 10)) > 11
                                    anchors.centerIn: parent
                                    art: bar.skin.food || "star"; c: 2; body: bar.skin.foodBody ?? Cute.butter; accent: bar.skin.foodAccent ?? Cute.accent
                                    opacity: dm.containsMouse ? 0.7 : 1
                                }
                                Text { visible: dot.calls; anchors.horizontalCenter: parent.horizontalCenter; y: -1; text: "!"; color: Cute.accent; font { family: Cute.font; pixelSize: 11; bold: true } }
                                MouseArea { id: dm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: bar.go(dot.n) }
                            }
                        }
                        PixSprite {
                            id: pac
                            property int bite: 0
                            property int face: 1
                            readonly property real goal: bar.mine.indexOf(bar.here) * maze.step + 1
                            art: run.running && bite % 2 ? bar.skin.run[1] : bar.skin.run[0]; c: 2; body: bar.skin.body; accent: bar.skin.accent
                            anchors.verticalCenter: parent.verticalCenter
                            transform: Scale { origin.x: 9; xScale: pac.face }
                            Component.onCompleted: x = goal
                            onGoalChanged: { if (goal !== x) face = goal > x ? 1 : -1; run.stop(); run.from = x; run.to = goal; run.duration = Math.min(420, 130 + Math.abs(goal - x) * 4); run.start(); }
                            NumberAnimation { id: run; target: pac; property: "x"; onFinished: pac.face = 1 }
                            Timer { interval: 70; repeat: true; running: run.running; onTriggered: pac.bite++ }
                        }
                        MouseArea {                     // scrolling walks through the workspaces
                            property int sum: 0
                            anchors.fill: parent; acceptedButtons: Qt.NoButton
                            onWheel: e => { sum += e.angleDelta.y; if (Math.abs(sum) >= 120) { let n = bar.mine[bar.mine.indexOf(bar.here) + (sum > 0 ? -1 : 1)]; sum = 0; if (n) bar.go(n); } }
                        }
                    }
                    Item {                              // ghosts slide out with the rest
                        readonly property bool want: Cute.pref("barGhosts") === "always" || Object.keys(bar.shout).some(k => k.startsWith("special:")) || (Cute.pref("barGhosts") !== "off" && (win.opened("ws") || bar.secretOpen !== ""))
                        width: want ? gRow.implicitWidth : 0; height: 33; clip: true
                        Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                        Row { id: gRow
                            Repeater {                          // ghosts: hidden workspaces that have windows
                                model: [["z", Cute.mint], ["a", Cute.mauve], ["x", Cute.peach]]
                                Item {
                                    id: g
                                    required property var modelData
                                    required property int index
                                    readonly property bool out: bar.secretOpen === modelData[0]
                                    readonly property bool calls: !!bar.shout["special:" + modelData[0]]
                                    visible: out || (bar.secret[modelData[0]] ?? 0) > 0
                                    width: 26; height: 33
                                    property int jig: 0                 // wants attention: a quick side-to-side shiver
                                    Timer { running: g.calls && g.visible; repeat: true; interval: 110; onTriggered: g.jig = g.jig === 2 ? -2 : 2; onRunningChanged: g.jig = 0 }
                                    Rectangle { visible: g.calls; x: 4; y: 4; width: 22; height: 24; radius: 6; color: Qt.alpha(g.modelData[1], bar.tick % 2 ? 0.35 : 0.15) }
                                    PixSprite { art: bar.skin.hide; c: 2; body: g.calls ? Qt.lighter(g.modelData[1], 1.15) : g.modelData[1]; opacity: g.out || g.calls || gm.containsMouse ? 1 : Cute.isLight ? 0.85 : 0.6
                                        x: 6 + g.jig; y: (g.out ? 5 : 8) - ((bar.tick + g.index) % 4 < 2 ? 1 : 0)      // a lazy float, each ghost on its own beat
                                        transform: Hop { press: gm.pressed; high: 3 } }
                                    Rectangle { visible: g.out; x: 12; y: 26; width: 6; height: 2; color: g.modelData[1] }
                                    MouseArea { id: gm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: bar.peekaboo(g.modelData[0]) }
                                }
                            }
                        }
                    }
                }
                Item {                                      // the weather (the clock under the mouse)
                    id: sky
                    parent: win.slot("sky")
                    // the look (setting barSkyStyle): "pic", "both" (picture + temperature), "temp"
                    readonly property string look: Cute.pref("barSkyStyle") || "pic"
                    readonly property bool showPic: look !== "temp"
                    readonly property bool showTemp: look !== "pic" && !!bar.wx && bar.wx.current_temp !== undefined
                    width: win.over ? time.width + 6 : (showPic || !showTemp ? pic.width : 0) + (showTemp ? deg.implicitWidth + (showPic ? 2 : 8) : 0); height: 33; clip: true
                    Behavior on width { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                    Item {                              // the weather picture, moving a little: rain falls, snow drifts, clouds sway, the sun and moon twinkle
                        id: pic
                        visible: !win.over && (sky.showPic || !sky.showTemp)
                        readonly property bool wet: bar.sky === "rain" || bar.sky === "snow" || bar.sky === "storm"
                        readonly property int f: bar.tick
                        width: 30; height: 33
                        anchors.verticalCenter: parent.verticalCenter
                        // sun / moon / cloud: the whole picture (the cloud sways)
                        PixSprite { visible: !pic.wet; art: bar.sky; c: bar.sky === "moon" ? 3 : 2; body: Cute.mauve; accent: Cute.butter
                            x: Math.round((pic.width - width) / 2) + (bar.sky === "cloud" ? (pic.f % 6 < 3 ? -1 : 1) : 0); y: Math.round((33 - height) / 2) }
                        // rain / snow / storm: only the cloud part of the picture, the rest is drawn moving below
                        Item { visible: pic.wet; x: 2; y: 4; width: 26; height: 12; clip: true
                            PixSprite { art: bar.sky; c: 2; body: Cute.mauve; accent: Cute.butter } }
                        Item { visible: bar.sky === "storm"; x: 2; y: 16; width: 26; height: 12; clip: true            // the bolt flashes now and then
                            opacity: pic.f % 9 === 0 || pic.f % 9 === 2 ? 1 : 0.35
                            PixSprite { y: -12; art: "storm"; c: 2; body: Cute.mauve; accent: Cute.butter } }
                        Repeater {                      // raindrops / snowflakes
                            model: bar.sky === "rain" ? 5 : bar.sky === "snow" ? 4 : bar.sky === "storm" ? 3 : 0
                            Rectangle {
                                required property int index
                                readonly property bool flake: bar.sky === "snow"
                                readonly property int fall: ((pic.f * (flake ? 1 : 3)) + index * 5) % 11
                                x: [6, 14, 22, 10, 18][index] + (flake ? ((pic.f + index) % 4 < 2 ? 0 : 2) : 0) + (bar.sky === "storm" && index === 1 ? 8 : 0)
                                y: 17 + fall; width: 2; height: flake ? 2 : 4
                                color: flake ? (Cute.isLight ? Cute.mauve : "#ffffff") : "#9fc4ff"
                                opacity: fall > 8 ? 0.4 : 1
                            }
                        }
                        Repeater {                      // twinkles round the sun and the moon
                            model: bar.sky === "sun" || bar.sky === "moon" ? [[1, 3], [27, 5], [2, 27], [26, 26]] : []
                            Rectangle { required property var modelData; required property int index
                                visible: (pic.f + index * 3) % 8 < 2
                                x: modelData[0]; y: modelData[1]; width: 2; height: 2; color: bar.sky === "moon" ? Cute.butter : "#ffffff" }
                        }
                    }
                    Words {                             // the temperature
                        id: deg
                        visible: !win.over && sky.showTemp
                        x: sky.showPic ? 30 : 4; anchors.verticalCenter: parent.verticalCenter
                        text: bar.wx ? Math.round(Number(bar.wx.current_temp)) + "°" : ""
                    }
                    Words {                             // ticks only while you can see it; fixed width, so the pill doesn't wobble
                        id: time
                        visible: win.over
                        anchors.centerIn: parent
                        SystemClock { id: ticks; precision: SystemClock.Seconds; enabled: win.over }
                        TextMetrics { id: wide; font { family: Cute.font; pixelSize: 15 } text: Cute.pref("barSeconds") ? "00:00:00" : "00:00" }
                        width: Math.ceil(wide.advanceWidth) + 1
                        text: Qt.formatDateTime(ticks.date, Cute.pref("barSeconds") ? "HH:mm:ss" : "HH:mm")
                    }
                    MouseArea { id: mm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Panels.toggle("calendar") }
                }
                Tuck {                                      // the song
                    parent: win.slot("song")      // "always", on hover (true), or off
                    want: Cute.pref("barSong") === "always" || win.opened("song")
                    Row {                                   // the song: just the dancing bars; the name + buttons slide out under the mouse
                        id: tune
                        visible: bar.song && !!bar.player && Cute.pref("barSong") !== false
                        spacing: 6
                        // what the song shows (settings barSongCover / barSongViz / barSongTitle / barSongButtons); hovering shows the name + buttons anyway
                        readonly property bool showCover: !!Cute.pref("barSongCover")
                        readonly property bool showViz: Cute.pref("barSongViz") !== false
                        readonly property bool showTitle: !!Cute.pref("barSongTitle")
                        readonly property bool showKeys: !!Cute.pref("barSongButtons")
                        readonly property bool peeking: th.hovered || win.hotAt("song") || bar.peek === "music"
                        Item {                              // the album cover, in chunky pixels
                            visible: tune.showCover
                            width: 24; height: 33
                            PixBox { anchors.centerIn: parent; width: 24; height: 24; radius: 4; u: 2; color: Cute.surface1; line: Qt.alpha(Cute.mauve, 0.6) }
                            Image { anchors.centerIn: parent; width: 20; height: 20; source: bar.player ? bar.player.trackArtUrl || "" : ""; sourceSize: Qt.size(20, 20); fillMode: Image.PreserveAspectCrop; smooth: false
                                opacity: bar.playing ? 1 : 0.6 }
                            PixSprite { visible: !bar.player || !bar.player.trackArtUrl; anchors.centerIn: parent; art: "note"; c: 1; accent: Cute.mauve }
                        }
                        Item {                              // paused: the note. playing: little bars dancing to the song (how many: setting barEqBars)
                            visible: tune.showViz || (!tune.showCover && !tune.showTitle && !tune.showKeys)      // never an empty song
                            width: bar.playing ? (Cute.pref("barEqStyle") === "hearts" ? bar.eqBars * 6 - 1 : bar.eqBars * 5 - 2) : 14; height: 33
                            PixSprite { visible: !bar.playing; art: "note"; c: 2; accent: Cute.overlay0; y: 9 }
                            Repeater {
                                model: bar.eqBars
                                Rectangle {
                                    required property int index
                                    visible: bar.playing && (Cute.pref("barEqStyle") || "bars") === "bars"
                                    readonly property real v: bar.eqLive ? (bar.eq[index] ?? 0) : [0.5, 0.9, 0.3, 0.7][(index + bar.tick) % 4]     // no cava: a pretend bounce
                                    readonly property int hgt: 2 + Math.round(v * 6) * 2
                                    x: index * 5; y: 25 - hgt; width: 3; height: hgt
                                    color: [Cute.accent, Cute.butter, Cute.mint, Cute.mauve][index % 4]
                                }
                            }
                            Repeater {                                   // dancer as bouncing hearts / dots (setting barEqStyle)
                                model: (Cute.pref("barEqStyle") || "bars") === "bars" ? 0 : bar.eqBars
                                Item {
                                    required property int index
                                    visible: bar.playing
                                    readonly property real v: bar.eqLive ? (bar.eq[index] ?? 0) : [0.5, 0.9, 0.3, 0.7][(index + bar.tick) % 4]
                                    readonly property bool hearts: Cute.pref("barEqStyle") === "hearts"
                                    readonly property color tint: [Cute.accent, Cute.butter, Cute.mint, Cute.mauve][index % 4]
                                    x: index * (hearts ? 6 : 5); y: 26 - (hearts ? 4 : 3) - Math.round(v * 6) * 2; width: hearts ? 5 : 3; height: 4
                                    Rectangle { visible: !parent.hearts; width: 3; height: 3; color: parent.tint }
                                    Rectangle { visible: parent.hearts; x: 0; y: 0; width: 2; height: 2; color: parent.tint }
                                    Rectangle { visible: parent.hearts; x: 3; y: 0; width: 2; height: 2; color: parent.tint }
                                    Rectangle { visible: parent.hearts; x: 0; y: 1; width: 5; height: 2; color: parent.tint }
                                    Rectangle { visible: parent.hearts; x: 1; y: 3; width: 3; height: 1; color: parent.tint }
                                }
                            }
                        }
                        Item {
                            width: tune.peeking || tune.showTitle || tune.showKeys ? songRow.width : 0; height: 33; clip: true
                            Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                            Row {
                                id: songRow
                                height: 33; spacing: 6
                                Words {
                                    id: title
                                    visible: tune.showTitle || tune.peeking
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: Math.min(implicitWidth, tune.showTitle ? 320 : 190); elide: Text.ElideRight
                                    text: bar.player ? bar.player.trackTitle || bar.player.identity || "" : ""
                                    color: bar.playing ? Cute.text : Cute.overlay0
                                    MouseArea {
                                        anchors { fill: parent; margins: -9; leftMargin: -30 }
                                        cursorShape: Qt.PointingHandCursor; acceptedButtons: Qt.LeftButton | Qt.RightButton
                                        onClicked: e => { if (e.button === Qt.RightButton) bar.player.togglePlaying(); else Panels.toggle("music"); }
                                    }
                                }
                                Item {                              // the play buttons ride along with the name (one slide, not two)
                                    visible: tune.showKeys || tune.peeking
                                    width: keys.width; height: 33
                                    Row {
                                        id: keys
                                        anchors.verticalCenter: parent.verticalCenter
                                        CuteIcon { size: 27; icon: "󰒮"; usable: !!bar.player && bar.player.canGoPrevious; onTapped: bar.player.previous() }
                                        CuteIcon { size: 27; icon: bar.playing ? "󰏤" : "󰐊"; onTapped: bar.player.togglePlaying() }
                                        CuteIcon { size: 27; icon: "󰒭"; usable: !!bar.player && bar.player.canGoNext; onTapped: bar.player.next() }
                                    }
                                }
                            }
                        }
                        HoverHandler { id: th }
                        TapHandler { acceptedButtons: Qt.LeftButton; onTapped: Panels.toggle("music") }
                    }
                }
                Tuck { parent: win.slot("song"); want: bar.rec
                    Bit { name: "rec"; visible: bar.rec; show: true; icon: "󰑋"; tint: "#e8476f"; label: "REC " + bar.recTime + "  click to stop"; onTapped: bar.stopRec() } }
                Tuck {                                      // the bell (setting: barBell)
                    parent: win.slot("bell")
                    want: Cute.pref("barBell") === "always" || Cute.pref("barBell") && (win.opened("bell") || bar.ring)
                    Bit { name: "letters"; show: bar.ring; icon: Cute.dnd ? "󰂛" : "󰂚"; tint: Cute.butter; lit: !Cute.dnd; label: bar.ring || !bar.letters ? (Cute.dnd ? "notifications muted" : "notifications on") : bar.letters + (bar.letters === 1 ? " notification" : " notifications"); onTapped: Panels.toggle("system"); onOther: bar.quiet() }
                }
                Tuck {                                      // the tray icons (setting: barTray)
                    parent: win.slot("tray")
                    want: Cute.pref("barTray") === "always" || Cute.pref("barTray") && win.opened("tray")
                    Repeater {
                        model: SystemTray.items
                        Item {
                            id: t
                            required property var modelData
                            required property int index
                            width: 24; height: 33
                            Connections { target: bar; function onTrayAsk(n) { if (n === t.index) { if (menu.entry) menu.entry = null; else t.ask(); } } }
                            function ask() { Cute.click(); menu.at = t.mapToItem(all, 12, 0).x; menu.entry = t.modelData.menu; }
                            Item {                          // the app's icon, redrawn in chunky pixels
                                anchors.centerIn: parent
                                width: 22; height: 22
                                opacity: tm.containsMouse ? 1 : 0.85
                                transform: Hop { press: tm.pressed; high: 3 }
                                layer { enabled: !Cute.isLight; effect: MultiEffect { saturation: -0.35; colorization: 0.45; colorizationColor: Cute.pink; brightness: 0.05 } }      // light: no tint, the apps keep their own colours (washed otherwise)
                                Image { layer { enabled: true; smooth: false; textureSize: Qt.size(22, 22) } anchors.fill: parent; source: t.modelData.icon; sourceSize: Qt.size(44, 44); fillMode: Image.PreserveAspectFit }
                            }
                            MouseArea {
                                id: tm
                                anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                                onClicked: e => {
                                    if (e.button === Qt.MiddleButton) t.modelData.secondaryActivate();
                                    else if (e.button === Qt.RightButton || t.modelData.onlyMenu) { if (t.modelData.hasMenu) t.ask(); }
                                    else { Cute.click(); t.modelData.activate(); }
                                }
                            }
                        }
                    }
                }
                Tuck {                                      // the battery
                    parent: win.slot("bat")
                    want: !!bar.bat && bar.bat.isLaptopBattery && Cute.pref("barBattery") !== false && (Cute.pref("barBattery") === "always" || bar.peek === "bat" || win.opened("bat") || (!bar.plugged && bar.charge <= 0.3))
                    Item {                                  // battery: five blocks and the number
                        id: cell
                        readonly property color tint: bar.charge <= 0.2 && !bar.plugged ? Cute.warn : bar.plugged ? Cute.mint : Cute.text
                        readonly property bool over: cm.containsMouse || bar.peek === "bat"
                        readonly property string more: !bar.bat || !bar.bat.ready ? "" : bar.bat.state === UPowerDeviceState.Charging && bar.bat.timeToFull ? "full in " + bar.span(bar.bat.timeToFull) : !bar.plugged && bar.bat.timeToEmpty ? bar.span(bar.bat.timeToEmpty) + " left" : bar.plugged ? "plugged in" : ""
                        width: cr.width + 2; height: 33
                        Row {
                            id: cr
                            height: 33; spacing: 5
                            Item {
                                width: cell.over && cell.more !== "" ? cw.width + 6 : 0; height: 33; clip: true
                                Behavior on width { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                                Words { id: cw; x: 4; anchors.verticalCenter: parent.verticalCenter; color: Cute.subtext; text: cell.more }
                            }
                            PixSprite { visible: bar.plugged; anchors.verticalCenter: parent.verticalCenter; art: "bolt"; c: 2; accent: cell.tint }      // charging: the bolt sits beside the battery
                            Item {                                       // battery look (setting barBatStyle): a heart that empties
                                visible: Cute.pref("barBatStyle") === "heart"
                                width: 14; height: 14; anchors.verticalCenter: parent.verticalCenter
                                PixSprite { art: "heart"; c: 2; body: Cute.surface1; accent: Cute.isLight ? Cute.paper : Cute.surface1 }
                                Item { y: Math.round(14 * (1 - bar.charge) / 2) * 2; width: 14; height: 14 - y; clip: true
                                    PixSprite { y: -parent.y; art: "heart"; c: 2; body: cell.tint; accent: bar.plugged ? Cute.mint : bar.charge <= 0.2 ? Cute.warn : Cute.pink } }
                            }
                            Item {
                                visible: (Cute.pref("barBatStyle") || "blocks") === "blocks"
                                width: 32; height: 16; anchors.verticalCenter: parent.verticalCenter
                                PixBox { width: 28; height: 16; radius: 4; u: 2; color: Cute.isLight ? Cute.paper : Cute.surface1; line: Cute.isLight ? Cute.subtext : "transparent" }
                                Rectangle { x: 28; y: 5; width: 2; height: 6; color: Cute.isLight ? Cute.subtext : Cute.surface1 }
                                Repeater { model: 5; Rectangle { required property int index; visible: bar.charge * 5 > index + 0.1; x: 4 + index * 4; y: 4; width: 4; height: 8; color: cell.tint } }
                            }
                            Words { anchors.verticalCenter: parent.verticalCenter; text: Math.round(bar.charge * 100) + (Cute.pref("barBatStyle") === "number" ? "%" : ""); color: Cute.isLight ? Cute.text : cell.tint }      // light: a pastel number on a pale pill can't be read
                        }
                        MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Panels.toggle("system") }
                    }
                }
            }
        }
    }
}
