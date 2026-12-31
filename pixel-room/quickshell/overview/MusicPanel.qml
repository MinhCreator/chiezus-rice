// My music panel (Super+M, the bar's music pill): the cover in pixels with a cat DJ, big controls, lyrics with romaji.
// Everything is created when it opens and thrown away when it closes, so it costs nothing in between.
// Keys: Space play · ← → 5 seconds · ↑ ↓ previous / next · R romaji · E equalizer · T my week · Esc close.
// Drag the record to move through the song. Testing: qs -c overview ipc call music tryit drop|calm|auto|swap|top|scratch|party|nightcap|phones
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris

Scope {
    id: root
    property bool romaji: true
    property bool eqOpen: false         // equalizer instead of the lyrics
    property var picked: null           // player chosen by hand
    property string last: ""            // the one that played most recently
    readonly property string home: Quickshell.env("HOME")

    readonly property var players: Mpris.players.values.filter(p => p && p.canControl)
    readonly property var player: {
        let l = players;
        return l.find(p => p === picked) || l.find(p => p.isPlaying) || l.find(p => p.dbusName === last) || l.find(p => p.trackTitle) || l[0] || null;
    }
    readonly property bool playing: !!player && player.isPlaying
    onPlayingChanged: if (playing) last = player.dbusName

    FileView {
        id: prefs
        path: root.home + "/.local/state/cute-music.json"
        printErrors: false
        onLoaded: try { root.romaji = JSON.parse(text()).romaji !== false; } catch (e) {}
    }
    function setRomaji(on) { romaji = on; prefs.setText(JSON.stringify({ romaji: on }) + "\n"); }

    // ---- my week: a song counts once it has played for half a minute. Kept 7 days, only here (~/.local/state/cute/music-week.json)
    property bool topOpen: false        // the poster instead of the lyrics
    onTopOpenChanged: if (topOpen) eqOpen = false
    onEqOpenChanged: if (eqOpen) topOpen = false
    property var week: ({})             // { "2026-12-31": { "artist\ntitle": 3 } }
    property bool weekReady: false
    property string counted: ""
    readonly property string songKey: player && player.trackArtist && player.trackTitle ? player.trackArtist + "\n" + player.trackTitle : ""
    onSongKeyChanged: if (count.running) count.restart()
    Timer { id: count; interval: 30000; running: root.playing && root.weekReady && root.songKey !== "" && root.counted !== root.songKey; onTriggered: root.addPlay() }
    function dayKey(back) { let d = new Date(); d.setDate(d.getDate() - back); return Qt.formatDate(d, "yyyy-MM-dd"); }
    function addPlay() {
        let w = {}, today = dayKey(0), k = songKey;
        for (let i = 0; i < 7; i++) { let d = dayKey(i); if (week[d]) w[d] = Object.assign({}, week[d]); }       // older days are let go
        w[today] = w[today] || {}; w[today][k] = (w[today][k] || 0) + 1;
        counted = k; week = w; weekFile.setText(JSON.stringify(w) + "\n");
    }
    readonly property var topSongs: {
        let n = {}; for (let i = 0; i < 7; i++) { let d = week[dayKey(i)] || {}; for (let k in d) n[k] = (n[k] || 0) + d[k]; }
        return Object.keys(n).map(k => ({ artist: k.split("\n")[0], title: k.split("\n")[1], n: n[k] })).sort((a, b) => b.n - a.n);
    }
    FileView {
        id: weekFile
        path: root.home + "/.local/state/cute/music-week.json"; printErrors: false
        onLoaded: { try { root.week = JSON.parse(text()) || {}; } catch (e) {} root.weekReady = true; }
        onLoadFailed: root.weekReady = true
    }
    property string force: ""           // testing: calm, or something to wear
    IpcHandler {
        target: "music"
        function tryit(what: string): string {
            let w = loader.item; if (!w) return "open the panel first";
            if (what === "drop") w.drop(); else if (what === "swap") w.swap(); else if (what === "top") root.topOpen = !root.topOpen;
            else if (what === "scratch") w.pawTest = !w.pawTest; else root.force = what === "auto" ? "" : what;
            return "tempo " + (w.tempo ? Math.round(60000 / w.tempo) : 0) + ", steps " + w.steps + ", calm " + w.calm + ", beats " + w.hits.length + ", loud " + w.fast.toFixed(2) + " / " + w.slow.toFixed(2) + ", drops " + w.drops;
        }
    }

    LazyLoader {
        id: loader
        active: Panels.alive("music")

        CutePanel {
            id: w
            panel: "music"
            bodyW: lines.length || root.eqOpen || root.topOpen || !!root.player ? 800 : 380
            bodyH: 480
            onGone: Panels.gone(panel)

            readonly property var p: root.player
            readonly property string title: p ? p.trackTitle || "" : ""
            readonly property string artist: p ? p.trackArtist || "" : ""
            readonly property real length: p && p.lengthSupported ? Math.max(0, p.length) : 0
            property real pos: 0
            property var lines: []
            readonly property int now: {            // index of the line being sung
                let i = -1, t = pos + 0.15;
                while (i + 1 < lines.length && lines[i + 1].t <= t) i++;
                return i;
            }
            function mmss(s) { s = Math.max(0, Math.floor(s)); return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0"); }
            function seek(s) { if (!p || !p.canSeek) return; s = Math.max(0, length ? Math.min(length - 1, s) : s); p.position = s; pos = s; }
            function tick() { pos = p ? p.position : 0; }

            // ---- the song's own colour, from its cover (for the record)
            property color songCol: tint
            property color discCol: tint        // what the record wears now: it changes while the record is in its sleeve
            onSongColChanged: if (!swapping) discCol = songCol
            Canvas {
                id: pick
                width: 10; height: 10; opacity: 0; renderStrategy: Canvas.Immediate
                readonly property string art: w.p ? w.p.trackArtUrl || "" : ""
                function look() { if (!art) { w.songCol = w.tint; return; } if (isImageLoaded(art)) requestPaint(); else loadImage(art); }
                onArtChanged: look()
                Component.onCompleted: look()
                onImageLoaded: requestPaint()
                onPaint: {
                    let c = getContext("2d"); c.reset();
                    if (!art || !isImageLoaded(art)) return;
                    c.drawImage(art, 0, 0, 10, 10);
                    let d = c.getImageData(0, 0, 10, 10).data, sx = 0, sy = 0, n = 0;
                    for (let i = 0; i < 100; i++) {                 // the main hue, weighted by how colourful each bit is
                        let q = Qt.rgba(d[i * 4] / 255, d[i * 4 + 1] / 255, d[i * 4 + 2] / 255, 1), k = q.hsvSaturation * q.hsvValue;
                        if (q.hsvHue < 0) continue;
                        sx += Math.cos(q.hsvHue * 2 * Math.PI) * k; sy += Math.sin(q.hsvHue * 2 * Math.PI) * k; n += k;
                    }
                    let h = Math.atan2(sy, sx) / (2 * Math.PI);
                    w.songCol = n < 2 ? Cute.pink : Qt.hsva(h < 0 ? h + 1 : h, 0.42, 1, 1);
                }
            }
            // ---- a new song: the record goes back in its sleeve, and the next one comes out in the new song's colour
            property bool swapping: false
            property string onDeck: ""          // the song whose record is out
            function swap() { swapping = true; swapT.restart(); }
            Timer { id: swapT; interval: 750; onTriggered: { w.discCol = w.songCol; w.swapping = false; dj.jump(); } }
            // ---- a big drop: suddenly much louder than the last few seconds. The crowd jumps, confetti, wild lights
            property real fast: 0               // how loud it is right now
            property real slow: 0               // ... and lately
            property double lastDrop: 0
            property double heardAt: 0
            property int drops: 0
            property bool party: false
            property int partyTick: 0
            function drop() { lastDrop = Date.now(); drops++; party = true; partyT.restart(); dj.jump(); }
            Timer { id: partyT; interval: 4500; onTriggered: w.party = false }
            Timer { running: w.party && w.shown; repeat: true; interval: 200; onTriggered: w.partyTick++ }
            // ---- a slow, quiet song (hardly any kicks in 10 seconds): soft lights, the crowd sways, the cat gets cozy
            property var hits: []               // when the last kicks were
            property bool slowSong: false
            readonly property bool calm: root.playing && !party && (root.force === "calm" || slowSong)
            property int sway: 0
            Timer { running: w.calm && w.shown; repeat: true; interval: 1300; onTriggered: w.sway++ }
            Timer { running: w.shown && root.playing && w.live; repeat: true; interval: 1000; onTriggered: {
                let now = Date.now(); w.hits = w.hits.filter(t => now - t < 10000);
                if (now - w.heardAt > 10000) w.slowSong = w.hits.length < (w.slowSong ? 11 : 7);
            } }
            readonly property int chase: calm ? sway : party ? partyTick : beat       // what the lights walk along to
            property bool pawTest: false

            // ---- the DJ booth around it all (card coordinates)
            readonly property real cw: bodyW + 48
            property int beat: 0
            Timer { running: w.shown && root.playing && !w.live; repeat: true; interval: 420; onTriggered: w.beat++ }     // no cava: a pretend beat
            // ---- the real music, 60 times a second: cava (cava.conf) gives 10 levels, bass first. Only while the panel shows and music plays.
            property var lv: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
            property bool live: false           // cava is talking
            property real bassAvg: 0
            property real prevBass: 0
            property double lastHit: 0
            Process {
                id: viz
                running: w.shown && root.playing
                command: ["cava", "-p", Quickshell.env("HOME") + "/.config/quickshell/overview/cava.conf"]
                onRunningChanged: { w.heardAt = Date.now(); w.hits = []; w.slowSong = false; w.fast = 0; w.slow = 0; if (!running) { w.live = false; w.lv = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]; } }
                stdout: SplitParser {
                    onRead: line => {
                        let a = line.split(";"); if (a.length < 10) return;
                        let raw = [], v = []; for (let i = 0; i < 10; i++) { raw.push(Math.min(1, (Number(a[i]) || 0) / 100)); v.push(Math.max(raw[i], w.lv[i] * 0.86)); }
                        w.lv = v; w.live = true;                                    // shown levels: jump up at once, fall gently
                        let loud = raw.reduce((x, y) => x + y, 0) / 10, at = Date.now();
                        w.fast += (loud - w.fast) * 0.1; w.slow += (loud - w.slow) * (at - w.heardAt < 2000 ? 0.05 : 0.005);
                        if (w.fast > 0.28 && w.fast > w.slow * 1.55 && at - w.heardAt > 6000 && at - w.lastDrop > 30000) w.drop();
                        // a beat: the raw bass JUMPS (not "is high"), so it fires on the hit itself instead of after it
                        let bass = (raw[0] + raw[1]) / 2, now = Date.now(), jump = bass - w.prevBass;
                        if (!ears.running && jump > 0.1 && bass > 0.25 && bass > w.bassAvg * 1.1 && now - w.lastHit > 180) { w.beat++; w.lastHit = now; }
                        w.prevBass = bass; w.bassAvg = w.bassAvg * 0.94 + bass * 0.06;
                    }
                }
            }
            // the beats themselves come from the desk widgets' kick listener (meter/beat.py), right as they start; without it, from cava as above
            property bool deaf: false
            property int pop: 0                 // the lamps' flash on a beat: 3 2 1 0
            Process {
                id: ears
                running: viz.running && !w.deaf && !fresh.running
                command: ["python3", Quickshell.env("HOME") + "/.config/quickshell/meter/beat.py", "tempo"]
                stdout: SplitParser { onRead: line => {
                    let a = line.split(" ");
                    if (a[0] === "tempo") { w.tempo = a[1] * 1000; w.tempoAt = Date.now() - a[2] * 1000; if (!baton.running) baton.next(0); } else w.beat++;
                } }
                onRunningChanged: if (!running) w.tempo = 0
                onExited: code => { if (code !== 0 && viz.running) w.deaf = true; }
            }
            // the song's tempo: a steady count for the cat, so it doesn't jump at every single kick
            property alias steps: dj.count      // testing: how often the cat has moved
            property real tempo: 0              // ms a beat, 0 = not known yet (the first seconds of a song)
            property double tempoAt: 0          // when one of its beats was
            Timer { id: fresh; interval: 100 }  // a new song: listen from the start again
            Timer {
                id: baton
                function next(gap) { let at = Date.now() + gap, k = Math.ceil((at - w.tempoAt) / w.tempo); interval = Math.max(1, Math.round(w.tempoAt + k * w.tempo - Date.now())); restart(); }
                onTriggered: if (w.shown && root.playing && w.tempo > 0) { dj.step(); next(w.tempo * 0.5); }
            }
            onBeatChanged: { pop = 3; popT.restart(); hits.push(Date.now()); }
            Timer { id: popT; interval: 70; repeat: true; onTriggered: if (--w.pop <= 0) { w.pop = 0; stop(); } }
            scene: [
                Canvas {                                // studio wall: foam tiles, a stage floor
                    anchors.fill: parent; renderStrategy: Canvas.Immediate
                    readonly property string key: [width, height, Cute.base].join()
                    onKeyChanged: requestPaint()
                    onPaint: {
                        let g = getContext("2d"), W = width, H = height, wall = Cute.isLight ? Cute.milk : Qt.tint(Cute.k("#9a6fb0"), Qt.alpha(Cute.shade, 0.6)), D = 506;
                        g.clearRect(0, 0, W, H); g.fillStyle = String(wall); g.fillRect(0, 0, W, H);
                        let flat = String(wall), tile = String(Cute.isLight ? Cute.milkLit : Qt.lighter(wall, 1.08));      // the two checker tones, worked out once
                        for (let y = 0, r = 0; y < D; y += 24, r++) for (let x = 0, k = 0; x < W; x += 24, k++) { g.fillStyle = (r + k) % 2 ? tile : flat; g.fillRect(x + 2, y + 2, 20, 20); }
                        g.fillStyle = String(Cute.isLight ? Cute.milkDeep : Cute.crust); g.fillRect(0, D, W, H - D);
                    }
                },
                Repeater {                              // light spots from the disco ball, wandering over the wall
                    model: root.playing ? 7 : 0
                    Rectangle { required property int index; readonly property real a: w.beat * 0.7 + index * 0.9; x: Math.round((w.cw * 0.5 + Math.cos(a) * w.cw * 0.42) / 6) * 6; y: Math.round((190 + Math.sin(a * 1.3) * 150) / 6) * 6; width: 12; height: 12; color: [Cute.accent, Cute.mint, Cute.butter, Cute.mauve][index % 4]; opacity: 0.35 }
                },
                Item {                                  // disco ball
                    x: 40; y: 0
                    Rectangle { x: 14; width: 4; height: 24; color: Cute.crust }
                    Item {                              // mirror tiles going round (one turn in 3 seconds), the lamp's glint stays put and pops on the beat
                        id: ball
                        property int turn: 0
                        x: -6; y: 22; width: 44; height: 44; clip: true
                        Timer { running: w.shown && root.playing; repeat: true; interval: 83; onTriggered: ball.turn = (ball.turn + 1) % 36 }
                        Canvas {                        // 36 drawings in one strip, drawn once; turning only slides it along
                            width: 22 * 36; height: 22; scale: 2; transformOrigin: Item.TopLeft; smooth: false
                            x: -ball.turn * 44
                            readonly property var cols: ["#cdb9f2", Cute.k("#8f7fb0"), "#f3ecff", Cute.k("#ffb3cf"), Cute.k("#6f5f92")].map(String)
                            onColsChanged: requestPaint()
                            onPaint: {
                                let g = getContext("2d"), T = Math.PI * 2;
                                g.clearRect(0, 0, width, height);
                                for (let y = 0; y < 22; y++) for (let x = 0; x < 22; x++) {
                                    let dx = x - 10.5, dy = y - 10.5;
                                    if (Math.hypot(dx, dy) > 11) continue;
                                    let half = Math.sqrt(121 - dy * dy), lon = Math.asin(Math.max(-1, Math.min(1, dx / half))), row = Math.floor(y / 3);
                                    for (let n = 0; n < 36; n++) {
                                        let tile = Math.floor(((lon - n * T / 36 + row * 0.26 + T * 2) % T) / (T / 12)), pick = (tile * 7 + row * 5 + (tile * row) % 3) % 9;
                                        g.fillStyle = cols[Math.hypot(dx, dy) > 10 ? (dx + dy > 6 ? 1 : 0) : pick < 3 ? 0 : pick < 6 ? 1 : pick < 7 ? 3 : pick < 8 ? 2 : 4];
                                        g.fillRect(n * 22 + x, y, 1, 1);
                                    }
                                }
                            }
                        }
                        Rectangle { x: 12; y: 10; width: 4; height: 4; color: "#ffffff" }
                        Rectangle { visible: w.pop > 0; x: 8; y: 10; width: 12; height: 4; color: "#ffffff" }
                        Rectangle { visible: w.pop > 0; x: 12; y: 6; width: 4; height: 12; color: "#ffffff" }
                    }
                },
                Item {                                  // speaker: the big cone thumps on every beat, the small one fizzes with the highs
                    id: spk
                    x: 30; y: 120 + Math.round(kick * 2) * 2; width: 64; height: 132
                    property real kick: 0
                    Connections { target: w; function onBeatChanged() { if (root.playing) { thump.stop(); spk.kick = 1; thump.start(); } } }
                    NumberAnimation { id: thump; target: spk; property: "kick"; to: 0; duration: 220; easing.type: Easing.OutQuad }
                    readonly property real lows: w.live ? (w.lv[0] + w.lv[1]) / 2 : 0
                    readonly property real highs: w.live ? (w.lv[6] + w.lv[7] + w.lv[8] + w.lv[9]) / 4 : 0
                    PixBox { anchors.fill: parent; radius: 10; u: 4; color: Cute.shade; line: Qt.alpha(w.tint, 0.5 + spk.kick * 0.5) }
                    Repeater { model: [[32, 40, 20, 0], [32, 96, 26, 1]]
                        Rectangle {
                            required property var modelData
                            readonly property real push: !root.playing ? 0 : modelData[3] ? Math.max(spk.kick, spk.lows * 0.6) * 8 : (w.live ? spk.highs * 6 : spk.kick * 4)
                            readonly property int r: modelData[2] + Math.round(push / 2) * 2
                            x: modelData[0] - r / 2; y: modelData[1] - r / 2; width: r; height: r; radius: 2
                            color: Qt.tint(Cute.surface1, Qt.alpha(w.tint, push / 16))
                            Rectangle { anchors.centerIn: parent; width: 8 + Math.round(parent.push / 4) * 2; height: width; color: Cute.surface0 }
                            Rectangle { visible: parent.modelData[3] && spk.kick > 0.4; anchors.centerIn: parent; width: parent.r + 8; height: width; color: "transparent"; border { width: 2; color: Qt.alpha(w.tint, spk.kick * 0.7) } }
                        } }
                },
                PixBox { x: 98; y: 62; width: 280; height: 210; radius: 14; u: 6; color: Cute.isLight ? Cute.k("#ff9dbf") : Cute.k("#ff9fbd"); line: Cute.isLight ? Cute.crust : Cute.k("#3a1f2b") },        // turntable deck
                Item { x: 344; y: 80                                                                   // where the tone arm turns (the arm itself lies on the record, see `arm`)
                    Rectangle { width: 20; height: 20; color: Cute.surface1 }
                },
                Repeater { model: 3; Rectangle { required property int index; x: 112 + index * 18; y: 254; width: 10; height: 6; color: root.playing && (w.beat + index) % 3 === 0 ? Cute.mint : Cute.surface1 } },
                Item {                                  // the booth in front: a row of lamps that plays the song. The bass is in the middle, the high
                    y: 504; width: 428; height: 30       // notes at the ends; each lamp gets brighter with its own notes, and a kick flashes out from the middle
                    Repeater { model: 24
                        Rectangle { id: lamp; required property int index
                            readonly property color own: [Cute.accent, Cute.butter, Cute.mint, Cute.mauve][(index + w.beat) % 4]      // the colours walk along on every beat
                            readonly property color off: Cute.isLight ? Cute.k("#fff0f5") : Cute.surface1
                            readonly property int far: index < 12 ? 11 - index : index - 12         // 0 in the middle .. 11 at the ends
                            // 0 (low) .. 4 (full), in whole steps like little pixel lamps
                            readonly property int step: !root.playing ? 0 : w.live ? Math.max(0, Math.min(4, Math.round((w.lv[Math.floor(far * 10 / 12)] - 0.12) * 5.5))) : (index + w.beat) % 4 === 0 ? 4 : 1
                            readonly property bool hot: root.playing && w.pop > 0 && far < 2 + (4 - w.pop) * 2 && far >= (3 - w.pop) * 2
                            x: 32 + index * 15; y: 8; width: 8; height: 6
                            color: hot ? Qt.tint(own, Qt.alpha("#ffffff", 0.75)) : !root.playing ? off : Qt.hsva(own.hsvHue, own.hsvSaturation, own.hsvValue * (0.86 + step * 0.035), 1)      /* always the full pastel, a touch softer when its notes are quiet */ } }
                }
            ]
            Timer { interval: 200; repeat: true; running: w.open; triggeredOnStart: true; onTriggered: if (!bar.dragging && !scratch.pressed) w.tick() }

            // lyrics: asked again when the song changes (a moment later, as title and artist arrive one by one)
            readonly property string song: artist + "\n" + title
            onReadyChanged: load()
            onSongChanged: { lines = []; wait.restart(); if (title) { if (onDeck && f === 1) swap(); onDeck = song; } heardAt = Date.now(); hits = []; slowSong = false; tempo = 0; fresh.restart(); }
            Timer { id: wait; interval: 250; onTriggered: w.load() }
            function load() { fetch.running = false; if (title && artist) { fetch.song = song; fetch.running = true; } }
            Process {
                id: fetch
                property string song
                command: [root.home + "/.config/quickshell/.venv/bin/python", Quickshell.shellPath("lyrics.py"), w.artist, w.title, String(Math.round(w.length))]
                stdout: StdioCollector {
                    onStreamFinished: {
                        if (fetch.song !== w.song) return;
                        try { w.lines = JSON.parse(text); } catch (e) { w.lines = []; }
                    }
                }
            }

            keys.Keys.onPressed: e => {
                e.accepted = true;
                let k = Vim.key(e, false), p = w.p;
                if (k === Qt.Key_Space) { if (p) p.togglePlaying(); }
                else if (k === Qt.Key_Left) w.seek(w.pos - 5);
                else if (k === Qt.Key_Right) w.seek(w.pos + 5);
                else if (k === Qt.Key_Up) { if (p && p.canGoPrevious) p.previous(); }
                else if (k === Qt.Key_Down) { if (p && p.canGoNext) p.next(); }
                else if (k === Qt.Key_E) { Cute.click(); root.eqOpen = !root.eqOpen; }
                else if (k === Qt.Key_T) { Cute.click(); root.topOpen = !root.topOpen; }
                else if (k === Qt.Key_R) root.setRomaji(!root.romaji);
                else e.accepted = false;
            }

            // ---- left: record, song, controls
            Item {
                id: left
                width: 380; height: parent.height

                Item {
                    id: disc
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 30
                    width: 216; height: 216
                    Item {                          // record, slides out of its sleeve while it plays, and turns like a real one (33 a minute)
                        id: vinyl
                        property int turn: 0            // which of the 24 drawings is showing; it stops where it is on pause
                        x: w.swapping ? 12 : root.playing || scratch.pressed ? 74 : 34; y: 26; width: 176; height: 176; clip: true
                        Behavior on x { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
                        Timer { running: w.shown && root.playing && !scratch.pressed; repeat: true; interval: 75; onTriggered: vinyl.turn = (vinyl.turn + 1) % 24 }
                        Canvas {                        // all 24 drawings in one strip, 1 px a dot, drawn once per colour; turning only slides the strip along
                            id: strip
                            readonly property var cols: [Cute.crust, Cute.surface1, Cute.surface0, w.discCol].map(String)
                            onColsChanged: requestPaint()
                            width: 44 * 24; height: 44; scale: 4; transformOrigin: Item.TopLeft; smooth: false
                            x: -vinyl.turn * 176
                            onPaint: {
                                let g = getContext("2d"), [ink, shine, groove, mid] = cols, T = Math.PI * 2;
                                g.clearRect(0, 0, width, height);
                                for (let y = 0; y < 44; y++)
                                    for (let x = 0; x < 44; x++) {
                                        let dx = x - 21.5, dy = y - 21.5, d = Math.hypot(dx, dy), r = Math.round(d);
                                        if (d > 21.8 || d < 1.6) continue;
                                        for (let n = 0; n < 24; n++) {
                                            let a = (Math.atan2(dy, dx) - n * T / 24 + T * 2) % T;       // where this dot sits on the record
                                            let glint = a < 0.55 || a > 3.1 && a < 3.4;                    // a wide glint, a thin one across from it
                                            let mark = (r === 17 || r === 18) && a > 1.45 && a < 1.8 || r === 13 && a > 4.5 && a < 5;     // two little marks in the song's colour
                                            g.fillStyle = d < 7 ? mid : mark ? mid : glint && r % 3 ? shine : r % 4 === 0 ? groove : ink;
                                            g.fillRect(n * 44 + x, y, 1, 1);
                                        }
                                    }
                            }
                        }
                    }
                    Canvas {                        // the tone arm: its needle walks from the edge to the middle as the song goes on
                        id: arm
                        x: 184; y: 30; width: 80; height: 136; renderStrategy: Canvas.Immediate
                        readonly property bool on: root.playing && !w.swapping
                        readonly property real part: w.length ? Math.min(1, w.pos / w.length) : 0
                        property int nx: on ? Math.round(12 - 8 * part) : 17
                        property int ny: on ? Math.round(29 - 4 * part) : 24
                        readonly property string key: [nx, ny, Cute.crust, Cute.accent].join()
                        onKeyChanged: requestPaint()
                        onPaint: {
                            let g = getContext("2d"); g.clearRect(0, 0, width, height);
                            let x0 = 16, y0 = 2, n = Math.max(Math.abs(nx - x0), Math.abs(ny - y0)), dot = (x, y, a, b, c) => { g.fillStyle = String(c); g.fillRect(x * 4, y * 4, a * 4, b * 4); };
                            for (let i = 0; i <= n; i++) dot(Math.round(x0 + (nx - x0) * i / n), Math.round(y0 + (ny - y0) * i / n), 1, 1, "#ffeaf3");
                            dot(x0 - 1, y0 - 1, 3, 3, Cute.crust); dot(x0, y0, 1, 1, "#ffeaf3");
                            dot(nx - 1, ny, 3, 4, "#ffeaf3"); dot(nx, ny + 1, 1, 2, Cute.accent);          // the head
                        }
                    }
                    MouseArea {                     // scratch: drag the record round, one turn = 15 seconds of the song; it plays from there when you let go
                        id: scratch
                        x: 188; y: 26; width: 62; height: 176
                        enabled: !!w.p && w.p.canSeek && w.length > 0 && !w.swapping
                        cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                        property real was: 0
                        property real goal: 0
                        property real spun: 0
                        property bool moved: false
                        function angle(e) { return Math.atan2(e.y + y - 114, e.x + x - 162); }
                        onPressed: e => { was = angle(e); goal = w.pos; spun = vinyl.turn; moved = false; Cute.click(); }
                        onPositionChanged: e => {
                            if (!pressed) return;
                            let a = angle(e), d = a - was; was = a;
                            if (d > Math.PI) d -= 2 * Math.PI; if (d < -Math.PI) d += 2 * Math.PI;
                            if (d) moved = true;
                            spun += d / (2 * Math.PI) * 24; vinyl.turn = ((Math.round(spun) % 24) + 24) % 24;
                            goal = Math.max(0, Math.min(w.length - 1, goal + d / (2 * Math.PI) * 15)); w.pos = goal;
                        }
                        onReleased: if (moved) w.seek(goal)
                    }
                    Item {                          // cover, in pixels
                        x: 12; y: 26; width: 176; height: 176
                        PixBox { anchors.fill: parent; radius: 12; color: Cute.shade }
                        Rectangle { x: 8; y: 8; width: 160; height: 160; color: Cute.surface0
                            PixSprite { anchors.centerIn: parent; visible: cover.status !== Image.Ready; art: "note"; c: 10; accent: w.tint } }
                        Image {
                            id: cover
                            x: 8; y: 8; width: 160; height: 160
                            source: w.p ? w.p.trackArtUrl || "" : ""
                            sourceSize { width: 64; height: 64 }
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true; smooth: false
                        }
                    }
                    PixSprite {                     // DJ
                        id: dj
                        property bool hop: false
                        readonly property bool paw: scratch.pressed || w.pawTest       // scratching: it comes over and puts a paw on the record
                        property int up: 0
                        function jump() { leap.restart(); }
                        SequentialAnimation { id: leap        // two little hops
                            loops: 2
                            PropertyAction { target: dj; property: "up"; value: 4 } PauseAnimation { duration: 60 }
                            PropertyAction { target: dj; property: "up"; value: 8 } PauseAnimation { duration: 110 }
                            PropertyAction { target: dj; property: "up"; value: 4 } PauseAnimation { duration: 60 }
                            PropertyAction { target: dj; property: "up"; value: 0 } PauseAnimation { duration: 90 }
                        }
                        property int side: 0           // -1 0 1: it sways to the other side on every beat
                        art: "cat"; c: 4; x: (paw ? 128 : 60) + side * 4; y: -26 + (hop ? 4 : 0) - up; body: Cute.butter; accent: Cute.accent; look: w.look; alive: w.shown
                        mood: paw || leap.running || w.party ? "happy" : root.playing && !w.calm ? (hop ? "happy" : "awake") : "sleepy"
                        // a kick: nod down, sway over, back up a moment later
                        property int count: 0
                        function step() {
                            if (paw || !root.playing) return;
                            count++;
                            if (w.calm) { if (count % 2) side = side > 0 ? -1 : 1; return; }        // cozy: a slow sway, every other beat
                            hop = true; side = side > 0 ? -1 : 1; nod.restart();
                        }
                        Connections { target: w; function onBeatChanged() { if (!w.tempo && !w.calm) dj.step(); } }      // until the tempo is known: the kicks
                        Connections { target: w; function onSwayChanged() { if (w.calm && !w.tempo) dj.side = w.sway % 2 ? 1 : -1; } }
                        CatHat {                    // party hat on New Year's Eve and Day, a nightcap from 22 to 5, headphones the rest of the time
                            c: 4; tint: w.discCol
                            readonly property date day: w.shown ? new Date() : new Date()
                            kind: ["party", "nightcap", "phones"].includes(root.force) ? root.force
                                : day.getMonth() === 11 && day.getDate() === 31 || day.getMonth() === 0 && day.getDate() === 1 ? "party" : day.getHours() >= 22 || day.getHours() < 5 ? "nightcap" : "phones"
                        }
                        Item {                      // a slow song: a blanket up to its chin
                            visible: w.calm; x: -4; y: 40; width: 88; height: 20
                            Rectangle { width: 88; height: 20; color: Cute.crust }
                            Rectangle { x: 4; y: 4; width: 80; height: 12; color: Cute.mauve }
                            Repeater { model: 10; Rectangle { required property int index; x: 4 + index * 8; y: index % 2 ? 4 : 8; width: 4; height: 4; color: Cute.pink } }
                        }
                        Item {                      // the paw on the record
                            visible: dj.paw; x: 62; y: 44 + (Math.floor(vinyl.turn / 2) % 4) * 4; width: 24; height: 32
                            Rectangle { width: 24; height: 28; color: Qt.tint(Qt.darker(dj.body, 2.1), Qt.alpha(Cute.crust, 0.35)) }
                            Rectangle { x: 4; width: 16; height: 24; color: dj.body }
                            Repeater { model: 2; Rectangle { required property int index; x: 4 + index * 12; y: 20; width: 4; height: 4; color: Cute.accent } }
                            Rectangle { x: 8; y: 12; width: 8; height: 4; color: Cute.accent }
                        }
                        Timer { id: nod; interval: 130; onTriggered: dj.hop = false }
                        Connections { target: root; function onPlayingChanged() { if (!root.playing) { dj.hop = false; dj.side = 0; } } }
                    }

                    Repeater {                      // little notes float up while it plays
                        model: ["note", "heart", "note"]
                        PixSprite {
                            id: note
                            required property string modelData
                            required property int index
                            property real t: 0
                            visible: root.playing
                            art: modelData; c: 3; accent: [Cute.mauve, Cute.accent, Cute.peach][index]; body: Cute.accent
                            x: disc.width + 4 + index * 12 + (Math.round(t * 8) % 2) * 4
                            y: Math.round((70 - t * 90) / 4) * 4
                            opacity: t <= 0 || t >= 1 ? 0 : t > 0.75 ? 0.5 : 1
                            SequentialAnimation on t {
                                running: w.shown && root.playing; loops: Animation.Infinite
                                PauseAnimation { duration: note.index * 900 }
                                NumberAnimation { from: 0; to: 1; duration: 2700 }
                                PauseAnimation { duration: (2 - note.index) * 900 }
                            }
                        }
                    }
                }

                Column {
                    id: names
                    anchors { top: disc.bottom; topMargin: 14; horizontalCenter: parent.horizontalCenter }
                    width: 340
                    spacing: 2
                    Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; text: w.title || "nothing playing"; textFormat: Text.PlainText; color: Cute.text; font { family: Cute.font; pixelSize: 21 } }
                    Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; text: w.title ? w.artist : "put on a song you like"; textFormat: Text.PlainText; color: Cute.subtext; font { family: Cute.font; pixelSize: 15 } }
                }

                Item {
                    id: bar
                    readonly property bool dragging: barMouse.pressed
                    readonly property real part: w.length ? Math.min(1, w.pos / w.length) : 0
                    visible: !!w.p && w.length > 0
                    anchors { top: names.bottom; topMargin: 12; horizontalCenter: parent.horizontalCenter }
                    width: 320; height: 34
                    Repeater { model: 40; Rectangle { required property int index; x: index * 8; y: 6; width: 6; height: 8; color: (index + 0.5) / 40 <= bar.part ? w.tint : Cute.rest } }
                    PixSprite { art: "heart"; c: barMouse.containsMouse || bar.dragging ? 4 : 3; accent: Cute.accent; body: Cute.accent; x: Math.round(parent.width * bar.part - width / 2); y: 10 - height / 2 }
                    Text { y: 19; text: w.mmss(w.pos); color: Cute.subtext; font { family: Cute.font; pixelSize: 12 } }
                    Text { y: 19; anchors.right: parent.right; text: w.mmss(w.length); color: Cute.subtext; font { family: Cute.font; pixelSize: 12 } }
                    MouseArea {
                        id: barMouse
                        anchors { fill: parent; topMargin: -6; bottomMargin: 8 }
                        hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        function at(x) { return Math.max(0, Math.min(1, x / width)) * w.length; }
                        onPressed: e => { Cute.click(); w.pos = at(e.x); }
                        onPositionChanged: e => { if (pressed) w.pos = at(e.x); }
                        onReleased: e => w.seek(at(e.x))
                    }
                }

                Row {
                    visible: !!w.p
                    anchors { top: names.bottom; topMargin: 54; horizontalCenter: parent.horizontalCenter }
                    spacing: 10
                    CuteIcon { anchors.verticalCenter: parent.verticalCenter; icon: "󰒝"; usable: !!w.p && w.p.shuffleSupported; on: usable && w.p.shuffle; onTapped: w.p.shuffle = !w.p.shuffle }
                    CuteIcon { anchors.verticalCenter: parent.verticalCenter; size: 48; icon: "󰒮"; usable: !!w.p && w.p.canGoPrevious; onTapped: w.p.previous() }
                    Item {
                        width: 64; height: 64
                        transform: Hop { press: pm.pressed }
                        PixBox { anchors.fill: parent; radius: 20; color: pm.containsMouse ? Qt.lighter(w.tint, 1.06) : w.tint }
                        PixIcon { anchors.centerIn: parent; anchors.verticalCenterOffset: pm.pressed ? 2 : 0; icon: root.playing ? "󰏤" : "󰐊"; size: 39; color: Cute.crust }
                        MouseArea { id: pm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { Cute.click(); w.p.togglePlaying(); } }
                    }
                    CuteIcon { anchors.verticalCenter: parent.verticalCenter; size: 48; icon: "󰒭"; usable: !!w.p && w.p.canGoNext; onTapped: w.p.next() }
                    CuteIcon {
                        anchors.verticalCenter: parent.verticalCenter
                        usable: !!w.p && w.p.loopSupported
                        on: usable && w.p.loopState !== MprisLoopState.None
                        icon: usable && w.p.loopState === MprisLoopState.Track ? "󰑘" : "󰑖"
                        onTapped: w.p.loopState = w.p.loopState === MprisLoopState.None ? MprisLoopState.Playlist : w.p.loopState === MprisLoopState.Playlist ? MprisLoopState.Track : MprisLoopState.None
                    }
                }
                Item {                              // nothing open: one button to fix that
                    visible: !w.p
                    anchors { top: names.bottom; topMargin: 30; horizontalCenter: parent.horizontalCenter }
                    width: spot.implicitWidth + 44; height: 48
                    transform: Hop { press: sm.pressed }
                    PixBox { anchors.fill: parent; radius: 16; color: sm.containsMouse ? Qt.lighter(w.tint, 1.06) : w.tint }
                    Text { id: spot; anchors.centerIn: parent; text: "open Spotify"; color: Cute.crust; font { family: Cute.font; pixelSize: 16 } }
                    MouseArea { id: sm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { Cute.click(); w.close(); Quickshell.execDetached(["gtk-launch", "spotify"]); } }
                }

                Item {                              // a little poster on the wall: my week (T)
                    x: -2; y: 424; width: 44; height: 52
                    transform: Hop { press: posterM.pressed }
                    PixBox { anchors.fill: parent; radius: 4; u: 4; color: posterM.containsMouse ? Qt.lighter(Cute.crust, 1.35) : Cute.isLight ? "#fff6fa" : Cute.crust; line: root.topOpen ? w.tint : Cute.isLight ? Cute.rim : Cute.surface1 }
                    Rectangle { x: 14; y: -4; width: 16; height: 8; color: Cute.butter }
                    PixSprite { x: 15; y: 9; art: "heart"; c: 2; accent: Cute.accent; body: Cute.accent }
                    Repeater { model: [[8, 12, 1], [18, 18, 0], [28, 8, 2]]; Rectangle { required property var modelData; x: modelData[0]; y: 44 - modelData[1]; width: 8; height: modelData[1]; color: [Cute.butter, Cute.pink, Cute.mint][modelData[2]] } }
                    MouseArea { id: posterM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { Cute.click(); root.topOpen = !root.topOpen; } }
                }
                Row {                               // bottom: which player (only when there's more than one)
                    anchors { bottom: parent.bottom; bottomMargin: 12; horizontalCenter: parent.horizontalCenter }
                    spacing: 6
                    Repeater {
                        model: root.players.length > 1 ? root.players.slice(0, 3) : []
                        CuteChip { required property var modelData; text: String(modelData.identity || "player").slice(0, 12); on: modelData === w.p; tint: w.tint; onTapped: root.picked = modelData }
                    }
                }
            }

            EqPage { visible: root.eqOpen; x: 396; y: 4; width: 404; height: parent.height - 18; tint: w.tint; go: root.playing && w.shown && root.eqOpen; beat: w.tempo ? w.steps : w.beat; calm: w.calm; levels: w.live && root.eqOpen ? w.lv : null; onBack: root.eqOpen = false }
            TopSongs { visible: root.topOpen; x: 396; y: 4; width: 404; height: parent.height - 18; tint: w.tint; songs: root.topSongs; onBack: root.topOpen = false }
            // ---- right: the DJ room. A marquee sign with the lyrics, a dance floor with a little crowd, two sweeping spotlights.
            Item {
                id: room
                visible: !root.eqOpen && !root.topOpen && !!w.p
                x: 396; y: 4
                width: 404; height: parent.height - 18
                readonly property bool go: root.playing && w.shown
                readonly property int signH: 300
                // the sign hangs on two chains
                Repeater { model: [70, 330]; Column { required property int modelData; x: modelData; y: -4; spacing: 2; Repeater { model: 2; Rectangle { width: 6; height: 4; color: Cute.subtext; opacity: 0.6 } } } }
                Item {
                    id: sign
                    width: parent.width; height: room.signH
                    PixBox { anchors.fill: parent; radius: 16; u: 6; color: Cute.mauve; line: Cute.isLight ? Cute.crust : Cute.k("#3a1f2b") }
                    // bulbs all around, chasing each other with the beat
                    Repeater {
                        model: 40
                        Rectangle {
                            required property int index
                            readonly property real t: index / 40
                            readonly property real per: 2 * (sign.width + sign.height - 40)
                            readonly property real d: t * per
                            readonly property real w1: sign.width - 20
                            readonly property real h1: sign.height - 20
                            x: Math.round(d < w1 ? 10 + d : d < w1 + h1 ? 10 + w1 : d < 2 * w1 + h1 ? 10 + w1 - (d - w1 - h1) : 10) - 3
                            y: Math.round(d < w1 ? 10 : d < w1 + h1 ? 10 + (d - w1) : d < 2 * w1 + h1 ? 10 + h1 : 10 + h1 - (d - 2 * w1 - h1)) - 3
                            width: 6; height: 6
                            readonly property bool lit: room.go ? (index + w.chase) % (w.party ? 2 : 3) === 0 : index % 2 === 0
                            color: lit ? (w.calm ? [Cute.butter, Cute.peach, Cute.pink, Cute.peach] : [Cute.butter, Cute.accent, Cute.mint, Cute.mauve])[(index + w.chase) % 4] : Qt.alpha(Cute.wash, 0.15)
                        }
                    }
                    // the LED screen
                    Item {
                        id: screen
                        x: 22; y: 22; width: parent.width - 44; height: parent.height - 44
                        PixBox { anchors.fill: parent; radius: 8; u: 4; color: Cute.isLight ? Cute.surface0 : Cute.crust }
                        Canvas {                        // LED dots
                            anchors.fill: parent
                            renderStrategy: Canvas.Immediate
                            onWidthChanged: requestPaint()
                            onPaint: { let g = getContext("2d"); g.clearRect(0, 0, width, height); g.fillStyle = "rgba(255,255,255,0.045)"; for (let y = 4; y < height - 2; y += 4) for (let x = 4; x < width - 2; x += 4) g.fillRect(x, y, 2, 2); }
                        }
                        ListView {
                            id: list
                            visible: w.lines.length > 0
                            anchors { fill: parent; leftMargin: 16; rightMargin: 16; topMargin: 6; bottomMargin: 42 }      // the words end above the eq / romaji buttons
                            clip: true
                            model: w.lines
                            currentIndex: w.now
                            header: Item { height: list.height * 0.36; width: 1 }
                            footer: Item { height: list.height * 0.5; width: 1 }
                            preferredHighlightBegin: height * 0.36 - 10; preferredHighlightEnd: height * 0.36 + 46
                            highlightRangeMode: ListView.ApplyRange
                            highlightMoveDuration: 420
                            highlightFollowsCurrentItem: true
                            spacing: 6
                            cacheBuffer: 400
                            delegate: Item {
                                id: line
                                required property var modelData
                                required property int index
                                readonly property bool on: index === w.now
                                readonly property bool two: root.romaji && modelData.r !== ""
                                width: list.width; height: words.height + 10
                                opacity: on ? 1 : lm.containsMouse ? 0.85 : Cute.isLight ? (index < w.now ? 0.6 : 0.82) : index < w.now ? 0.35 : 0.6
                                Behavior on opacity { NumberAnimation { duration: 250 } }
                                Column {
                                    id: words
                                    y: 5; width: parent.width
                                    spacing: 1
                                    Item {
                                        width: parent.width; height: main.height
                                        Text { visible: line.on && !Cute.isLight; x: 2; y: 2; width: parent.width; wrapMode: Text.WordWrap; text: main.text; textFormat: Text.PlainText; color: Qt.darker(w.tint, 2.2); font: main.font }       // glow under the lit line
                                        Text { id: main; width: parent.width; wrapMode: Text.WordWrap; text: line.modelData.x || "♪"; textFormat: Text.PlainText; color: line.on ? (Cute.isLight ? Qt.darker(w.tint, 1.3) : w.tint) : Cute.text; font { family: Cute.soft; pixelSize: line.on ? 20 : 18; weight: Font.DemiBold } }
                                    }
                                    Text { visible: line.two; width: parent.width; wrapMode: Text.WordWrap; text: line.modelData.r; textFormat: Text.PlainText; color: line.on ? Cute.pink : Cute.subtext; font { family: Cute.soft; pixelSize: 14 } }
                                }
                                MouseArea { id: lm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: w.seek(line.modelData.t) }
                            }
                        }
                        Repeater {                      // soft fade at the top and bottom of the screen
                            model: w.lines.length ? 2 : 0
                            Rectangle {
                                required property int index
                                readonly property color c: Cute.isLight ? Cute.surface0 : Cute.crust
                                x: 6; y: index ? parent.height - height - 42 : 4
                                width: parent.width - 12; height: 36
                                gradient: Gradient { GradientStop { position: index ? 1 : 0; color: c } GradientStop { position: index ? 0 : 1; color: Qt.alpha(c, 0) } }
                            }
                        }
                        // no words: a scrolling marquee
                        Item {
                            visible: !w.lines.length
                            anchors.fill: parent; clip: true
                            Text {
                                id: marquee
                                anchors.verticalCenter: parent.verticalCenter
                                text: fetch.running ? "finding the words..." : "no words for this one, just dance!"
                                color: w.tint; font { family: Cute.font; pixelSize: 31 }
                                property real off: 0
                                x: Math.round((parent.width - off) / 3) * 3
                                NumberAnimation on off { running: !w.lines.length && w.shown; from: 0; to: screen.width + marquee.implicitWidth; duration: 9000; loops: Animation.Infinite }
                            }
                        }
                        Row {                       // the sign's corner: equalizer, romaji
                            anchors { right: parent.right; bottom: parent.bottom; margins: 8 } spacing: 6
                            CuteChip { text: "eq"; tint: w.tint; onTapped: root.eqOpen = true }
                            CuteChip { visible: w.lines.some(l => l.r !== ""); text: "romaji"; on: root.romaji; tint: w.tint; onTapped: root.setRomaji(!root.romaji) }
                        }
                    }
                }
                // ---- the dance floor and the crowd
                Item {
                    id: floor
                    y: room.signH + 14; width: parent.width; height: parent.height - y
                    Repeater {                          // tiles, lighting up with the beat
                        model: 3 * 10
                        Rectangle {
                            required property int index
                            readonly property int r: Math.floor(index / 10)
                            readonly property int c: index % 10
                            readonly property real tw: 34 + r * 3
                            x: Math.round(floor.width / 2 + (c - 5) * tw + 2); y: floor.height - 76 + r * 24
                            width: tw - 4; height: 20
                            Rectangle { visible: false; width: parent.width; height: 3; color: [Cute.accent, Cute.peach, Cute.mauve, Cute.pink][(parent.c + parent.r) % 4]; opacity: 0.55 }
                            readonly property real th: [0.68, 0.38, 0.1][r]         // front row lights first, the back row only when it's loud
                            readonly property real level: w.live ? w.lv[c] : 0
                            readonly property bool lit: room.go && (w.party ? (c * 7 + r * 3 + w.partyTick * 5) % 3 > 0 : w.live ? level > th : (c * 7 + r * 3 + w.beat * 5) % 4 === 0)
                            readonly property color calm: { let h = [Cute.accent, Cute.peach, Cute.mauve, Cute.pink][(c + r) % 4]; return Cute.isLight ? Cute.candy(h, 0.68) : h; }      // resting colour (not re-worked every beat)
                            color: lit ? (w.calm ? [Cute.peach, Cute.butter, Cute.pink, Cute.mauve][(c + r) % 4] : w.party ? [Cute.accent, Cute.mint, Cute.butter, Cute.mauve, "#9fc4ff"][(c + r + w.partyTick) % 5] : w.live ? [Cute.accent, Cute.pink, Cute.peach, Cute.butter, Cute.mint, Cute.mint, "#9fc4ff", Cute.mauve, Cute.mauve, Cute.pink][c] : [Cute.accent, Cute.mint, Cute.butter, Cute.mauve][(c + r + w.beat) % 4]) : calm
                            opacity: Cute.isLight ? 1 : lit ? (w.party ? 1 : w.calm ? 0.7 : w.live ? 0.6 + 0.4 * Math.min(1, (level - th) / 0.25) : 1) : 0.45
                        }
                    }
                    Repeater {                          // a sparkle pops over a column when it peaks
                        model: 10
                        PixSprite {
                            required property int index
                            readonly property real tw: 34
                            visible: w.live && room.go && w.lv[index] > 0.9
                            art: "sparkle"; c: 1; body: Cute.butter; accent: Cute.butter
                            x: Math.round(floor.width / 2 + (index - 5) * tw + tw / 2 - width / 2); y: floor.height - 76 - height - 4 - Math.round((w.lv[index] - 0.9) * 60)
                        }
                    }
                    Repeater {                          // the little crowd: arms go up with the beat, glow sticks
                        model: 6
                        Item {
                            id: fan
                            required property int index
                            readonly property color hue: [Cute.pink, Cute.mauve, Cute.butter, Cute.accent, Cute.peach, Cute.mauve][index]
                            readonly property bool up: room.go && !w.calm && (w.party ? true : w.live ? w.lv[index % 3] > 0.5 : (w.beat + index) % 2 === 0)      // real music: arms up on the bass
                            readonly property color skin: Cute.isLight ? Cute.candy(hue, 0.45) : Cute.surface1
                            x: 26 + index * 62 + (index % 2) * 8 + (w.calm ? (w.sway % 2 ? 4 : -4) : 0); y: floor.height - 112 + (index % 2 ? 10 : 0) - (w.party ? ((index + w.partyTick) % 2 ? 16 : 4) : up && index % 3 === 0 ? 4 : 0)
                            width: 28; height: 52
                            Rectangle { x: 6; y: 0; width: 16; height: 14; color: fan.skin }          // head
                            Rectangle { x: 4; y: 14; width: 20; height: 26; color: fan.hue }         // body
                            Rectangle { x: fan.up ? -2 : 0; y: fan.up ? -6 : 16; width: 4; height: fan.up ? 18 : 16; color: fan.skin }
                            Rectangle { x: fan.up ? 26 : 24; y: fan.up ? -6 : 16; width: 4; height: fan.up ? 18 : 16; color: fan.skin }
                            Rectangle { x: fan.up ? -2 : 0; y: fan.up ? -14 : 30; width: 4; height: 8; color: fan.hue; visible: fan.index % 2 === 0 }     // glow stick
                            Rectangle { x: fan.up ? 26 : 24; y: fan.up ? -14 : 30; width: 4; height: 8; color: fan.hue; visible: fan.index % 2 === 1 }
                            Rectangle { x: 6; y: 0; width: 16; height: 2; color: fan.hue; opacity: 0.9 }                   // light on the hair
                        }
                    }
                }
                // ---- two spotlights sweeping over the room (drawn small, blown up = pixels)
                Item {
                    anchors.fill: parent
                    visible: room.go
                    layer { enabled: true; smooth: false; textureSize: Qt.size(101, 116) }
                    property real sw: 0
                    SequentialAnimation on sw { running: room.go; loops: Animation.Infinite
                        NumberAnimation { to: 1; duration: w.party ? 700 : w.calm ? 5200 : 2600; easing.type: Easing.InOutSine } NumberAnimation { to: 0; duration: w.party ? 700 : w.calm ? 5200 : 2600; easing.type: Easing.InOutSine } }
                    Canvas {
                        anchors.fill: parent
                        property real sw: parent.sw
                        onSwChanged: requestPaint()
                        onPaint: {
                            let g = getContext("2d"); g.clearRect(0, 0, width, height);
                            for (let [ox, col, ph] of [[0, w.calm ? Cute.peach : w.party ? Cute.accent : Cute.mauve, 0], [width, w.calm ? Cute.pink : Cute.mint, 1]]) {
                                let s = ph ? 1 - sw : sw, tx = width * (0.15 + 0.7 * s), ty = height - 10;
                                g.fillStyle = String(Qt.alpha(col, w.party ? 0.3 : 0.16));
                                g.beginPath(); g.moveTo(ox, room.signH + 6); g.lineTo(tx - 36, ty); g.lineTo(tx + 36, ty); g.closePath(); g.fill();
                            }
                        }
                    }
                }
            }
            Item {                                      // confetti on a drop
                anchors.fill: parent; anchors.margins: -20; clip: true; enabled: false
                Repeater { model: w.party ? 90 : 0
                    Rectangle { id: bit; required property int index
                        property real t: 0
                        readonly property real r1: (Math.sin(index * 12.9898) * 43758.5453) % 1; readonly property real r2: (Math.sin(index * 78.233) * 12543.123) % 1
                        width: index % 3 ? 8 : 4; height: index % 3 ? 4 : 8
                        color: [Cute.accent, Cute.butter, Cute.mint, Cute.mauve, Cute.pink, Cute.peach][index % 6]
                        x: Math.round((Math.abs(r1) * (parent.width - 16) + Math.sin(t * 9 + index) * 10) / 4) * 4; y: Math.round((t * (parent.height + 60) - 40) / 4) * 4
                        SequentialAnimation on t { running: w.party && w.shown; PauseAnimation { duration: Math.abs(bit.r2) * 1700 } NumberAnimation { from: 0; to: 1; duration: 1900 + Math.abs(bit.r1) * 800 } }
                    } }
            }
        }
    }
}
