// Super+, : my settings (opened through shell.qml: qs -c overview ipc call workshop toggle [page]), as a little workshop. A mouse mechanic keeps the drawers: me, my pieces, screen, sounds, naps.
// Only my own things. Light/dark = theme-toggle, brightness = brightnessctl, my pieces = the cute-* switches,
// night light / sounds / naps / my picture are saved in ~/.config/cute/settings.json through ~/.local/bin/cute-set. Opened with:  qs -c overview ipc call workshop toggle [page]
import QtQuick
import Quickshell
import Quickshell.Io
import "KeyNames.js" as KeyNames
import "Gestures.js" as Gestures

Pop {
    id: n
    title: "my workshop"
    cardWidth: 1000; ears: Cute.k("#d8d0e0")
    readonly property color ink: Cute.k("#3a1f2b")
    readonly property color paper: Cute.isLight ? "#fff6fa" : "#fbefd8"      // light: pink-white paper (cream went beige)
    function well(a) { return Cute.isLight ? Qt.alpha(Cute.k("#d06aa8"), a * 1.6) : Qt.alpha(n.ink, a); }      // little card fills: pink in light, not plum-on-cream beige
    readonly property color wood: Cute.room && !Cute.isLight ? "#6474c9" : "#a8703f"
    // the drawers on the left are categories; each has tabs along the top of its page
    readonly property var pages: [
        { id: "me", name: "me", art: "heart", say: "", tabs: [{ id: "profile", name: "profile", c: mePage }, { id: "help", name: "help & backup", c: helpPage }] },
        { id: "look", name: "look", art: "flower", say: "colours and how windows look.", tabs: [{ id: "colours", name: "colours", c: coloursPage }, { id: "windows", name: "windows", c: windowsPage }, { id: "fonts", name: "fonts", c: fontsPage }] },
        { id: "bar", name: "top bar", art: "boo", say: "make the bar yours!", tabs: [{ id: "barstyle", name: "style", c: barStylePage }, { id: "layout", name: "layout", c: barLayoutPage }, { id: "barpieces", name: "pieces", c: barPiecesPage }] },
        { id: "desktop", name: "desktop", art: "window", say: "the wallpaper and what sits on it.", tabs: [{ id: "wallpaper", name: "wallpaper", c: wallPage }, { id: "pieces", name: "my pieces", c: piecesPage }] },
        { id: "lock", name: "lock screen", art: "bigstar", say: "it's showtime!", tabs: [{ id: "lock", name: "lock screen", c: lockPage }] },
        { id: "pops", name: "pop-ups", art: "letter", say: "where should things pop up?", tabs: [{ id: "popups", name: "pop-ups", c: popsPage }] },
        { id: "screensound", name: "screen & sound", art: "sun", say: "light, dark, cosy... and loud?", tabs: [{ id: "screen", name: "screen", c: screenPage }, { id: "sounds", name: "sounds", c: soundsPage }, { id: "screens", name: "screens", c: screensPage }] },
        { id: "input", name: "mouse & keys", art: "pac0", say: "how the touchpad and mouse feel.", tabs: [{ id: "mouse", name: "mouse & touchpad", c: inputPage }, { id: "gestures", name: "gestures", c: gesturesPage }, { id: "keys", name: "keys", c: keysPage }] },
        { id: "naps", name: "naps", art: "moon", say: "when should we rest?", tabs: [{ id: "naps", name: "naps", c: napsPage }] }
    ]
    property int tab: 0
    readonly property var tabs: pages[page].tabs
    property int page: 0
    readonly property string myName: Cute.pref("name") || n.me.name || n.me.user || "you"
    property var col: ({})              // cute-colors status
    property int hue: 0                 // the colours I'm trying (not used until "use these")
    property var picks: ({})
    property string editing: "red"
    property bool skinsHidden: false
    property var desk: ({})             // which desk widgets are on (the meter shell's skins.json)
    property bool deskLocked: true
    property string deskFile: ""        // the meter shell keeps it in its own state folder: find it
    Process { running: n.open && !n.deskFile; command: ["bash", "-c", "grep -l '\"Visualizer\"' ~/.local/state/quickshell/by-shell/*/skins.json 2>/dev/null | head -1"]
        stdout: StdioCollector { onStreamFinished: n.deskFile = text.trim() } }
    FileView { path: n.deskFile; watchChanges: true; printErrors: false; onFileChanged: reload()
        onLoaded: try { let j = JSON.parse(text()), d = {}; for (let k in j.skins) d[k] = j.skins[k].enabled; n.desk = d; n.deskLocked = j.locked !== false; } catch (e) {} }
    property bool barHides: false
    property string sky: "auto"
    property bool placeSet: false       // ~/.config/cute/place.json has lat + lon (the numbers are never shown, so they can't end up in a screenshot)
    function savePlace(lat, lon) {
        let a = Number(String(lat).replace(",", ".")), o = Number(String(lon).replace(",", "."));
        if (String(lat).trim() === "" || String(lon).trim() === "" || isNaN(a) || isNaN(o) || Math.abs(a) > 90 || Math.abs(o) > 180) { n.talk("hmm, that doesn't look like a place. lat is -90 to 90, lon is -180 to 180."); return false; }
        n.run("f=~/.config/cute/place.json; mkdir -p ~/.config/cute && jq -n --argjson lat " + a + " --argjson lon " + o + " '{lat: $lat, lon: $lon}' > \"$f.tmp\" && mv \"$f.tmp\" \"$f\" && chmod 600 \"$f\"; command -v cute-weather >/dev/null && cute-weather >/dev/null 2>&1");
        n.placeSet = true; Cute.sfx("ok"); n.talk("got it! the sun and the weather follow you now."); return true;
    }
    property var pics: []               // profile pictures to choose from
    property bool choosingPic: false
    property int wallBump: 0
    property string said: ""            // the mouse's line; changes when something happens
    property var s: ({})                // my settings (cute-set)
    property var me: ({})
    property var flags: ({})
    property int light: -1              // brightness %
    readonly property bool dark: Qt.color(Cute.base).hslLightness < 0.5
    property int beat: 0
    property int tick: 0                // a faster beat for the dust
    Timer { running: n.open; repeat: true; interval: 120; onTriggered: n.tick++ }
    property real glow: 0
    SequentialAnimation on glow { running: n.open; loops: Animation.Infinite
        NumberAnimation { to: 1; duration: 1600; easing.type: Easing.InOutSine } NumberAnimation { to: 0; duration: 1600; easing.type: Easing.InOutSine } }
    Timer { running: n.open; repeat: true; interval: 450; onTriggered: n.beat++ }

    function show(p) {
        let i = pages.findIndex(x => x.id === p);
        if (i >= 0) { page = i; tab = 0; }
        else for (let j = 0; j < pages.length; j++) { let t = pages[j].tabs.findIndex(x => x.id === p); if (t >= 0) { page = j; tab = t; break; } }
        if (!open) Cute.sfx("open");
        open = true; keys.forceActiveFocus(); said = ""; refresh();
    }
    property int nextPage: 0
    property real swapY: 0              // the paper on the clipboard: 0 = in place
    property real swapA: 1
    function go(i) {
        i = (i + pages.length) % pages.length;
        if (i === page && !swap.running) return;
        nextPage = i; nextTab = 0; said = ""; hop.go(); Cute.sfx("tick"); swap.restart();
    }
    property int nextTab: 0
    function goTab(i) {
        if (i < 0 || i >= tabs.length || (i === tab && !swap.running)) return;
        nextPage = page; nextTab = i; said = ""; Cute.sfx("tick"); swap.restart();
    }
    SequentialAnimation {
        id: swap
        ParallelAnimation { NumberAnimation { target: n; property: "swapY"; to: 26; duration: 110; easing.type: Easing.InQuad } NumberAnimation { target: n; property: "swapA"; to: 0; duration: 110 } }
        ScriptAction { script: { if (n.page !== n.nextPage) n.tab = 0; n.page = n.nextPage; n.tab = Math.min(n.nextTab, n.pages[n.page].tabs.length - 1); n.swapY = -30; } }
        ParallelAnimation { NumberAnimation { target: n; property: "swapY"; to: 0; duration: 260; easing.type: Easing.OutBack; easing.overshoot: 2.2 } NumberAnimation { target: n; property: "swapA"; to: 1; duration: 140 } }
    }
    // --- the mouse keeps busy: hops, taps with the wrench, looks around, yawns
    property string act: ""
    property int pointX: -1             // where the pointer is, so the mouse can look at it
    Timer {
        running: n.open; repeat: true; interval: 4200 + Math.random() * 3000
        onTriggered: {
            n.act = ["tap", "hop", "look", "yawn", "tap"][Math.floor(Math.random() * 5)];
            if (n.act === "hop") hop.go();
            actEnd.restart();
        }
    }
    Timer { id: actEnd; interval: 1400; onTriggered: n.act = "" }
    // --- bursts where you click, confetti when new colours go on
    property int _b: 0
    function burst(x, y, big) { _b = (_b + 1) % 3; bursts.itemAt(_b).go(x, y, big); }
    property var confettiColours: []
    function confetti() { confettiColours = ["red", "pink", "mauve", "peach", "yellow", "teal"].map(k => n.tryColour(k)); rain.restart(); }
    property real rainT: 0
    NumberAnimation { id: rain; target: n; property: "rainT"; from: 0; to: 1; duration: 1800 }
    function talk(t) { said = t; }

    // ---- search: every setting's name, read from this file itself, so new settings are found without a list to keep
    property bool searching: false
    property string q: ""
    property int pick: 0
    property var index: []
    readonly property var extra: ({         // other words people use
        colours: "color colour palette theme pink preset share", screens: "monitor refresh rate hz resolution scale display size",
        screen: "brightness night light dark light mode theme", keys: "shortcut keybind hotkey remap", fonts: "font text size typeface letters",
        help: "backup export import setup doctor fix restore", profile: "name picture avatar update version", mouse: "touchpad pointer scroll click", gestures: "swipe three four finger fingers tap trackpad touchpad",
        wallpaper: "background wall picture", lock: "lockscreen password login clock friend bunny hat kirby snow transition melt greeting super l", pieces: "widgets desk skins meters", popups: "notifications letters position osd",
        sounds: "volume sfx sound effects", naps: "sleep idle lock suspend screensaver", windows: "gaps corners blur border animations opacity",
        barstyle: "island style bar kind", layout: "bar layout order position", barpieces: "workspaces battery weather clock tray" })
    FileView { path: Quickshell.shellPath("Workshop.qml"); printErrors: false; onLoaded: n.index = n.makeIndex(text()) }
    readonly property var partOf: ({ me: "profile", help: "help", colours: "colours", windows: "windows", fonts: "fonts", barStyle: "barstyle", barLayout: "layout",
        barPieces: "barpieces", wall: "wallpaper", pieces: "pieces", pops: "popups", screen: "screen", sounds: "sounds", screens: "screens", input: "mouse", gestures: "gestures", keys: "keys", naps: "naps" })
    function where(tid) { for (let a = 0; a < pages.length; a++) for (let b = 0; b < pages[a].tabs.length; b++) if (pages[a].tabs[b].id === tid) return [a, b]; return null; }
    function makeIndex(src) {
        let out = [];
        for (let a = 0; a < pages.length; a++) for (let b = 0; b < pages[a].tabs.length; b++) {      // every tab, with the other words people use
            let t = pages[a].tabs[b];
            out.push({ label: t.name, where: pages[a].name, page: a, tab: b, line: "", words: (t.name + " " + pages[a].name + " " + (extra[t.id] || "")).toLowerCase() });
        }
        let ids = [], re = /\n\s+id: (\w+)Page\b/g, m;          // each page's part of this file: "id: fontsPage" up to the next page
        while ((m = re.exec(src))) ids.push({ name: m[1], at: m.index });
        for (let k = 0; k < ids.length; k++) {
            let w = where(partOf[ids[k].name]); if (!w) continue;
            let part = src.slice(ids[k].at, k + 1 < ids.length ? ids[k + 1].at : src.length), lr = /label: "([^"]+)"/g, lm, labs = [];
            while ((lm = lr.exec(part))) labs.push({ text: lm[1], at: lm.index });
            for (let j = 0; j < labs.length; j++) {           // a setting: its name, plus the words on its hint and buttons
                let bit = part.slice(labs[j].at, Math.min(labs[j].at + 900, j + 1 < labs.length ? labs[j + 1].at : part.length));
                let said = (bit.match(/"[^"\\]{2,}"/g) || []).map(x => x.slice(1, -1)).filter(x => !/^[#~\/]|\.json|\.sh$/.test(x)).join(" ");
                let tb = pages[w[0]].tabs[w[1]];
                out.push({ label: labs[j].text, where: pages[w[0]].name + " → " + tb.name, page: w[0], tab: w[1], line: labs[j].text, words: (labs[j].text + " " + said + " " + tb.name + " " + (extra[tb.id] || "")).toLowerCase() });
            }
        }
        return out;
    }
    readonly property var found: {
        let w = q.toLowerCase().trim().split(/\s+/).filter(x => x);
        if (!w.length) return [];
        let r = [];
        for (let e of index) {
            if (!w.every(x => e.words.indexOf(x) >= 0)) continue;
            let l = e.label.toLowerCase(), sc = 0;
            for (let x of w) sc += l.startsWith(x) ? 4 : l.indexOf(x) >= 0 ? 3 : 1;
            if (!e.line) sc += 0.5;
            r.push({ e: e, sc: sc });
        }
        return r.sort((a, b) => b.sc - a.sc || a.e.label.length - b.e.label.length).slice(0, 7).map(x => x.e);
    }
    onQChanged: pick = 0
    function startSearch() { searching = true; q = ""; pick = 0; Cute.sfx("tick"); }
    function stopSearch() { searching = false; q = ""; keys.forceActiveFocus(); }
    property string flashLine: ""
    function jump(e) {
        if (!e) return;
        stopSearch(); Cute.sfx("ok");
        if (e.page !== page) { nextPage = e.page; nextTab = e.tab; hop.go(); swap.restart(); }
        else if (e.tab !== tab) { nextPage = page; nextTab = e.tab; swap.restart(); }
        flashLine = ""; flashLine = e.line; findIt.restart();
    }
    Timer { id: findIt; interval: 480; onTriggered: n.showLine() }
    function showLine() {
        if (!flashLine || !pageLoad.item) return;
        let hit = null;
        let walk = it => { if (hit || !it) return; if (it.label !== undefined && it.label === n.flashLine) { hit = it; return; } let ch = it.children || []; for (let i = 0; i < ch.length; i++) walk(ch[i]); };
        walk(pageLoad.item);
        if (!hit) return;
        let y = hit.mapToItem(pageLoad.item, 0, 0).y;
        pageScroll.contentY = Math.max(0, Math.min(pageScroll.contentHeight - pageScroll.height, y - 40));
        flash.y = y - 4; flash.height = hit.height + 8; blink.restart();
    }

    // ---- take it back: how things were when the workshop opened, one click to go back
    readonly property string undoFile: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/pinxie-undo.pinxie.tar.gz"
    readonly property string sumCmd: "H=$HOME; s=$(grep -l '\"Visualizer\"' $H/.local/state/quickshell/by-shell/*/skins.json 2>/dev/null | head -1); cat $H/.config/quickshell/overview/me.json $H/.config/quickshell/overview/bar.json $H/.config/cute/modes/custom.json $H/.config/cute/theme.json $H/.config/cute/windows.json $H/.config/cute/fonts.json $H/.config/cute/keys.json $H/.config/cute/gestures.json $H/.config/cute/lock.json $H/.config/quickshell/wall/wall.json $H/.config/quickshell/overview/osd.json $H/.config/cute/settings.json $H/.config/cute/eq.json $H/.config/cute/screens.json $s 2>/dev/null | md5sum | cut -c1-32"
    property string sumAtOpen: ""
    property string sumNow: ""
    readonly property bool changed: sumAtOpen !== "" && sumNow !== "" && sumNow !== sumAtOpen
    property bool undoing: false
    property var gestAtOpen: ({})        // (a file that wasn't there yet isn't in the undo pack)
    onOpenChanged: if (open) { gestAtOpen = gest; sumAtOpen = ""; sumNow = ""; snap.running = false; snap.running = true; } else { searching = false; q = ""; }
    Process { id: snap
        command: ["sh", "-c", "umask 077; [ -s ~/.config/cute/lock.json ] || echo {} > ~/.config/cute/lock.json; pinxie-setup save \"$1\" >/dev/null 2>&1; " + n.sumCmd, "sh", n.undoFile]
        stdout: StdioCollector { onStreamFinished: n.sumAtOpen = text.trim() } }
    Process { id: sum; command: ["sh", "-c", n.sumCmd]; stdout: StdioCollector { onStreamFinished: n.sumNow = text.trim() } }
    Timer { running: n.open && n.sumAtOpen !== "" && !n.undoing; repeat: true; interval: 1500; onTriggered: { sum.running = false; sum.running = true; } }
    Process { id: unsnap
        command: ["pinxie-setup", "load", n.undoFile]
        onExited: { if (JSON.stringify(n.gest) !== JSON.stringify(n.gestAtOpen)) n.saveGest(n.gestAtOpen); n.undoing = false; n.sumNow = n.sumAtOpen; n.refresh(); n.talk("all back to how it was when u opened me!"); Cute.sfx("ok"); } }
    function undo() { if (!changed || undoing) return; undoing = true; Cute.sfx("off"); talk("putting it all back..."); unsnap.running = true; }
    property bool typing: false
    function letGo() { typing = false; keys.forceActiveFocus(); }
    // ---- colours: the same sums as cute-colors, so the preview is what you get
    function hex2(c) { let x = Qt.color(c); return "#" + [x.r, x.g, x.b].map(v => Math.round(v * 255).toString(16).padStart(2, "0")).join(""); }
    function turned(c, h) { if (!h) return c; let x = Qt.color(c); if (x.hslSaturation <= 0 || (n.col.room && (x.hslHue * 360 < 195 || x.hslHue * 360 > 245))) return c; return n.hex2(Qt.hsla((x.hslHue + h / 360 + 1) % 1, x.hslSaturation, x.hslLightness, 1)); }
    function tryColour(k) {
        let o = n.col.orig || {};
        if (n.picks[k]) return n.picks[k];
        for (let p in n.picks) if (o[p] && o[k] && o[p].toLowerCase() === o[k].toLowerCase()) return n.picks[p];      // keys that shared a colour stay together
        return n.turned(o[k] || Cute.k("#ff00ff"), n.hue);
    }
    readonly property var colourKeys: [["red", "accent"], ["pink", n.col.room ? "sky" : "pink"], ["mauve", "lavender"], ["peach", "peach"], ["yellow", "butter"], ["teal", "mint"]]
    function swatches(k) {          // 12 of the same lightness, all around the wheel
        let o = Qt.color((n.col.orig || {})[k] || Cute.k("#ff8fb1")), l = [];
        for (let i = 0; i < 12; i++) l.push(n.hex2(Qt.hsla((o.hslHue + i / 12) % 1, Math.max(0.55, o.hslSaturation), o.hslLightness, 1)));
        return l;
    }
    function unsaved() { return n.hue !== (n.col.hue || 0) || JSON.stringify(n.picks) !== JSON.stringify(n.col.keys || {}); }
    function useColours() {
        if (!n.unsaved()) { n.talk("that's what you have!"); return; }
        Cute.sfx("ok"); n.talk("painting..."); colour.command = ["cute-colors", "apply", JSON.stringify({ hue: n.hue, keys: n.picks })]; colour.running = true;
    }

    property var upd: ({ checking: true })     // pinxie updates (pinxie-update check)
    function checkUpd(say) { n.upd = { checking: true }; upchk.say = !!say; upchk.running = false; upchk.running = true; }
    Process {
        id: upchk
        property bool say: false
        command: ["pinxie-update", "check"]
        stdout: StdioCollector { onStreamFinished: {
            let j = {}; try { j = JSON.parse(text); } catch (e) { j = { repo: "" }; }
            n.upd = j;
            if (upchk.say) n.talk(!j.repo ? "you made all of this, there's nothing newer than you!" : j.offline ? "I couldn't reach the internet..." : j.behind ? "ooh, " + j.behind + " new thing" + (j.behind > 1 ? "s" : "") + "!" : "all up to date!");
        } }
    }
    function refresh() { n.checkUpd(false); read.running = false; read.running = true; info.running = false; info.running = true; cs.running = false; cs.running = true; more.running = false; more.running = true; }
    function run(cmd) { Quickshell.execDetached(["setsid", "-f", "bash", "-c", cmd]); }
    function bridge(args, then_) {      // the old savers' words, said to cute-set
        let a = args.slice(), k = a[0], on = x => x === "true" ? "on" : "off";
        let c = k === "notify" ? ["ding", on(a[1])] : k === "night" ? ["night", on(a[1])] : k === "sfx" ? ["sfx", on(a[1]), a[2]] : k === "nap" ? ["nap", a[1], on(a[2]), a[3]] : a;
        sv.then_ = then_ || ""; sv.command = [Quickshell.env("HOME") + "/.local/bin/cute-set"].concat(c); sv.running = true;
    }
    function mins(sec) { return sec < 60 ? sec + " s" : Math.round(sec / 60) + " min"; }

    Process {                           // Serpantinum's settings + my switches + brightness, in one go
        id: read
        command: ["bash", "-c", "jq -c '{ding, night, warmth, sfx, sfxVol, nap: .naps}' ~/.config/cute/settings.json; echo; o=~/.config/quickshell; for f in bar osd notes clip gate; do printf '%s ' $f; jq -c .on $o/overview/$f.json 2>/dev/null || echo true; done; printf 'wall '; jq -c .on $o/wall/wall.json 2>/dev/null || echo false; printf 'light '; brightnessctl -m -d amdgpu_bl1 | cut -d, -f4 | tr -d %"]
        stdout: StdioCollector { onStreamFinished: {
            let f = {};
            for (let l of text.split("\n")) {
                if (l.startsWith("{")) { try { n.s = JSON.parse(l); } catch (e) {} continue; }
                let p = l.trim().split(" "); if (p.length !== 2) continue;
                if (p[0] === "light") n.light = Number(p[1]); else f[p[0]] = p[1] === "true";
            }
            n.flags = f;
        } }
    }
    Process {                           // about me and this computer
        id: info
        command: ["bash", "-c", "echo \"name $(getent passwd $USER | cut -d: -f5 | cut -d, -f1)\"; echo \"user $USER\"; echo \"host $(cat /etc/hostname)\"; echo \"up $(uptime -p | sed 's/^up //')\"; echo \"cpu $(grep -m1 'model name' /proc/cpuinfo | sed 's/.*: //; s/ w\\/.*//; s/ [0-9]*-Core Processor//')\"; echo \"mem $(free -m | awk '/Mem/{printf \"%.1f of %.0f GB\", $3/1024, $2/1024}')\"; echo \"disk $(df -h --output=avail / | tail -1 | tr -d ' ') free\"; echo \"bat $(cat /sys/class/power_supply/BAT*/capacity 2>/dev/null | head -1)\"; echo \"since $(head -1 /var/log/pacman.log | cut -c2-11)\"; echo \"apps $(pacman -Qq | wc -l)\""]
        stdout: StdioCollector { onStreamFinished: {
            let m = {};
            for (let l of text.split("\n")) { let i = l.indexOf(" "); if (i > 0) m[l.slice(0, i)] = l.slice(i + 1).trim(); }
            n.me = m;
        } }
    }
    Process {                           // my colours
        id: cs
        command: ["cute-colors", "status"]
        stdout: StdioCollector { onStreamFinished: { try { let j = JSON.parse(text); n.col = j; n.hue = j.hue || 0; n.picks = j.keys || {}; } catch (e) {} } }
    }
    Process {
        id: colour
        stdout: StdioCollector { onStreamFinished: { let ok = text.trim() === "ok"; n.talk(ok ? "all painted! apps like Spotify catch up when they restart." : "hmm, the paint didn't stick..."); if (ok) n.confetti(); cs.running = false; cs.running = true; } }
    }
    Process {                           // desk skins, bar hiding, sky, profile pictures
        id: more
        command: ["bash", "-c", "printf 'skins %s\\n' $(qs -c meter ipc call meter isHidden 2>/dev/null || echo false); printf 'hides %s\\n' $(qs -c overview ipc call bar status | jq -r .autohide); printf 'sky %s\\n' $(jq -r '.elev // \"auto\"' ~/.config/cute/daynight/daynight.json); printf 'place %s\\n' $(jq -e '.lat and .lon' ~/.config/cute/place.json >/dev/null 2>&1 && echo yes || echo no); find ~/Pictures/Profile -maxdepth 1 -type f \\( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' -o -iname '*.gif' \\) | sort | head -12 | sed 's/^/pic /'"]
        stdout: StdioCollector { onStreamFinished: {
            let p = [];
            for (let l of text.split("\n")) {
                let i = l.indexOf(" "), k = l.slice(0, i), v = l.slice(i + 1);
                if (k === "skins") n.skinsHidden = v === "true";
                else if (k === "hides") n.barHides = v === "true";
                else if (k === "sky") n.sky = v === "auto" ? "auto" : Number(v) >= 20 ? "day" : Number(v) >= -10 ? "sunset" : "night";
                else if (k === "pic") p.push(v);
                else if (k === "place") n.placeSet = v === "yes";
            }
            n.pics = p;
        } }
    }
    Process { id: chooser; command: ["zenity", "--file-selection", "--title=a picture of me", "--file-filter=pictures | *.png *.jpg *.jpeg *.webp *.gif"]
        stdout: StdioCollector { onStreamFinished: { let f = text.trim(); if (f) n.setPic(f); } } }
    function setPic(f) { n.choosingPic = false; Cute.sfx("ok"); n.bridge(["avatar", f], "ooh, new look!"); }
    Process { id: sv; property string then_: ""; stdout: StdioCollector { onStreamFinished: { if (text.trim() !== "ok") n.talk("hmm, that didn't stick..."); else if (sv.then_) n.talk(sv.then_); read.running = false; read.running = true; } } }

    // ---------------------------------------------------------------- the room
    back: Item {
        anchors.fill: parent
        Canvas {                        // pegboard
            anchors.fill: parent
            renderStrategy: Canvas.Immediate
            readonly property string redraw: [width, height, Cute.crust].join()
            onRedrawChanged: requestPaint()
            onPaint: {
                let g = getContext("2d"); g.clearRect(0, 0, width, height); g.fillStyle = String(Qt.alpha(Cute.shade, 0.35));
                for (let y = 58, r = 0; y < height - 70; y += 24, r++) for (let x = 14 + (r % 2) * 12; x < width - 8; x += 24) g.fillRect(x, y, 4, 4);
            }
        }
        // the work bench
        Rectangle { x: 0; y: parent.height - 30; width: parent.width; height: 30; color: Cute.isLight ? Cute.floorLight : Qt.tint(Cute.base, Qt.alpha(n.wood, 0.55)) }
        Rectangle { x: 0; y: parent.height - 30; width: parent.width; height: 4; color: Cute.isLight ? Cute.milkLine : Qt.tint(Cute.base, Qt.alpha(n.wood, 0.85)) }
        // a lamp hanging from the ceiling, glowing softly
        Item {
            x: 300; y: 0; width: 60; height: 60
            Rectangle { x: 28; width: 4; height: 14; color: Cute.crust }
            PixBox { x: 12; y: 14; width: 36; height: 16; radius: 6; u: 4; color: Cute.peach }
            Rectangle { x: 16; y: 30; width: 28; height: 4; color: Cute.butter; opacity: 0.6 + 0.4 * n.glow }
            Repeater { model: 3; Rectangle { required property int index; x: 22 - index * 12; y: 34 + index * 8; width: 16 + index * 24; height: 8; color: Cute.butter; opacity: (0.10 - index * 0.03) * (0.7 + 0.3 * n.glow) } }
        }
        // a cog on the wall that turns (two frames)
        Item {
            x: 190; y: 124; width: 40; height: 40
            Repeater {
                model: (n.beat % 2 ? ["....oo....", "..oooooo..", ".oooooooo.", ".ooo..ooo.", "ooo....ooo", "ooo....ooo", ".ooo..ooo.", ".oooooooo.", "..oooooo..", "....oo...."] : [".oo....oo.", ".oooooooo.", "..oooooo..", ".ooo..ooo.", ".oo....oo.", ".oo....oo.", ".ooo..ooo.", "..oooooo..", ".oooooooo.", ".oo....oo."]).join("").split("")
                Rectangle { required property string modelData; required property int index; visible: modelData === "o"; x: (index % 10) * 4; y: Math.floor(index / 10) * 4; width: 4; height: 4; color: Qt.alpha(Cute.mauve, 0.55) }
            }
        }
        // dust in the lamp light, drifting up
        Repeater {
            model: 7
            Rectangle {
                required property int index
                readonly property real t: ((n.tick * (0.6 + index * 0.13) + index * 37) % 100) / 100
                x: Math.round((24 + (index * 67) % 210 + Math.sin(t * 6.28 + index) * 12) / 4) * 4
                y: Math.round((520 - t * 470) / 4) * 4
                width: 4; height: 4; color: Cute.butter
                opacity: 0.35 * Math.sin(t * 3.14)
            }
        }
        // the mug on the bench, steaming
        Item {
            x: 226; y: parent.height - 52; width: 24; height: 22
            Rectangle { y: 6; width: 16; height: 16; color: Cute.pink }
            Rectangle { x: 16; y: 9; width: 6; height: 9; color: "transparent"; border { width: 3; color: Cute.pink } }
            Repeater { model: 2; Rectangle { required property int index; x: 3 + index * 7; y: -6 - (n.beat + index) % 3 * 4; width: 3; height: 4; color: Cute.text; opacity: 0.5 - (n.beat + index) % 3 * 0.15 } }
        }
        // tools hanging on the wall, top right
        Row {
            x: parent.width - width - 22; y: 14; spacing: 16
            PixSprite { art: "wrench"; c: 3; body: Cute.subtext; accent: Cute.subtext; rotation: 0 }
            Item { width: 10; height: 30; Rectangle { x: 3; width: 4; height: 16; color: Cute.butter } Rectangle { y: 16; width: 10; height: 14; color: Cute.accent } }
            Item { width: 22; height: 30; Rectangle { x: 9; width: 4; height: 12; color: Cute.subtext } Rectangle { y: 12; width: 22; height: 8; color: Cute.mauve } Rectangle { x: 4; y: 20; width: 14; height: 10; color: Cute.mauve } }
        }
    }

    Item {
        id: scene
        width: parent.width; height: 580
        Item {
            id: keys
            focus: n.open
            Keys.onPressed: e => {
                if ((e.key === Qt.Key_F && e.modifiers & Qt.ControlModifier) || (e.key === Qt.Key_Slash && !n.typing)) n.startSearch();
                else if (e.key === Qt.Key_Z && e.modifiers & Qt.ControlModifier && !n.typing) n.undo();
                else if (Vim.key(e, n.typing) === Qt.Key_Escape) n.close();
                else if (Vim.key(e, n.typing) === Qt.Key_Up || Vim.key(e, n.typing) === Qt.Key_Backtab || (Vim.key(e, n.typing) === Qt.Key_Tab && e.modifiers & Qt.ShiftModifier)) n.go(n.page - 1);
                else if (Vim.key(e, n.typing) === Qt.Key_Down || Vim.key(e, n.typing) === Qt.Key_Tab) n.go(n.page + 1);
                else if (/^[1-8]$/.test(e.text) && !n.typing) n.go(Number(e.text) - 1);
                else if (Vim.key(e, n.typing) === Qt.Key_Right && !n.typing) n.goTab(n.tab + 1);
                else if (Vim.key(e, n.typing) === Qt.Key_Left && !n.typing) n.goTab(n.tab - 1);
                else return;
                e.accepted = true;
            }
        }

        // ---- the mouse mechanic on the bench, with the drawer cabinet beside it
        Item {
            id: mech
            x: 0; y: 0; width: 230; height: scene.height
            Item {                      // what it says
                x: 4; y: 0; width: 222; height: say.implicitHeight + 20
                PixBox { anchors.fill: parent; radius: 8; u: 4; color: "#fff6fa" }
                Rectangle { x: 44; y: parent.height; width: 12; height: 4; color: "#fff6fa" } Rectangle { x: 48; y: parent.height + 4; width: 4; height: 4; color: "#fff6fa" }
                readonly property string full: n.said || n.pages[n.page].say || "hi " + n.myName + "! this is all you."
                property int shown: 0
                onFullChanged: shown = 0
                Timer { interval: 22; repeat: true; running: parent.shown < parent.full.length && n.open; onTriggered: parent.shown++ }
                Text { id: say; x: 10; y: 10; width: parent.width - 20; wrapMode: Text.Wrap; color: n.ink; opacity: 0; font { family: n.theme.font; pixelSize: 13 }
                    text: parent.full }          // sizes the bubble for the whole line
                Text { x: 10; y: 10; width: parent.width - 20; wrapMode: Text.Wrap; color: n.ink; font { family: n.theme.font; pixelSize: 13 }
                    text: parent.full.slice(0, parent.shown) }
            }
            Rectangle { x: mouseGuy.x + (mouseGuy.width - width) / 2; y: 150; width: 80; height: 6; color: Qt.rgba(0.1, 0, 0.05, 0.35) }
            PixSprite {
                id: mouseGuy
                art: "mousemech"; c: 4; body: "#d8d0e0"; accent: Cute.pink; alive: n.open
                mood: n.act === "yawn" ? "sleepy" : n.act === "tap" || swap.running ? "happy" : "awake"
                look: n.act === "look" ? (n.beat % 2 ? -1 : 1) : n.pointX < 0 ? 0 : n.pointX > 250 ? 1 : n.pointX < 20 ? -1 : 0
                x: Math.round((mech.width - width - 20) / 2 / 4) * 4; y: 154 - height       // centred, leaving room for the wrench on its right
                transform: Hop { id: hop; press: mm.pressed; high: 10 }
                MouseArea { id: mm; anchors.fill: parent; onClicked: { Cute.click(); n.talk(["squeak!", "need a hand?", "all tightened up.", "I like it here.", "you're doing great."][n.beat % 5]); } }
            }
            PixSprite {
                id: wrenchHand
                art: "wrench"; c: 3; body: Cute.subtext; accent: Cute.subtext; x: mouseGuy.x + mouseGuy.width - 10
                y: mouseGuy.y + 40 - (n.act === "tap" ? (n.tick % 4 < 2 ? 10 : 0) : 0)
            }
            Timer { running: n.act === "tap"; repeat: true; interval: 480; onTriggered: n.burst(mech.x + wrenchHand.x + 8, mech.y + wrenchHand.y + wrenchHand.height, false) }
            Repeater {                  // zzz when yawning
                model: 3
                Text { required property int index; visible: n.act === "yawn"; x: mouseGuy.x + 60 + index * 10; y: mouseGuy.y - index * 12 - (n.tick % 6); text: "z"; color: Cute.subtext; opacity: 1 - index * 0.25; font { family: n.theme.font; pixelSize: 12 + index * 3 } }
            }
            // drawers: a scrolly list (more pages than fit)
            Flickable {
                id: drawers
                x: 4; y: 166; width: 222; height: 386
                contentHeight: drawerCol.height; clip: true
                boundsBehavior: Flickable.StopAtBounds
                // keep the open page in view
                function show(i) { let top = i * 38, bot = top + 34; if (top < contentY) contentY = top; else if (bot > contentY + height) contentY = bot - height; }
                Connections { target: n; function onPageChanged() { drawers.show(n.page); } }
                Behavior on contentY { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
            Column {
                id: drawerCol
                spacing: 4
                Repeater {
                    model: n.pages
                    Item {
                        id: dr
                        required property var modelData
                        required property int index
                        readonly property bool on: index === n.page
                        width: 214; height: 34
                        transform: Hop { press: dm.pressed; high: 4 }
                        PixBox { x: dr.on ? 16 : dm.containsMouse ? 6 : 0; Behavior on x { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                            width: 198; height: 34; radius: 6; u: 4
                            color: dr.on ? Cute.pink : Cute.isLight ? (dm.containsMouse ? "#ffffff" : Cute.k("#fff0f5")) : dm.containsMouse ? Qt.tint(Cute.base, Qt.alpha(n.wood, 0.7)) : Qt.tint(Cute.base, Qt.alpha(n.wood, 0.5))
                            line: dr.on ? "#fff6fa" : "transparent"
                            PixSprite { x: 10; anchors.verticalCenter: parent.verticalCenter; art: dr.modelData.art; c: 2; body: dr.on ? n.ink : Cute.butter; accent: dr.on ? n.ink : Cute.pink }
                            Text { x: 44; anchors.verticalCenter: parent.verticalCenter; text: dr.modelData.name; color: dr.on ? n.ink : Cute.text; font { family: n.theme.font; pixelSize: 15 } }
                            Rectangle { anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } width: 14; height: 6; color: dr.on ? n.ink : Cute.butter }
                        }
                        MouseArea { id: dm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: n.go(dr.index) }
                    }
                }
            }
            }
            // little arrows: there's more up / down
            Repeater {
                model: [[true, drawers.contentY > 2], [false, drawers.contentY < drawers.contentHeight - drawers.height - 2]]
                Item {
                    required property var modelData
                    visible: modelData[1]
                    x: drawers.x + 91; y: modelData[0] ? drawers.y - 12 : drawers.y + drawers.height + 2; width: 16; height: 8
                    Rectangle { x: modelData[0] ? 6 : 0; y: modelData[0] ? 0 : 0; width: modelData[0] ? 4 : 16; height: 4; color: Cute.butter; opacity: 0.8 }
                    Rectangle { x: modelData[0] ? 0 : 6; y: 4; width: modelData[0] ? 16 : 4; height: 4; color: Cute.butter; opacity: 0.8 }
                    MouseArea { anchors { fill: parent; margins: -6 } cursorShape: Qt.PointingHandCursor; onClicked: drawers.contentY = modelData[0] ? 0 : drawers.contentHeight - drawers.height }
                }
            }
        }

        // ---- glass on top: watches the pointer and clicks (never takes them), bursts and confetti
        Item {
            anchors.fill: parent; z: 50
            HoverHandler { onPointChanged: n.pointX = point.position.x; onHoveredChanged: if (!hovered) n.pointX = -1 }
            PointHandler { acceptedButtons: Qt.LeftButton; onActiveChanged: if (active) n.burst(point.pressPosition.x, point.pressPosition.y, false) }
            Repeater { id: bursts; model: 3; Burst { art: "sparkle"; tint: Cute.butter } }
            Repeater {
                model: 36
                Rectangle {
                    required property int index
                    readonly property real start: (index * 0.61) % 1 * 0.35
                    readonly property real t: Math.max(0, Math.min(1, (n.rainT - start) / 0.65))
                    visible: rain.running && t > 0 && t < 1
                    x: Math.round(((index * 97) % 820 + Math.sin(t * 9 + index) * 10) / 4) * 4
                    y: Math.round((-20 + t * 540) / 4) * 4
                    width: index % 3 ? 8 : 12; height: index % 2 ? 8 : 12
                    color: n.confettiColours[index % 6] || Cute.accent
                }
            }
        }

        // ---- the clipboard with the page on it
        Item {
            id: board
            x: 244; y: 8; width: scene.width - 244; height: 558
            PixBox { anchors.fill: parent; radius: 10; u: 4; color: n.paper; line: Cute.isLight ? Cute.k("#e48bb8") : Qt.darker(n.paper, 1.6) }
            PixBox { anchors.horizontalCenter: parent.horizontalCenter; y: -8; width: 90; height: 20; radius: 6; u: 4; color: Cute.subtext }
            Text { visible: !n.searching; x: 22; y: 22 + Math.round(n.swapY / 2) * 2; opacity: n.swapA; text: n.pages[n.page].name; color: n.ink; font { family: n.theme.font; pixelSize: 21 } }
            Rectangle { x: 22; y: 54; width: parent.width - 44; height: 4; color: n.well(0.15) }
            Row {                                       // the tabs of this category (only when there's more than one)
                visible: n.tabs.length > 1 && !n.searching
                anchors { right: parent.right; rightMargin: 22 } y: 18; spacing: 4
                Repeater { model: n.tabs
                    Item { id: tb; required property var modelData; required property int index; readonly property bool on: index === n.tab
                        width: tbt.implicitWidth + 24; height: 34
                        transform: Hop { press: tbm.pressed; high: 3 }
                        PixBox { anchors.fill: parent; radius: 7; u: 3; color: tb.on ? Cute.pink : tbm.containsMouse ? n.well(0.25) : n.well(0.12); line: tb.on ? n.ink : "transparent" }
                        Text { id: tbt; anchors.centerIn: parent; text: tb.modelData.name; color: n.ink; font { family: n.theme.font; pixelSize: 14 } }
                        MouseArea { id: tbm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: n.goTab(tb.index) } } }
            }
            Row {                                       // search and take-it-back, by the title
                id: tools
                x: 22 + ttlW.implicitWidth + 16; y: 20; spacing: 6
                visible: !n.searching
                Text { id: ttlW; visible: false; text: n.pages[n.page].name; font { family: n.theme.font; pixelSize: 21 } }
                Item { width: 34; height: 30
                    transform: Hop { press: srm.pressed; high: 3 }
                    PixBox { anchors.fill: parent; radius: 7; u: 3; color: srm.containsMouse ? n.well(0.25) : n.well(0.12) }
                    Text { anchors.centerIn: parent; text: "󰍉"; color: n.ink; font { family: Cute.font; pixelSize: 16 } }
                    MouseArea { id: srm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: n.startSearch() } }
                Item { visible: n.changed || n.undoing; width: ut.implicitWidth + 22; height: 30
                    transform: Hop { press: um.pressed; high: 3 }
                    PixBox { anchors.fill: parent; radius: 7; u: 3; color: um.containsMouse ? Cute.butter : n.well(0.12); line: um.containsMouse ? n.ink : "transparent" }
                    Text { id: ut; anchors.centerIn: parent; text: n.undoing ? "putting back..." : "undo changes"; color: n.ink; font { family: n.theme.font; pixelSize: 13 } }
                    MouseArea { id: um; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: n.undo() } }
            }
            Item {                                      // the search: a field where the title was, the best matches where the page was
                id: finder
                visible: n.searching
                x: 22; y: 14; width: parent.width - 44; height: parent.height - 28
                onVisibleChanged: if (visible) qIn.forceActiveFocus()
                PixBox { width: parent.width; height: 40; radius: 8; u: 4; color: "#fff6fa"; line: n.ink }
                Text { x: 12; y: 10; text: "󰍉"; color: Qt.alpha(n.ink, 0.6); font { family: Cute.font; pixelSize: 17 } }
                TextInput {
                    id: qIn
                    x: 40; y: 10; width: parent.width - 60; color: n.ink; selectionColor: Cute.pink; clip: true
                    font { family: n.theme.font; pixelSize: 16 }
                    text: n.q; onTextEdited: n.q = text
                    Text { visible: !qIn.text; text: "find a setting..."; color: Qt.alpha(n.ink, 0.4); font: qIn.font }
                    Keys.onPressed: e => {
                        if (e.key === Qt.Key_Escape) n.stopSearch();
                        else if (e.key === Qt.Key_Down || e.key === Qt.Key_Tab) n.pick = Math.min(n.found.length - 1, n.pick + 1);
                        else if (e.key === Qt.Key_Up || e.key === Qt.Key_Backtab) n.pick = Math.max(0, n.pick - 1);
                        else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) n.jump(n.found[n.pick]);
                        else return;
                        e.accepted = true;
                    }
                }
                Column {
                    y: 52; width: parent.width; spacing: 4
                    Repeater { model: n.found
                        Item { id: hitRow; required property var modelData; required property int index
                            readonly property bool on: index === n.pick
                            width: parent.width; height: 44
                            PixBox { anchors.fill: parent; radius: 7; u: 3; color: hitRow.on ? Cute.pink : hm.containsMouse ? n.well(0.2) : n.well(0.08); line: hitRow.on ? n.ink : "transparent" }
                            Text { x: 14; anchors.verticalCenter: parent.verticalCenter; text: hitRow.modelData.label; color: n.ink; font { family: n.theme.font; pixelSize: 15 } }
                            Text { anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } text: hitRow.modelData.where; color: Qt.alpha(n.ink, 0.55); font { family: n.theme.font; pixelSize: 12 } }
                            MouseArea { id: hm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onEntered: n.pick = hitRow.index; onClicked: n.jump(hitRow.modelData) } } }
                    Text { visible: n.q.trim() !== "" && !n.found.length; topPadding: 6; text: "hmm, nothing called that"; color: Qt.alpha(n.ink, 0.55); font { family: n.theme.font; pixelSize: 14 } }
                }
            }
            Flickable {                                 // every page scrolls when it's taller than the board
                id: pageScroll
                x: 22; y: 70 + Math.round(n.swapY / 2) * 2; opacity: n.searching ? 0 : n.swapA; width: parent.width - 44; height: parent.height - 88
                clip: true; boundsBehavior: Flickable.StopAtBounds
                // measured a moment after the page changes size (measuring inside the binding loops)
                readonly property real want: pageLoad.item ? pageLoad.item.childrenRect.height + 16 : 0
                onWantChanged: Qt.callLater(() => pageScroll.contentHeight = Math.max(pageScroll.height, pageScroll.want))
                onHeightChanged: Qt.callLater(() => pageScroll.contentHeight = Math.max(pageScroll.height, pageScroll.want))
                Connections { target: n; function onTabChanged() { pageScroll.contentY = 0; } function onPageChanged() { pageScroll.contentY = 0; } }
                Loader { id: pageLoad; width: pageScroll.width; height: pageScroll.height; sourceComponent: n.tabs[n.tab] ? n.tabs[n.tab].c : null }
                Rectangle {                             // the setting you searched for glows for a moment
                    id: flash
                    x: -8; width: pageScroll.width + 16; radius: 6; color: Qt.alpha(Cute.accent, 0.12); border.width: 3; border.color: Cute.accent; opacity: 0
                    SequentialAnimation { id: blink
                        NumberAnimation { target: flash; property: "opacity"; to: 1; duration: 120 } PauseAnimation { duration: 500 }
                        NumberAnimation { target: flash; property: "opacity"; to: 0.2; duration: 220 } NumberAnimation { target: flash; property: "opacity"; to: 1; duration: 220 }
                        PauseAnimation { duration: 700 } NumberAnimation { target: flash; property: "opacity"; to: 0; duration: 400 } }
                }
            }
        }
    }

    // ---------------------------------------------------------------- little parts
    component Toggle: Item {            // a pixel switch
        id: tg
        property bool on: false
        signal flipped()
        width: 58; height: 30
        transform: Hop { press: tgm.pressed; high: 4 }
        PixBox { anchors.fill: parent; radius: 8; u: 4; color: tg.on ? "#a3e6da" : n.well(0.18) }
        PixBox { x: tg.on ? 32 : 4; y: 4; width: 22; height: 22; radius: 6; u: 4; color: tg.on ? n.ink : "#fff6fa"; Behavior on x { NumberAnimation { duration: 120 } } }
        MouseArea { id: tgm; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { Cute.sfx(tg.on ? "off" : "on"); tg.flipped(); } }
    }
    component Chip: Item {              // a small choice button
        id: ch
        property string text: ""
        property bool on: false
        property color tint: Cute.pink
        signal hit()
        width: Math.max(44, ct.implicitWidth + 22); height: 30
        transform: Hop { press: chm.pressed; high: 3 }
        PixBox { anchors.fill: parent; radius: 7; u: 4; color: ch.on ? ch.tint : chm.containsMouse ? n.well(0.16) : n.well(0.08); line: ch.on ? n.ink : "transparent" }
        Text { id: ct; anchors.centerIn: parent; text: ch.text; color: n.ink; font { family: n.theme.font; pixelSize: 13 } }
        MouseArea { id: chm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { if (!ch.on) Cute.sfx("tick"); ch.hit(); } }
    }
    component Line: Item {              // label on the left, anything on the right
        property alias label: lt.text
        property alias hint: lh.text
        default property alias side: rr.data
        id: ln
        // the words get whatever room the buttons leave, and wrap instead of running under them
        readonly property real room: Math.max(120, width - rr.width - 20)
        width: parent ? parent.width : 0
        height: Math.max(46, rr.childrenRect.height + 12, (lh.text ? lh.y + lh.height : lt.y + lt.height) + 8)
        Text { id: lt; width: ln.room; wrapMode: Text.Wrap; y: lh.text ? 5 : Math.max(5, (ln.height - height) / 2); color: n.ink; font { family: n.theme.font; pixelSize: 15 } }
        Text { id: lh; width: ln.room; wrapMode: Text.Wrap; y: lt.y + lt.height + 3; lineHeight: 1.1; color: Qt.alpha(n.ink, 0.55); font { family: n.theme.font; pixelSize: 12 } }
        Item { id: rr; anchors.right: parent.right; width: childrenRect.width; height: parent.height }
    }
    component Blocks: Item {            // 20 pixel blocks you click or drag (0..100)
        id: bl
        property int value: 0
        property color tint: Cute.accent
        signal picked(int v)
        width: 260; height: 22
        readonly property int shown: bm.pressed ? bm.v : value
        Row { spacing: 3; Repeater { model: 20; Rectangle { required property int index; width: 10; height: 22; color: (index + 1) * 5 <= bl.shown ? bl.tint : n.well(0.15) } } }
        MouseArea {
            id: bm; anchors.fill: parent; cursorShape: Qt.PointingHandCursor
            property int v: 0
            function at(x) { return Math.max(5, Math.min(100, Math.ceil(x / 13) * 5)); }
            onPressed: e => { v = at(e.x); Cute.sfx("tick"); }
            onPositionChanged: e => { let k = at(e.x); if (k !== v) { v = k; Cute.sfx("tick"); } }
            onReleased: bl.picked(v)
        }
    }

    // ---------------------------------------------------------------- pages
    Component { id: lockPage; Item { LockTheatre { shop: n; width: parent.width } } }
    Component {
        id: mePage
        Item {
            Item {                      // my picture, in a pixel frame: click to change it
                id: frame
                width: 140; height: 140
                transform: Hop { press: fm.pressed; high: 5 }
                PixBox { anchors.fill: parent; radius: 14; u: 6; color: Cute.pink; line: fm.containsMouse ? Cute.accent : n.ink }
                Image { anchors { fill: parent; margins: 12 } source: Cute.avatar ? "file://" + Cute.avatar : ""; fillMode: Image.PreserveAspectCrop; smooth: false; sourceSize: Qt.size(128, 128); cache: false }
                PixBox { visible: fm.containsMouse; anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 16 } width: 76; height: 24; radius: 6; u: 4; color: n.ink
                    Text { anchors.centerIn: parent; text: "change"; color: "#fff6fa"; font { family: n.theme.font; pixelSize: 12 } } }
                Repeater { model: [[-10, -10], [126, -10], [-10, 126], [126, 126]]
                    PixSprite { required property var modelData; x: modelData[0]; y: modelData[1]; art: "sparkle"; c: 2; body: Cute.butter; accent: Cute.butter; visible: (n.beat + modelData[0]) % 4 < 2 } }
                MouseArea { id: fm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { Cute.click(); n.choosingPic = !n.choosingPic; n.talk(n.choosingPic ? "which one?" : ""); } }
            }
            Column {
                x: 166; y: 4; spacing: 6
                Item {                  // my name: click to write a new one
                    width: 380; height: 40
                    Text { visible: !nameIn.visible; text: n.myName; color: n.ink; font { family: n.theme.font; pixelSize: 31 } }
                    PixSprite { visible: !nameIn.visible && nm.containsMouse; x: nameW.advanceWidth + 10; y: 10; art: "pencil"; c: 2; body: Cute.accent; accent: Cute.accent }
                    TextMetrics { id: nameW; font { family: n.theme.font; pixelSize: 31 } text: n.myName }
                    MouseArea { id: nm; visible: !nameIn.visible; width: nameW.advanceWidth + 40; height: 40; hoverEnabled: true; cursorShape: Qt.IBeamCursor
                        onClicked: { nameIn.text = n.myName; nameIn.visible = true; n.typing = true; nameIn.forceActiveFocus(); nameIn.selectAll(); n.talk("what should I call you?"); } }
                    PixBox { visible: nameIn.visible; width: 300; height: 40; radius: 8; u: 4; color: "#fff6fa"; line: Cute.accent }
                    TextInput {
                        id: nameIn; visible: false; x: 10; y: 4; width: 280; height: 34; maximumLength: 24; clip: true
                        color: n.ink; selectionColor: Cute.pink; selectedTextColor: n.ink; font { family: n.theme.font; pixelSize: 26 }
                        function done(keep) {
                            if (!visible) return;
                            visible = false; n.typing = false; keys.forceActiveFocus();
                            let t = text.trim();
                            if (keep && t && t !== n.myName) { Cute.setPref("name", t); Cute.sfx("ok"); n.talk("nice to meet you, " + t + "!"); } else n.talk("");
                        }
                        Keys.onPressed: e => { if (Vim.key(e, n.typing) === Qt.Key_Return || Vim.key(e, n.typing) === Qt.Key_Enter) { done(true); e.accepted = true; } else if (Vim.key(e, n.typing) === Qt.Key_Escape) { done(false); e.accepted = true; } }
                        onActiveFocusChanged: if (!activeFocus) done(true)
                    }
                }
                Text { text: (n.me.user || "") + " @ " + (n.me.host || ""); color: Qt.alpha(n.ink, 0.6); font { family: n.theme.font; pixelSize: 15 } }
                Item { width: 1; height: 4 }
                Text { text: n.me.since ? "together since " + n.me.since : ""; color: Cute.accent; font { family: n.theme.font; pixelSize: 15 } }
                Text { text: n.me.up ? "awake for " + n.me.up : ""; color: Qt.alpha(n.ink, 0.75); font { family: n.theme.font; pixelSize: 15 } }
            }
            // choosing a picture: the ones in Pictures/Profile, or any other
            Item {
                visible: n.choosingPic
                y: 156; width: parent.width; height: 120
                PixBox { anchors.fill: parent; radius: 10; u: 4; color: n.well(0.07) }
                Row {
                    x: 12; anchors.verticalCenter: parent.verticalCenter; spacing: 10
                    Repeater {
                        model: n.pics.slice(0, 6)
                        Item {
                            id: pp
                            required property string modelData
                            width: 72; height: 72
                            transform: Hop { press: ppm.pressed; high: 4 }
                            PixBox { anchors.fill: parent; radius: 8; u: 4; color: pp.modelData === Cute.avatar ? Cute.accent : ppm.containsMouse ? Cute.pink : n.well(0.15) }
                            Image { anchors { fill: parent; margins: 6 } source: "file://" + pp.modelData; sourceSize: Qt.size(64, 64); fillMode: Image.PreserveAspectCrop; smooth: false; asynchronous: true }
                            MouseArea { id: ppm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: n.setPic(pp.modelData) }
                        }
                    }
                    Chip { anchors.verticalCenter: parent.verticalCenter; text: "another..."; onHit: { chooser.running = true; n.talk("look in your folders!"); } }
                }
            }
            Grid {
                id: stats
                width: parent.width
                y: n.choosingPic ? 290 : 166; columns: 2; columnSpacing: 12; rowSpacing: 8
                Repeater {
                    model: [["brain", n.me.cpu, "bolt"], ["memory", n.me.mem, "chest"], ["space left", n.me.disk, "bin"], ["battery", n.me.bat ? n.me.bat + "%" : "", "heart"]]
                    Item {
                        required property var modelData
                        width: Math.floor((stats.width - 12) / 2); height: 46
                        PixBox { anchors.fill: parent; radius: 8; u: 4; color: n.well(0.07) }
                        PixSprite { x: 10; anchors.verticalCenter: parent.verticalCenter; art: parent.modelData[2]; c: 2; body: Cute.accent; accent: Cute.accent }
                        Text { x: 44; y: 5; text: parent.modelData[0]; color: Qt.alpha(n.ink, 0.55); font { family: n.theme.font; pixelSize: 12 } }
                        Text { x: 44; y: 22; width: parent.width - 54; elide: Text.ElideRight; text: parent.modelData[1] || "..."; color: n.ink; font { family: n.theme.font; pixelSize: 15 } }
                    }
                }
            }
            Line {
                visible: !n.choosingPic
                y: 272; label: "letters font"; hint: "song words and notifications"
                Row { anchors.verticalCenter: parent.verticalCenter; spacing: 8
                    Chip { text: "soft & round"; on: Cute.pref("softFont") !== "pixel"; onHit: { Cute.setPref("softFont", "soft"); n.talk("soft and round, like a marshmallow."); } }
                    Chip { text: "pixel"; on: Cute.pref("softFont") === "pixel"; onHit: { Cute.setPref("softFont", "pixel"); n.talk("pixels everywhere!"); } } }
            }
            Text { visible: !n.choosingPic; y: 318; width: parent.width; wrapMode: Text.Wrap; color: Qt.alpha(n.ink, 0.5); font { family: n.theme.font; pixelSize: 12 }
                text: "everything else stays in the pixel font, made for its exact sizes, so it always stays crisp." }
            Item {                      // pinxie updates: new things from github (pinxie-update)
                id: upCard
                visible: !n.choosingPic
                y: 342; width: parent.width; height: 48
                readonly property var u: n.upd
                readonly property bool fresh: !!(u.repo && u.behind > 0)
                PixBox { anchors.fill: parent; radius: 8; u: 4; color: upCard.fresh ? Qt.alpha(Cute.mint, 0.35) : n.well(0.07); line: upCard.fresh ? n.ink : "transparent" }
                PixSprite { x: 10; anchors.verticalCenter: parent.verticalCenter; art: upCard.fresh ? "sparkle" : "rocket"; c: 2; body: upCard.fresh ? Cute.butter : Cute.accent; accent: upCard.fresh ? Cute.butter : Cute.accent
                    visible: !upCard.fresh || n.beat % 2 === 0 }
                Text { x: 44; y: 6; text: "pinxie updates"; color: Qt.alpha(n.ink, 0.55); font { family: n.theme.font; pixelSize: 12 } }
                Text { x: 44; y: 23; width: parent.width - 44 - upRow.width - 20; elide: Text.ElideRight; color: n.ink; font { family: n.theme.font; pixelSize: 15 }
                    text: upCard.u.checking ? "looking for new things..." : !upCard.u.repo ? "this is the original pinxie ♡" : upCard.u.offline ? "couldn't reach github"
                        : upCard.u.behind ? upCard.u.behind + " new thing" + (upCard.u.behind > 1 ? "s" : "") + ": " + (upCard.u.news && upCard.u.news[0] || "") : "you're up to date ♡" }
                Row {
                    id: upRow
                    anchors { right: parent.right; rightMargin: 9; verticalCenter: parent.verticalCenter } spacing: 8
                    Chip { text: upCard.u.checking ? "checking..." : "check for updates"; on: !upCard.fresh; tint: Cute.pink
                        onHit: if (!n.upd.checking) n.checkUpd(true) }
                    Chip { visible: upCard.fresh; text: "update ♡"; tint: "#a3e6da"; on: true
                        onHit: { Cute.sfx("ok"); n.run("pinxie-update run"); n.talk("a little window opens and does the rest. log out and in after!"); } }
                }
            }
        }
    }

    Component {
        id: coloursPage
        Item {
            // a tiny desktop painted with the colours you're trying
            Item {
                id: mini
                width: 196; height: 132
                PixBox { anchors.fill: parent; radius: 10; u: 4; color: n.tryColour("base") ; line: n.ink }
                Rectangle { x: 10; y: 8; width: parent.width - 20; height: 14; color: n.tryColour("mantle") }
                Rectangle { x: 14; y: 12; width: 6; height: 6; color: n.tryColour("red") }
                Rectangle { x: 24; y: 12; width: 6; height: 6; color: n.tryColour("yellow") }
                Rectangle { x: parent.width - 44; y: 12; width: 26; height: 6; color: n.tryColour("text") }
                PixBox { x: 18; y: 34; width: 120; height: 78; radius: 8; u: 4; color: n.tryColour("surface0")
                    Rectangle { x: 10; y: 10; width: 70; height: 6; color: n.tryColour("text") }
                    Rectangle { x: 10; y: 22; width: 90; height: 4; color: n.tryColour("subtext0") }
                    Rectangle { x: 10; y: 30; width: 60; height: 4; color: n.tryColour("subtext0") }
                    Row { x: 10; y: 46; spacing: 4; Repeater { model: ["red", "pink", "mauve", "peach", "yellow", "teal"]; Rectangle { required property string modelData; width: 12; height: 18; color: n.tryColour(modelData) } } } }
                PixSprite { x: 146; y: 52; art: "mousemech"; c: 2; body: "#d8d0e0"; accent: n.tryColour("pink") }
            }
            Column {
                x: 214; width: parent.width - 214; spacing: 6
                Text { text: "tint of everything"; color: n.ink; font { family: n.theme.font; pixelSize: 15 } }
                Row {
                    spacing: 4
                    Repeater {
                        model: 12
                        Item {
                            id: hs
                            required property int index
                            readonly property int deg: index * 30
                            width: 24; height: 30
                            transform: Hop { press: hsm.pressed; high: 3 }
                            PixBox { anchors.fill: parent; radius: 5; u: 2; color: n.turned((n.col.orig || {}).base || Cute.k("#482a37"), hs.deg); line: n.hue === hs.deg ? Cute.accent : "transparent" }
                            Rectangle { anchors.centerIn: parent; width: 8; height: 8; color: n.turned((n.col.orig || {}).red || Cute.k("#ff8fb1"), hs.deg) }
                            MouseArea { id: hsm; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { n.hue = hs.deg; Cute.sfx("tick"); n.talk(hs.deg === 0 ? (n.col.room ? "like the room!" : "your pink!") : "ooh, try it on?"); } }
                        }
                    }
                }
                Text { topPadding: 6; text: "colours"; color: n.ink; font { family: n.theme.font; pixelSize: 15 } }
                Row {
                    spacing: 3
                    Repeater {
                        model: n.colourKeys
                        Item {
                            id: ck
                            required property var modelData
                            readonly property bool on: n.editing === modelData[0]
                            width: 52; height: 50
                            transform: Hop { press: ckm.pressed; high: 3 }
                            PixBox { anchors.fill: parent; radius: 7; u: 4; color: ck.on ? n.well(0.14) : "transparent" }
                            PixBox { anchors.horizontalCenter: parent.horizontalCenter; y: 4; width: 26; height: 22; radius: 5; u: 2; color: n.tryColour(ck.modelData[0]); line: n.ink }
                            Text { anchors.horizontalCenter: parent.horizontalCenter; y: 31; text: ck.modelData[1]; color: n.ink; font { family: n.theme.font; pixelSize: 12 } }
                            MouseArea { id: ckm; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { n.editing = ck.modelData[0]; Cute.sfx("tick"); } }
                        }
                    }
                }
            }
            // swatches for the colour being picked
            Item {
                y: 148; width: parent.width; height: 46
                PixBox { anchors.fill: parent; radius: 8; u: 4; color: n.well(0.07) }
                Row {
                    x: 10; anchors.verticalCenter: parent.verticalCenter; spacing: 5
                    Repeater {
                        model: n.swatches(n.editing)
                        Item {
                            id: sw
                            required property string modelData
                            readonly property bool on: n.tryColour(n.editing).toLowerCase() === modelData.toLowerCase()
                            width: 32; height: 30
                            transform: Hop { press: swm.pressed; high: 3 }
                            PixBox { anchors.fill: parent; radius: 6; u: 2; color: sw.modelData; line: sw.on ? n.ink : "transparent" }
                            MouseArea { id: swm; anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                onClicked: { let p = Object.assign({}, n.picks); p[n.editing] = sw.modelData; n.picks = p; Cute.sfx("tick"); n.talk("pretty!"); } }
                        }
                    }
                    Chip { text: "follow tint"; on: !n.picks[n.editing]; onHit: { let p = Object.assign({}, n.picks); delete p[n.editing]; n.picks = p; } }
                }
            }
            Row {
                y: 210; spacing: 8
                Chip { text: "use these"; tint: "#a3e6da"; on: n.unsaved(); onHit: n.useColours() }
                Chip { text: n.col.room ? "back to the room's " + n.col.room : "back to my pink"; onHit: { n.hue = 0; n.picks = {}; Cute.sfx("off"); colour.command = ["cute-colors", "reset"]; colour.running = true; n.talk("back to the original!"); } }
                Chip { text: "forget changes"; visible: n.unsaved(); onHit: { n.hue = n.col.hue || 0; n.picks = n.col.keys || {}; n.talk("as you were."); } }
                Chip { text: "share mine..."; onHit: n.colourFile("share") }
                Chip { text: "open a shared one..."; onHit: n.colourFile("take") }
            }
            // ready-made palettes (Presets.qml)
            Chip { x: parent.width - width; y: 250; text: "match my wallpaper"; on: n.col.follow !== false
                onHit: { let to = n.col.follow === false; Cute.sfx(to ? "ok" : "off"); colour.command = ["cute-colors", "follow", to ? "on" : "off"]; colour.running = true; n.talk(to ? "colours follow the room now!" : "ok, colours stay put."); } }
            Text { y: 256; text: "ready-made"; color: n.ink; font { family: n.theme.font; pixelSize: 15 } }
            Row {
                y: 282; spacing: 8
                Repeater { model: Presets.list
                    Item { id: pre; required property var modelData
                        readonly property bool on: Presets.isOn(modelData, Cute.isLight)
                        width: prt.implicitWidth + 36; height: 32
                        transform: Hop { press: prm.pressed; high: 3 }
                        PixBox { anchors.fill: parent; radius: 7; u: 4; color: pre.on ? Cute.pink : prm.containsMouse ? n.well(0.16) : n.well(0.08); line: pre.on ? n.ink : "transparent" }
                        Rectangle { x: 8; y: 9; width: 14; height: 14; color: Presets.accent(pre.modelData, Cute.isLight); border.color: n.ink; border.width: 1 }
                        Text { id: prt; x: 28; anchors.verticalCenter: parent.verticalCenter; text: pre.modelData.name; color: n.ink; font { family: n.theme.font; pixelSize: 13 } }
                        MouseArea { id: prm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: { if (pre.on) return; Presets.use(pre.modelData); n.hue = pre.modelData.hue; n.picks = {}; Cute.sfx("ok"); n.confetti(); n.talk("painting everything " + pre.modelData.name + "..."); } } } }
            }
            // my saved colour sets
            Text { y: 326; text: "my colour sets"; color: n.ink; font { family: n.theme.font; pixelSize: 15 } }
            Flow {
                id: setsFlow
                y: 352; width: parent.width; spacing: 8
                Repeater {
                    model: Object.keys(n.col.sets || {})
                    Item {
                        id: cset
                        required property string modelData
                        readonly property var v: n.col.sets[modelData]
                        width: sn.implicitWidth + 50; height: 32
                        transform: Hop { press: csm.pressed; high: 3 }
                        PixBox { anchors.fill: parent; radius: 7; u: 4; color: csm.containsMouse ? n.well(0.16) : n.well(0.08) }
                        Rectangle { x: 8; y: 9; width: 14; height: 14; color: cset.v.keys && cset.v.keys.red ? cset.v.keys.red : n.turned((n.col.orig || {}).red || Cute.k("#ff8fb1"), cset.v.hue || 0) }
                        Rectangle { x: 22; y: 9; width: 14; height: 14; color: n.turned((n.col.orig || {}).base || Cute.k("#482a37"), cset.v.hue || 0) }
                        Text { id: sn; x: 42; anchors.verticalCenter: parent.verticalCenter; text: cset.modelData; color: n.ink; font { family: n.theme.font; pixelSize: 13 } }
                        MouseArea { id: csm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; acceptedButtons: Qt.LeftButton | Qt.RightButton
                            onClicked: e => {
                                if (e.button === Qt.RightButton) { Cute.sfx("off"); colour.command = ["cute-colors", "forget", cset.modelData]; colour.running = true; n.talk("forgot " + cset.modelData + "."); return; }
                                Cute.sfx("ok"); colour.command = ["cute-colors", "load", cset.modelData]; colour.running = true; n.talk("putting on " + cset.modelData + "...");
                            } }
                    }
                }
                Item {                  // save the colours you have now as a set
                    width: 190; height: 32
                    PixBox { anchors.fill: parent; radius: 7; u: 4; color: "#fff6fa"; line: setIn.activeFocus ? Cute.accent : Qt.alpha(n.ink, 0.25) }
                    Text { visible: !setIn.text && !setIn.activeFocus; x: 10; anchors.verticalCenter: parent.verticalCenter; text: "+ save as a set..."; color: Qt.alpha(n.ink, 0.5); font { family: n.theme.font; pixelSize: 13 } }
                    TextInput {
                        id: setIn; x: 10; width: 170; anchors.verticalCenter: parent.verticalCenter; maximumLength: 18; clip: true
                        color: n.ink; font { family: n.theme.font; pixelSize: 13 }
                        onActiveFocusChanged: n.typing = activeFocus
                        Keys.onPressed: e => {
                            if (Vim.key(e, n.typing) === Qt.Key_Return || Vim.key(e, n.typing) === Qt.Key_Enter) {
                                let t = text.trim().replace(/[^\w \-]/g, "");
                                if (t) { Cute.sfx("ok"); colour.command = ["cute-colors", "save", t]; colour.running = true; n.talk("saved " + t + "!"); }
                                text = ""; keys.forceActiveFocus(); e.accepted = true;
                            } else if (Vim.key(e, n.typing) === Qt.Key_Escape) { text = ""; keys.forceActiveFocus(); e.accepted = true; }
                        }
                    }
                }
            }
            Text { y: setsFlow.y + setsFlow.height + 12; width: parent.width; wrapMode: Text.Wrap; color: Qt.alpha(n.ink, 0.5); font { family: n.theme.font; pixelSize: 12 }
                text: (n.dark ? "these are your dark-mode colours" : "these are your light-mode colours") + ". right click a set to forget it. sets save what you've used, so press \"use these\" first." }
        }
    }

    Component {
        id: barLayoutPage
        Item {
            id: layoutBox
            readonly property bool isle: (Cute.pref("barMode") || "windows") === "island"
            width: parent ? parent.width : 0; height: isle ? isleLay.height : 410
            Column {                                    // island mode: what the island shows, small and open, and in which order
                id: isleLay
                visible: layoutBox.isle
                width: parent.width; spacing: 10
                readonly property var small: Cute.pref("islandSmall") || ["ws"]
                readonly property var rows: Cute.pref("islandTiles") || ["ws", "info", "song", "quick"]
                readonly property var names: ({ ws: "workspaces", info: "weather · clock · battery", song: "the song", quick: "buttons" })
                readonly property var hues: ({ ws: Cute.pink, info: Cute.butter, song: Cute.mauve, quick: Cute.mint })
                readonly property var tall: ({ ws: 26, info: 52, song: 52, quick: 30 })
                function move(k, by) { let l = rows.slice(), i = l.indexOf(k), j = i + by; if (j < 0 || j >= l.length) return; l.splice(i, 1); l.splice(j, 0, k); Cute.click(); Cute.setPref("islandTiles", l); }
                function flip(k) { Cute.click(); Cute.setPref("islandTiles", rows.includes(k) ? rows.filter(x => x !== k) : rows.concat([k])); }

                Text { text: "when it's small"; color: n.ink; font { family: n.theme.font; pixelSize: 17 } }
                Row { spacing: 6
                    Repeater { model: [["ws", "workspace"], ["time", "time"], ["weather", "weather"], ["battery", "battery"], ["letters", "letters"]]
                        Chip { required property var modelData; text: modelData[1]
                            on: isleLay.small.includes(modelData[0])
                            onHit: Cute.setPref("islandSmall", on ? isleLay.small.filter(k => k !== modelData[0]) : isleLay.small.concat([modelData[0]])) } } }
                Row { spacing: 6
                    Text { anchors.verticalCenter: parent.verticalCenter; text: "while music plays:"; color: Qt.alpha(n.ink, 0.6); font { family: n.theme.font; pixelSize: 13 } }
                    Repeater { model: [["add", "dancer joins"], ["only", "only the dancer"], ["off", "no dancer"]]
                        Chip { required property var modelData; text: modelData[1]; on: (Cute.pref("islandMusic") || "add") === modelData[0]; onHit: { Cute.setPref("islandMusic", modelData[0]); Cute.sfx("tick"); } } } }
                Item { width: 1; height: 6 }
                Text { text: "when it's open"; color: n.ink; font { family: n.theme.font; pixelSize: 17 } }
                Text { text: "top to bottom, like the island. use the arrows to move a row, the eye to hide it."; width: parent.width; wrapMode: Text.Wrap; color: Qt.alpha(n.ink, 0.55); font { family: n.theme.font; pixelSize: 12 } }
                Item {                                  // a little island with the rows stacked in order
                    width: parent.width; height: card.height
                    PixBox { id: card; anchors.horizontalCenter: parent.horizontalCenter; width: 330; height: stack.height + 24; radius: 12; u: 2
                        color: Cute.isLight ? "#fff6fa" : Cute.base; line: Qt.alpha(Cute.mint, 0.5)
                        Column {
                            id: stack
                            x: 12; y: 12; width: parent.width - 24; spacing: 6
                            Repeater {
                                model: isleLay.rows
                                Item {
                                    id: rw
                                    required property string modelData
                                    required property int index
                                    width: stack.width; height: isleLay.tall[modelData] ?? 30
                                    PixBox { anchors.fill: parent; radius: 6; u: 2; color: Qt.alpha(isleLay.hues[rw.modelData], 0.22); line: Qt.alpha(isleLay.hues[rw.modelData], 0.5) }
                                    Text { x: 10; anchors.verticalCenter: parent.verticalCenter; text: isleLay.names[rw.modelData]; color: Cute.text; font { family: Cute.font; pixelSize: 13 } }
                                    Row { anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter } spacing: 2
                                        CuteIcon { size: 24; icon: "󰁝"; opacity: rw.index > 0 ? 1 : 0.25; onTapped: isleLay.move(rw.modelData, -1) }
                                        CuteIcon { size: 24; icon: "󰁅"; opacity: rw.index < isleLay.rows.length - 1 ? 1 : 0.25; onTapped: isleLay.move(rw.modelData, 1) }
                                        CuteIcon { size: 24; icon: "󰈈"; onTapped: isleLay.flip(rw.modelData) } }
                                }
                            }
                            Text { visible: isleLay.rows.length === 0; text: "nothing! the island stays small"; color: Cute.subtext; font { family: Cute.font; pixelSize: 12 } }
                        }
                    }
                }
                Row {                                   // hidden rows: tap to bring back
                    visible: ["ws", "info", "song", "quick"].some(k => !isleLay.rows.includes(k))
                    anchors.horizontalCenter: parent.horizontalCenter; spacing: 6
                    Text { anchors.verticalCenter: parent.verticalCenter; text: "hidden:"; color: Qt.alpha(n.ink, 0.55); font { family: n.theme.font; pixelSize: 12 } }
                    Repeater { model: ["ws", "info", "song", "quick"].filter(k => !isleLay.rows.includes(k))
                        Chip { required property string modelData; text: "+ " + isleLay.names[modelData]; onHit: isleLay.flip(modelData) } }
                }
            }
            Item {
                id: barSpots
                visible: !layoutBox.isle
                width: parent.width; height: 352
                readonly property var spots: Object.assign({ ws: "middle", sky: "middle", song: "middle", bell: "middle", tray: "middle", bat: "middle" }, Cute.pref("barPlace") || {})
                readonly property var parts: [["ws", ({ pac: "pac-man", kitty: "kitty", bunny: "bunny" })[Cute.pref("barSkin") || "pac"] ?? "pac-man", ({ pac: "pac0", kitty: "kit0", bunny: "bun0" })[Cute.pref("barSkin") || "pac"] ?? "pac0"], ["sky", "weather", "cloud"], ["song", "song", "note"], ["bat", "battery", "bolt"], ["bell", "bell", "letter"], ["tray", "tray", "panel"]]
                // the order of pieces (inside a box they sit in this order)
                readonly property var order: { let o = (Cute.pref("barOrder") || []).filter(k => parts.some(p => p[0] === k)); for (let p of parts) if (!o.includes(p[0])) o.push(p[0]); return o; }
                readonly property var names: ({ left: "left", middle: "middle", right: "right", off: "not on the bar" })
                // move piece k to box v; `before` = the piece it goes in front of ("" = at the end of the box)
                function put(k, v, before) {
                    before = before || "";
                    if (before === k) return;
                    let ord = order.filter(x => x !== k);
                    if (before) ord.splice(ord.indexOf(before), 0, k); else ord.push(k);
                    let same = spots[k] === v;
                    if (JSON.stringify(ord) !== JSON.stringify(order)) Cute.setPref("barOrder", ord);
                    if (!same) { let o = Object.assign({}, spots); o[k] = v; Cute.setPref("barPlace", o); }
                    Cute.sfx("tick");
                    if (same) { n.talk("shuffled!"); return; }
                    let nm = parts.find(p => p[0] === k)[1];
                    n.talk(v === "off" ? nm + " is off the bar." : nm + " goes " + v + "!");
                    // moved onto the bar = wanted: a piece that was switched off in the pieces tab comes on
                    if (v !== "off") {
                        if ((k === "bell" || k === "tray") && !Cute.pref(k === "bell" ? "barBell" : "barTray")) Cute.setPref(k === "bell" ? "barBell" : "barTray", true);
                        if (k === "bat") { if (Cute.pref("barBattery") === false) Cute.setPref("barBattery", "always"); else if (Cute.pref("barBattery") === true) n.talk("battery goes " + v + "! it shows when it's low (pieces tab)"); }
                        if (k === "song" && Cute.pref("barSong") === false) Cute.setPref("barSong", true);
                    }
                }
                property string dragging: ""


                // a live peek at the bar: a strip of screen with the three windows as they'll look
                Item {
                    id: peekBar
                    width: parent.width; height: 62
                    PixBox { anchors.fill: parent; radius: 10; u: 2; color: Cute.k("#2a1d29"); line: Qt.alpha(n.ink, 0.35) }
                    Repeater { model: 7; Rectangle { required property int index; x: 20 + index * 86 + (index % 2) * 30; y: 46 - (index % 3) * 6; width: 4; height: 4; color: "#ffffff"; opacity: 0.12 + (index % 3) * 0.06 } }
                    Text { anchors { right: parent.right; rightMargin: 10; bottom: parent.bottom; bottomMargin: 5 } text: "your bar, live"; color: Qt.alpha("#ffffff", 0.35); font { family: n.theme.font; pixelSize: 10 } }
                    Repeater {
                        model: ["left", "middle", "right"]
                        Item {
                            id: spotBox
                            required property string modelData
                            readonly property var here: barSpots.order.filter(k => barSpots.spots[k] === spotBox.modelData)
                            visible: here.length > 0
                            width: icons.implicitWidth + 20; height: 26; y: 14
                            x: modelData === "left" ? 14 : modelData === "right" ? peekBar.width - width - 14 : (peekBar.width - width) / 2
                            Behavior on width { NumberAnimation { duration: 160 } }
                            PixBox { anchors.fill: parent; radius: 6; u: 2; color: Cute.base; line: Qt.alpha(Cute.mint, 0.5) }
                            Repeater {                  // the cat ears ride on the window with the weather
                                model: Cute.pref("barEars") && spotBox.here.includes("sky") ? [0, 1] : []
                                Rectangle { required property int modelData; x: modelData ? spotBox.width - 14 : 6; y: -4; width: 8; height: 4; color: Qt.alpha(Cute.mint, 0.7) }
                            }
                            Row { id: icons; anchors.centerIn: parent; spacing: 8
                                Repeater { model: spotBox.here
                                    PixSprite { required property string modelData; anchors.verticalCenter: parent.verticalCenter
                                        art: (barSpots.parts.find(p => p[0] === modelData) || [])[2] || "dot"; c: 2
                                        body: ({ ws: Cute.accent, sky: Cute.k("#f1cfe2"), song: Cute.pink, bat: Cute.butter, bell: Cute.butter, tray: Cute.mauve })[modelData]; accent: Cute.accent } } }
                        }
                    }
                    Text { visible: !barSpots.order.some(k => barSpots.spots[k] !== "off"); anchors.centerIn: parent; text: "an empty bar! drag something up ♡"; color: Qt.alpha("#ffffff", 0.5); font { family: n.theme.font; pixelSize: 12 } }
                }
                Text { y: 72; width: parent.width; elide: Text.ElideRight; color: Qt.alpha(n.ink, 0.6); font { family: n.theme.font; pixelSize: 12 }
                    text: "drag pieces between the boxes · drop on a piece to go in front of it · click one to move it along" }
                // the bar, as three boxes
                Row {
                    y: 96; spacing: 8
                    Repeater { model: [["left", Cute.accent], ["middle", Cute.mint], ["right", Cute.mauve]]
                        BarSpot { required property var modelData; host: barSpots; shop: n; spot: modelData[0]; tint: modelData[1]; width: (barSpots.width - 16) / 3; height: 132 } }
                }
                BarSpot { y: 238; host: barSpots; shop: n; spot: "off"; tint: Cute.butter; width: parent.width; height: 64 }
                Row {
                    y: 316; spacing: 6
                    Text { anchors.verticalCenter: parent.verticalCenter; text: "quick picks"; color: n.ink; font { family: n.theme.font; pixelSize: 14 } }
                    Repeater { model: [
                            ["all middle", { ws: "middle", sky: "middle", song: "middle", bell: "middle", tray: "middle", bat: "middle" }],
                            ["left + right", { ws: "left", sky: "right", song: "right", bell: "right", tray: "right", bat: "right" }],
                            ["spread out", { ws: "left", sky: "middle", song: "right", bell: "right", tray: "right", bat: "right" }]]
                        Chip { required property var modelData; text: modelData[0]; on: JSON.stringify(modelData[1]) === JSON.stringify(barSpots.spots) && barSpots.order.join() === "ws,sky,song,bat,bell,tray"
                            onHit: { Cute.setPref("barPlace", modelData[1]); Cute.setPref("barOrder", ["ws", "sky", "song", "bat", "bell", "tray"]); Cute.sfx("tick"); n.talk("ta-da!"); } } }
                }
            }
        }
    }

    Component {
        id: barPiecesPage
        Column {
            width: parent ? parent.width : 0; spacing: 0
            Item {                              // a heading
                width: parent.width; height: 40
                PixSprite { y: 14; art: "pac0"; c: 2; body: Cute.mauve; accent: Cute.accent }
                Text { x: 28; y: 12; text: "workspaces"; color: n.ink; font { family: n.theme.font; pixelSize: 17 } }
                Rectangle { y: 36; width: parent.width; height: 2; color: n.well(0.15) }
            }
            Line { label: "how many"; hint: "just the ones in use, or always the same row so nothing jumps around"
                Row { anchors.verticalCenter: parent.verticalCenter; spacing: 6
                    Repeater { model: [[0, "in use"], [5, "always 5"], [10, "always 10"]]
                        Chip { required property var modelData; text: modelData[1]; on: (Cute.pref("barWsCount") || 0) === modelData[0]; onHit: { Cute.setPref("barWsCount", modelData[0]); Cute.sfx("tick"); } } } } }
            Line { label: "skin"; hint: "who runs along your workspaces"
                Row { anchors.verticalCenter: parent.verticalCenter; spacing: 6
                    Repeater { model: [["pac", "pac-man", "pac0", Cute.accent], ["kitty", "kitty", "kit0", "#f6c08f"], ["bunny", "bunny", "bun0", "#fff6fa"]]
                        Item { id: sk; required property var modelData; readonly property bool on: (Cute.pref("barSkin") || "pac") === modelData[0]
                            width: 96; height: 32; anchors.verticalCenter: parent.verticalCenter
                            transform: Hop { press: skm.pressed; high: 3 }
                            PixBox { anchors.fill: parent; radius: 7; u: 2; color: sk.on ? Cute.pink : skm.containsMouse ? Qt.alpha("#fff6fa", 0.8) : Qt.alpha("#fff6fa", 0.45); line: sk.on ? n.ink : "transparent" }
                            PixSprite { x: 8; anchors.verticalCenter: parent.verticalCenter; art: sk.modelData[2]; c: 2; body: sk.modelData[3]; accent: sk.modelData[0] === "pac" ? Cute.accent : Cute.pink }
                            Text { x: 34; anchors.verticalCenter: parent.verticalCenter; text: sk.modelData[1]; color: n.ink; font { family: n.theme.font; pixelSize: 13 } }
                            MouseArea { id: skm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: { Cute.setPref("barSkin", sk.modelData[0]); Cute.sfx("tick"); n.talk({ pac: "waka waka!", kitty: "nom nom fishies.", bunny: "hop hop!" }[sk.modelData[0]]); } } } } } }
            Line { label: ({ pac: "ghosts", kitty: "yarn balls", bunny: "mushrooms" })[Cute.pref("barSkin") || "pac"] ?? "ghosts"; hint: "your hidden workspaces (Alt + Z / A / X)"
                Row { anchors.verticalCenter: parent.verticalCenter; spacing: 6
                    Repeater { model: [["hover", "on hover"], ["always", "always"], ["off", "off"]]
                        Chip { required property var modelData; text: modelData[1]; on: Cute.pref("barGhosts") === modelData[0]; onHit: { Cute.setPref("barGhosts", modelData[0]); Cute.sfx("tick"); } } } } }
            Item {                              // a heading
                width: parent.width; height: 40
                PixSprite { y: 14; art: "cloud"; c: 2; body: Cute.mauve; accent: Cute.accent }
                Text { x: 28; y: 12; text: "weather & clock"; color: n.ink; font { family: n.theme.font; pixelSize: 17 } }
                Rectangle { y: 36; width: parent.width; height: 2; color: n.well(0.15) }
            }
            Line { label: "weather or clock"; hint: Cute.pref("barClock") === "always" ? "always the clock" : "the weather, the clock when you point at it"
                Row { anchors.verticalCenter: parent.verticalCenter; spacing: 6
                    Chip { text: "weather"; on: Cute.pref("barClock") !== "always"; onHit: Cute.setPref("barClock", "hover") }
                    Chip { text: "clock"; on: Cute.pref("barClock") === "always"; onHit: Cute.setPref("barClock", "always") }
                    Chip { text: "+ seconds"; on: !!Cute.pref("barSeconds"); onHit: Cute.setPref("barSeconds", !Cute.pref("barSeconds")) } } }
            Line { label: "weather looks"; hint: "what the weather shows"
                Row { anchors.verticalCenter: parent.verticalCenter; spacing: 6
                    Repeater { model: [["pic", "picture"], ["both", "picture + °"], ["temp", "just °"]]
                        Chip { required property var modelData; text: modelData[1]; on: (Cute.pref("barSkyStyle") || "pic") === modelData[0]; onHit: { Cute.setPref("barSkyStyle", modelData[0]); Cute.sfx("tick"); } } } } }
            Item {                              // a heading
                width: parent.width; height: 40
                PixSprite { y: 14; art: "note"; c: 2; body: Cute.mauve; accent: Cute.accent }
                Text { x: 28; y: 12; text: "song"; color: n.ink; font { family: n.theme.font; pixelSize: 17 } }
                Rectangle { y: 36; width: parent.width; height: 2; color: n.well(0.15) }
            }
            Line { label: "when"; hint: "on hover, always, or never"
                Row { anchors.verticalCenter: parent.verticalCenter; spacing: 6
                    Repeater { model: [[true, "on hover"], ["always", "always"], [false, "off"]]
                        Chip { required property var modelData; text: modelData[1]; on: Cute.pref("barSong") === modelData[0]; onHit: { Cute.setPref("barSong", modelData[0]); Cute.sfx("tick"); } } } } }
            Line { label: "shows"; hint: "pick any; pointing at it shows the name + buttons too"
                Row { anchors.verticalCenter: parent.verticalCenter; spacing: 6
                    Repeater { model: [["barSongCover", "cover", false], ["barSongViz", "dancer", true], ["barSongTitle", "title", false], ["barSongButtons", "buttons", false]]
                        Chip { required property var modelData; text: modelData[1]; on: !!(Cute.pref(modelData[0]) ?? modelData[2])
                            onHit: { Cute.setPref(modelData[0], !on); Cute.sfx("tick"); } } } } }
            Line { label: "dancer length"; hint: "how long the little music dancer is"
                Row { anchors.verticalCenter: parent.verticalCenter; spacing: 6
                    Repeater { model: [[4, "short"], [8, "medium"], [12, "long"], [18, "extra long"]]
                        Chip { required property var modelData; text: modelData[1]; on: (Cute.pref("barEqBars") || 4) === modelData[0]; onHit: { Cute.setPref("barEqBars", modelData[0]); Cute.sfx("tick"); } } } } }
            Line { label: "dancer style"; hint: "how the music dances"
                Row { anchors.verticalCenter: parent.verticalCenter; spacing: 6
                    Repeater { model: [["bars", "bars"], ["hearts", "hearts"], ["dots", "dots"]]
                        Chip { required property var modelData; text: modelData[1]; on: (Cute.pref("barEqStyle") || "bars") === modelData[0]; onHit: { Cute.setPref("barEqStyle", modelData[0]); Cute.sfx("tick"); } } } } }
            Item {                              // a heading
                width: parent.width; height: 40
                PixSprite { y: 14; art: "bolt"; c: 2; body: Cute.mauve; accent: Cute.accent }
                Text { x: 28; y: 12; text: "the rest"; color: n.ink; font { family: n.theme.font; pixelSize: 17 } }
                Rectangle { y: 36; width: parent.width; height: 2; color: n.well(0.15) }
            }
            Line { label: "battery"
                Row { anchors.verticalCenter: parent.verticalCenter; spacing: 6
                    Repeater { model: [[true, "when low"], ["always", "always"], [false, "off"]]
                        Chip { required property var modelData; text: modelData[1]; on: Cute.pref("barBattery") === modelData[0]; onHit: { Cute.setPref("barBattery", modelData[0]); Cute.sfx("tick"); } } } } }
            Line { label: "battery looks"; hint: ""
                Row { anchors.verticalCenter: parent.verticalCenter; spacing: 6
                    Repeater { model: [["blocks", "blocks"], ["heart", "heart"], ["number", "number"]]
                        Chip { required property var modelData; text: modelData[1]; on: (Cute.pref("barBatStyle") || "blocks") === modelData[0]; onHit: { Cute.setPref("barBatStyle", modelData[0]); Cute.sfx("tick"); } } } } }
            Line { label: "bell"; hint: "notifications"
                Row { anchors.verticalCenter: parent.verticalCenter; spacing: 6
                    Repeater { model: [[true, "on hover"], ["always", "always"], [false, "off"]]
                        Chip { required property var modelData; text: modelData[1]; on: (Cute.pref("barBell") ?? false) === modelData[0]; onHit: { Cute.setPref("barBell", modelData[0]); Cute.sfx("tick"); } } } } }
            Line { label: "tray"; hint: "app icons (discord, steam...)"
                Row { anchors.verticalCenter: parent.verticalCenter; spacing: 6
                    Repeater { model: [[true, "on hover"], ["always", "always"], [false, "off"]]
                        Chip { required property var modelData; text: modelData[1]; on: (Cute.pref("barTray") ?? false) === modelData[0]; onHit: { Cute.setPref("barTray", modelData[0]); Cute.sfx("tick"); } } } } }
                
        }
    }

    Component {
        id: barStylePage
        Column {
            width: parent ? parent.width : 0; spacing: 0
            Line { label: "kind of bar"; hint: (Cute.pref("barMode") || "windows") === "island" ? "one little island in the middle: click it to open" : "little windows on the left, middle and right"
                Row { anchors.verticalCenter: parent.verticalCenter; spacing: 6
                    Repeater { model: [["windows", "windows"], ["island", "island"]]
                        Chip { required property var modelData; text: modelData[1]; on: (Cute.pref("barMode") || "windows") === modelData[0]
                            onHit: { Cute.setPref("barMode", modelData[0]); n.talk(modelData[0] === "island" ? "tap the island to open it!" : "back to little windows."); } } } } }
            Line { visible: (Cute.pref("barMode") || "windows") === "island"; label: "island extras"; hint: "pat the bunny for a heart! scroll the island to hop workspaces, right click for quiet, middle click to pause"
                Row { anchors.verticalCenter: parent.verticalCenter; spacing: 6
                    Repeater { model: [["islandPet", "bunny"], ["islandNews", "news pop-ups"], ["islandLive", "timer"], ["islandOsd", "volume"]]
                        Chip { required property var modelData; text: modelData[1]; on: Cute.pref(modelData[0]) ?? true; onHit: Cute.setPref(modelData[0], !(Cute.pref(modelData[0]) ?? true)) } } } }
            Line { visible: (Cute.pref("barMode") || "windows") === "island"; label: "island looks"; hint: "colours from the song cover, snow in winter"
                Row { anchors.verticalCenter: parent.verticalCenter; spacing: 6
                    Repeater { model: [["islandSongColor", "song colour"], ["islandSeason", "seasons"]]
                        Chip { required property var modelData; text: modelData[1]; on: Cute.pref(modelData[0]) ?? true; onHit: Cute.setPref(modelData[0], !(Cute.pref(modelData[0]) ?? true)) } } } }
            Item {                              // a heading
                width: parent.width; height: 40
                PixSprite { y: 14; art: "heart"; c: 2; body: Cute.mauve; accent: Cute.accent }
                Text { x: 28; y: 12; text: "the bar"; color: n.ink; font { family: n.theme.font; pixelSize: 17 } }
                Rectangle { y: 36; width: parent.width; height: 2; color: n.well(0.15) }
            }
            Line { label: "the bar"; hint: n.barHides ? "hides, peeks out when the mouse touches the top" : "always there"
                Row { anchors.verticalCenter: parent.verticalCenter; spacing: 6
                    Chip { text: "always"; on: !n.barHides; onHit: if (n.barHides) { n.barHides = false; n.run("qs -c overview ipc call bar autohide"); n.talk("here to stay."); } }
                    Chip { text: "peeks out"; on: n.barHides; onHit: if (!n.barHides) { n.barHides = true; n.run("qs -c overview ipc call bar autohide"); n.talk("peekaboo!"); } } } }
            Line { label: "outline"
                Row { anchors.verticalCenter: parent.verticalCenter; spacing: 6
                    Repeater { model: [["mint", Cute.mint], ["pink", Cute.accent], ["butter", Cute.butter], ["lilac", Cute.mauve], ["peach", Cute.peach]]
                        Item { id: edgeIt; required property var modelData; readonly property bool on: Cute.pref("barEdge") === modelData[0]
                            width: 26; height: 26; anchors.verticalCenter: parent.verticalCenter
                            transform: Hop { press: edgeM.pressed; high: 3 }
                            PixBox { anchors.fill: parent; radius: 6; u: 2; color: edgeIt.modelData[1]; line: edgeIt.on ? n.ink : "transparent" }
                            MouseArea { id: edgeM; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { Cute.setPref("barEdge", edgeIt.modelData[0]); Cute.sfx("tick"); } } } }
                    Chip { text: "none"; on: Cute.pref("barEdge") === "none"; onHit: Cute.setPref("barEdge", "none") } } }
            Line { label: "ears"; hint: "on top of the weather"
                Row { anchors.verticalCenter: parent.verticalCenter; spacing: 6
                    Repeater { model: [["cat", "cat"], ["bunny", "bunny"], ["bear", "bear"], ["none", "none"]]
                        Chip { required property var modelData; text: modelData[1]
                            on: modelData[0] === "none" ? !Cute.pref("barEars") : (!!Cute.pref("barEars") && (Cute.pref("barEarStyle") || "cat") === modelData[0])
                            onHit: { if (modelData[0] === "none") Cute.setPref("barEars", false); else { Cute.setPref("barEars", true); Cute.setPref("barEarStyle", modelData[0]); } Cute.sfx("tick"); n.talk(modelData[0] === "none" ? "ears away." : "mrrp!"); } } } } }
        }
    }

    // ---- look → windows, mouse & keys: saved in ~/.config/cute/windows.json, applied by ~/.config/hypr/config/mine.lua
    property var wins: ({})
    FileView { path: Quickshell.env("HOME") + "/.config/cute/windows.json"; watchChanges: true; printErrors: false; onFileChanged: reload(); onLoaded: try { n.wins = JSON.parse(text()); } catch (e) { n.wins = {}; } }
    readonly property var winDefaults: ({ gapsIn: 4, gapsOut: 6, rounding: 0, border: 0, opacity: 0.9, blur: true, anim: "bouncy", dimSpecial: 0.3, naturalScroll: true, tapToClick: true, whileTyping: true, sensitivity: 0, accel: "flat" })
    function win(k) { return wins[k] ?? winDefaults[k]; }
    function setWin(o, say) {
        let w = Object.assign({}, wins, o); wins = w;
        let f = Quickshell.env("HOME") + "/.config/cute/windows.json";
        n.run("printf '%s\\n' '" + JSON.stringify(w) + "' > " + f + ".tmp && mv " + f + ".tmp " + f + " && hyprctl eval \"dofile(os.getenv('HOME') .. '/.config/hypr/config/mine.lua')\" >/dev/null");
        Cute.sfx("tick"); if (say) n.talk(say);
    }

    Component {
        id: windowsPage
        Column {
            width: parent ? parent.width : 0; spacing: 0
            Line { label: "space between windows"
                Row { anchors.verticalCenter: parent.verticalCenter; spacing: 6
                    Repeater { model: [["none", 0, 0], ["small", 2, 4], ["cozy", 4, 6], ["roomy", 8, 14]]
                        Chip { required property var modelData; text: modelData[0]; on: n.win("gapsIn") === modelData[1] && n.win("gapsOut") === modelData[2]
                            onHit: n.setWin({ gapsIn: modelData[1], gapsOut: modelData[2] }, modelData[0] + " it is!") } } } }
            Line { label: "corners"
                Row { anchors.verticalCenter: parent.verticalCenter; spacing: 6
                    Repeater { model: [["square", 0], ["soft", 6], ["round", 12]]
                        Chip { required property var modelData; text: modelData[0]; on: n.win("rounding") === modelData[1]; onHit: n.setWin({ rounding: modelData[1] }, modelData[0] + " corners.") } } } }
            Line { label: "outline"; hint: "a line around each window"
                Row { anchors.verticalCenter: parent.verticalCenter; spacing: 6
                    Repeater { model: [["none", 0], ["thin", 2], ["thick", 4]]
                        Chip { required property var modelData; text: modelData[0]; on: n.win("border") === modelData[1]; onHit: n.setWin({ border: modelData[1] }) } } } }
            Line { label: "see-through"; hint: "dark mode only, light mode stays solid"
                Row { anchors.verticalCenter: parent.verticalCenter; spacing: 6
                    Repeater { model: [["solid", 1.0], ["a little", 0.9], ["glassy", 0.8]]
                        Chip { required property var modelData; text: modelData[0]; on: Math.abs(n.win("opacity") - modelData[1]) < 0.01; onHit: n.setWin({ opacity: modelData[1] }) } } } }
            Line { label: "blur behind"; hint: "see-through windows blur what's under them"
                Toggle { anchors.verticalCenter: parent.verticalCenter; on: n.win("blur"); onFlipped: n.setWin({ blur: !n.win("blur") }) } }
            Line { label: "animations"; hint: "how windows pop in and out"
                Row { anchors.verticalCenter: parent.verticalCenter; spacing: 6
                    Repeater { model: [["bouncy", "boing!"], ["quick", "zoom zoom."], ["calm", "nice and slow."], ["off", "no wiggles."]]
                        Chip { required property var modelData; text: modelData[0]; on: n.win("anim") === modelData[0]; onHit: n.setWin({ anim: modelData[0] }, modelData[1]) } } } }
            Line { label: "dim behind hidden workspaces"; hint: "Alt + Z / A / X"
                Row { anchors.verticalCenter: parent.verticalCenter; spacing: 6
                    Repeater { model: [["none", 0], ["soft", 0.3], ["strong", 0.55]]
                        Chip { required property var modelData; text: modelData[0]; on: Math.abs(n.win("dimSpecial") - modelData[1]) < 0.01; onHit: n.setWin({ dimSpecial: modelData[1] }) } } } }
            Item { width: 1; height: 12 }
            Chip { text: "back to how pinxie came"; onHit: n.setWin({ gapsIn: 4, gapsOut: 6, rounding: 0, border: 0, opacity: 0.9, blur: true, anim: "bouncy", dimSpecial: 0.3 }, "all back to normal!") }
        }
    }

    Component {
        id: inputPage
        Column {
            width: parent ? parent.width : 0; spacing: 0
            Line { label: "touchpad scrolling"; hint: n.win("naturalScroll") ? "like a phone: push the page" : "like a mouse wheel"
                Row { anchors.verticalCenter: parent.verticalCenter; spacing: 6
                    Chip { text: "phone"; on: n.win("naturalScroll"); onHit: n.setWin({ naturalScroll: true }) }
                    Chip { text: "wheel"; on: !n.win("naturalScroll"); onHit: n.setWin({ naturalScroll: false }) } } }
            Line { label: "tap to click"; hint: "a light tap on the touchpad clicks"
                Toggle { anchors.verticalCenter: parent.verticalCenter; on: n.win("tapToClick"); onFlipped: n.setWin({ tapToClick: !n.win("tapToClick") }) } }
            Line { label: "touchpad while typing"; hint: n.win("whileTyping") ? "keeps working" : "ignored while you type"
                Toggle { anchors.verticalCenter: parent.verticalCenter; on: n.win("whileTyping"); onFlipped: n.setWin({ whileTyping: !n.win("whileTyping") }) } }
            Line { label: "pointer speed"
                Row { anchors.verticalCenter: parent.verticalCenter; spacing: 6
                    Repeater { model: [["slow", -0.4], ["normal", 0], ["fast", 0.4]]
                        Chip { required property var modelData; text: modelData[0]; on: Math.abs(n.win("sensitivity") - modelData[1]) < 0.01; onHit: n.setWin({ sensitivity: modelData[1] }) } } } }
            Line { label: "speed up when you move fast"; hint: n.win("accel") === "flat" ? "off: same speed always (good for games)" : "on: quick flicks go further"
                Toggle { anchors.verticalCenter: parent.verticalCenter; on: n.win("accel") === "adaptive"; onFlipped: n.setWin({ accel: n.win("accel") === "adaptive" ? "flat" : "adaptive" }) } }
            Line { label: "keyboard shortcuts"; hint: "the book with every shortcut (Super + /)"
                Chip { anchors.verticalCenter: parent.verticalCenter; text: "open the book"; onHit: { n.close(); n.run("qs -c overview ipc call keys toggle"); } } }
        }
    }



    Component {
        id: popsPage
        Item {
            Column {
                width: parent.width; spacing: 0
                Line { label: "notification sound"; hint: "a little bloop with each letter"
                    Toggle { anchors.verticalCenter: parent.verticalCenter; on: n.s.ding !== false; onFlipped: n.bridge(["notify", String(n.s.ding === false)], n.s.ding === false ? "bloop!" : "quiet letters.") } }
            }
            // where things pop up: two tiny screens
            Row {
                y: 62; spacing: 48; anchors.horizontalCenter: parent.horizontalCenter
                Column {
                    spacing: 6
                    Text { text: "letters pop up"; color: n.ink; font { family: n.theme.font; pixelSize: 15 } }
                    Item {
                        width: 300; height: 184
                        PixBox { anchors.fill: parent; radius: 8; u: 4; color: n.well(0.12); line: n.ink }
                        Rectangle { x: 8; y: 8; width: parent.width - 16; height: 8; color: Qt.alpha(n.ink, 0.3) }
                        Repeater {
                            model: [["top left", 12, 26], ["top right", 172, 26], ["bottom left", 12, 116], ["bottom right", 172, 116]]
                            Item {
                                id: cn
                                required property var modelData
                                readonly property bool on: Cute.pref("notesCorner") === modelData[0]
                                x: modelData[1]; y: modelData[2]; width: 116; height: 56
                                transform: Hop { press: cnm.pressed; high: 3 }
                                PixBox { anchors.fill: parent; radius: 5; u: 2; color: cn.on ? Cute.butter : cnm.containsMouse ? Qt.alpha("#fff6fa", 0.8) : Qt.alpha("#fff6fa", 0.35) }
                                PixSprite { anchors.horizontalCenter: parent.horizontalCenter; y: 8; visible: cn.on || cnm.containsMouse; opacity: cn.on ? 1 : 0.5; art: "letter"; c: 2; body: Cute.pink; accent: Cute.accent }
                                Text { anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 5; text: cn.modelData[0]; color: Qt.alpha(n.ink, cn.on ? 1 : 0.6); font { family: n.theme.font; pixelSize: 11 } }
                                MouseArea { id: cnm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        Cute.setPref("notesCorner", cn.modelData[0]); Cute.sfx("tick"); n.talk("letters go " + cn.modelData[0] + " now. here's one!");
                                        // a test letter right away, so you see where it lands
                                        n.run("sleep 0.4; notify-send -a pinxie -t 3500 --transient --hint=boolean:x-pinxie-test:true 'hi from the ' 'letters land here now <3'".replace("'hi from the '", "'hi from the " + cn.modelData[0] + "!'"));
                                    } }
                            }
                        }
                    }
                }
                Column {
                    spacing: 6
                    Text { text: "volume pop-up"; color: n.ink; font { family: n.theme.font; pixelSize: 15 } }
                    Item {
                        width: 300; height: 184
                        PixBox { anchors.fill: parent; radius: 8; u: 4; color: n.well(0.12); line: n.ink }
                        Rectangle { x: 8; y: 8; width: parent.width - 16; height: 8; color: Qt.alpha(n.ink, 0.3) }
                        Repeater {
                            model: [["top", 26], ["middle", 76], ["bottom", 126]]
                            Item {
                                id: os
                                required property var modelData
                                readonly property bool on: Cute.pref("osdSpot") === modelData[0]
                                x: 70; y: modelData[1]; width: 160; height: 40
                                transform: Hop { press: osm.pressed; high: 3 }
                                PixBox { anchors.fill: parent; radius: 5; u: 2; color: os.on ? Cute.mauve : osm.containsMouse ? Qt.alpha("#fff6fa", 0.8) : Qt.alpha("#fff6fa", 0.35) }
                                Row { visible: os.on; anchors.centerIn: parent; spacing: 3; Repeater { model: 8; Rectangle { width: 10; height: 12; color: n.ink } } }
                                Text { visible: !os.on; anchors.centerIn: parent; text: os.modelData[0]; color: Qt.alpha(n.ink, 0.6); font { family: n.theme.font; pixelSize: 11 } }
                                MouseArea { id: osm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: { Cute.setPref("osdSpot", os.modelData[0]); Cute.sfx("tick"); n.run("qs -c overview ipc call osd sound volume"); n.talk("like this?"); } }
                            }
                        }
                    }
                }
            }
        }
    }

    Component {
        id: wallPage
        Item {
            Item {                      // the wallpaper now, in a little window frame
                width: 250; height: 156
                PixBox { anchors.fill: parent; radius: 10; u: 4; color: n.wood; line: n.ink }
                Image { id: wp; anchors { fill: parent; margins: 10 } source: "file://" + Quickshell.env("HOME") + "/.cache/cute/wallpaper/current_wallpaper.png?" + n.wallBump; cache: false; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(460, 280); asynchronous: true }
                Rectangle { x: parent.width / 2 - 2; y: 10; width: 4; height: parent.height - 20; color: n.wood }
                Rectangle { x: 10; y: parent.height / 2 - 2; width: parent.width - 20; height: 4; color: n.wood }
            }
            Column {
                x: 270; spacing: 8
                Chip { text: "open the wallpaper TV"; tint: Cute.pink; onHit: { n.close(); n.run("cute-wall pick"); } }
                Chip { text: "surprise me"; onHit: { n.run("cute-wall random"); n.talk("ta-da!"); bump.restart(); } }
                Chip { text: "next one"; onHit: { n.run("cute-wall next"); n.talk("and another!"); bump.restart(); } }
                Timer { id: bump; interval: 2500; onTriggered: n.wallBump++ }
            }
            Column {
                y: 176; width: parent.width; spacing: 0
                Line { label: "change by itself"; hint: Cute.pref("wallEvery") > 0 ? "a new wallpaper now and then" : "stays until you change it"
                    Row { anchors.verticalCenter: parent.verticalCenter; spacing: 6
                        Repeater { model: [[0, "never"], [15, "15 min"], [60, "1 h"], [180, "3 h"]]
                            Chip { required property var modelData; text: modelData[1]; on: Cute.pref("wallEvery") === modelData[0]; onHit: { Cute.setPref("wallEvery", modelData[0]); n.talk(modelData[0] ? "every " + modelData[1] + ", then!" : "this one stays."); } } } } }
                Line { label: "light in the pixel room"; hint: n.sky === "auto" ? "follows the real sun" : "stays " + n.sky
                    Row { anchors.verticalCenter: parent.verticalCenter; spacing: 6
                        Repeater { model: ["auto", "day", "sunset", "night"]
                            Chip { required property string modelData; text: modelData; on: n.sky === modelData; onHit: { n.sky = modelData; n.run("cute-wall sky " + modelData); n.talk(modelData === "auto" ? "just like outside." : modelData + " forever!"); } } } } }
                Line { label: "where i live"; hint: n.placeSet ? "for the real sun + weather · set ♡" : "for the real sun + weather, using ur timezone for now. right click a spot on any map to see its lat + lon"
                    Row { anchors.verticalCenter: parent.verticalCenter; spacing: 6
                        Repeater {
                            id: placeIn
                            model: ["lat", "lon"]
                            Item {
                                required property string modelData
                                property alias text: pin.text
                                width: 74; height: 30
                                PixBox { anchors.fill: parent; radius: 7; u: 4; color: "#fff6fa"; line: pin.activeFocus ? Cute.accent : n.well(0.25) }
                                TextInput { id: pin; anchors { fill: parent; leftMargin: 8; rightMargin: 6 } verticalAlignment: TextInput.AlignVCenter; clip: true; maximumLength: 11
                                    validator: RegularExpressionValidator { regularExpression: /-?[0-9]{0,3}([.,][0-9]{0,6})?/ }
                                    color: n.ink; selectionColor: Cute.pink; font { family: n.theme.font; pixelSize: 14 }
                                    onActiveFocusChanged: n.typing = activeFocus
                                    Keys.onPressed: e => { if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { if (n.savePlace(placeIn.itemAt(0).text, placeIn.itemAt(1).text)) { placeIn.itemAt(0).text = ""; placeIn.itemAt(1).text = ""; keys.forceActiveFocus(); } e.accepted = true; }
                                        else if (e.key === Qt.Key_Escape) { keys.forceActiveFocus(); e.accepted = true; } } }
                                Text { visible: !pin.text; anchors { left: parent.left; leftMargin: 8; verticalCenter: parent.verticalCenter } text: parent.modelData; color: Qt.alpha(n.ink, 0.35); font { family: n.theme.font; pixelSize: 14 } }
                            }
                        }
                        Chip { text: "save"; tint: "#a3e6da"; on: !!(placeIn.itemAt(0) && placeIn.itemAt(0).text && placeIn.itemAt(1) && placeIn.itemAt(1).text)
                            onHit: if (n.savePlace(placeIn.itemAt(0).text, placeIn.itemAt(1).text)) { placeIn.itemAt(0).text = ""; placeIn.itemAt(1).text = ""; } }
                        Chip { visible: n.placeSet; text: "forget"; onHit: { n.run("rm -f ~/.config/cute/place.json"); n.placeSet = false; Cute.sfx("off"); n.talk("forgotten! back to your timezone."); } }
                    } }
                Line { label: "desk skins"; hint: "the clock and meters on the desktop"
                    Toggle { anchors.verticalCenter: parent.verticalCenter; on: !n.skinsHidden
                        onFlipped: { n.skinsHidden = !n.skinsHidden; n.run("qs -c meter ipc call meter toggleAll"); n.talk(n.skinsHidden ? "tidied away." : "back on the desk!"); } } }
            }
        }
    }

    Component {
        id: piecesPage
        Item {
            id: pcs
            // ---- on the desk: the little widgets on the wallpaper (the "meter" shell)
            Column {
                id: desk
                width: parent.width; spacing: 8
                Row { spacing: 10
                    PixSprite { anchors.verticalCenter: parent.verticalCenter; art: "pushpin"; c: 2; body: Cute.accent; accent: Cute.accent }
                    Text { anchors.verticalCenter: parent.verticalCenter; text: "on the desk"; color: n.ink; font { family: n.theme.font; pixelSize: 17 } } }
                Text { width: parent.width; wrapMode: Text.Wrap; color: Qt.alpha(n.ink, 0.55); font { family: n.theme.font; pixelSize: 12 }
                    text: "little widgets that live on ur wallpaper. click one to show or hide it." }
                Grid {
                    id: deskGrid
                    columns: 2; columnSpacing: 10; rowSpacing: 10
                    Repeater {
                        model: [
                            { k: "Clock", name: "wall calendar", art: "pushpin", what: "today, and the month as little dashes" },
                            { k: "Homework", name: "homework note", art: "pencil", what: "what's due soon, from burrow" },
                            { k: "Quests", name: "quest tablet", art: "flower", what: "today's study quests" },
                            { k: "Meters", name: "laptop screen", art: "bolt", what: "how hot and busy the laptop is" },
                            { k: "Network", name: "router", art: "antenna", what: "internet speed, blinks with traffic" },
                            { k: "Visualizer", name: "speaker", art: "note", what: "lights up with the music" },
                            { k: "Media", name: "now playing", art: "heart", what: "the song plays on the desk computer" }
                        ]
                        Item {
                            id: dk
                            required property var modelData
                            readonly property bool on: !!n.desk[modelData.k]
                            width: Math.floor((desk.width - 10) / 2); height: 58
                            transform: Hop { press: dkm.pressed; high: 3 }
                            PixBox { anchors.fill: parent; radius: 8; u: 4; color: dk.on ? Qt.alpha(Cute.pink, 0.28) : dkm.containsMouse ? n.well(0.12) : n.well(0.06); line: dkm.containsMouse ? n.ink : "transparent" }
                            PixSprite { x: 12; anchors.verticalCenter: parent.verticalCenter; art: dk.modelData.art; c: 2; body: dk.on ? Cute.accent : Qt.alpha(n.ink, 0.35); accent: dk.on ? Cute.accent : Qt.alpha(n.ink, 0.35) }
                            Text { x: 44; y: 9; text: dk.modelData.name; color: n.ink; font { family: n.theme.font; pixelSize: 15 } }
                            Text { x: 44; y: 31; width: parent.width - 110; elide: Text.ElideRight; text: dk.modelData.what; color: Qt.alpha(n.ink, 0.55); font { family: n.theme.font; pixelSize: 12 } }
                            PixBox { anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } width: 48; height: 24; radius: 6; u: 2
                                color: dk.on ? "#5fbf8f" : Qt.alpha(n.ink, 0.15)
                                Text { anchors.centerIn: parent; text: dk.on ? "on" : "off"; color: dk.on ? "#fff6fa" : Qt.alpha(n.ink, 0.6); font { family: n.theme.font; pixelSize: 12 } } }
                            MouseArea { id: dkm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    n.desk = Object.assign({}, n.desk, { [dk.modelData.k]: !dk.on });
                                    n.run("qs -c meter ipc call meter toggle " + dk.modelData.k);
                                    Cute.sfx(dk.on ? "off" : "on");
                                    n.talk(!dk.on ? dk.modelData.name + " is back!" : dk.modelData.name + " put away.");
                                } }
                        }
                    }
                }
                Flow { width: parent.width; spacing: 8
                    Chip { text: n.skinsHidden ? "show the desk" : "hide the whole desk"; on: n.skinsHidden
                        onHit: { n.skinsHidden = !n.skinsHidden; n.run("qs -c meter ipc call meter toggleAll"); n.talk(n.skinsHidden ? "tidied away." : "back on the desk!"); } }
                    Chip { text: n.deskLocked ? "move them around" : "done moving"; on: !n.deskLocked; tint: Cute.butter
                        onHit: { n.deskLocked = !n.deskLocked; n.run("qs -c meter ipc call meter " + (n.deskLocked ? "lock" : "unlock")); n.talk(n.deskLocked ? "all stuck in place." : "drag them wherever u like! click done when ur happy."); } }
                    Chip { text: "put them back"; onHit: { n.run("qs -c meter ipc call meter reset"); n.talk("everything back where it started."); } }
                }
                Item { width: 1; height: 10 }
                Row { spacing: 10
                    PixSprite { anchors.verticalCenter: parent.verticalCenter; art: "mousemech"; c: 1; body: "#d8d0e0"; accent: Cute.pink }
                    Text { anchors.verticalCenter: parent.verticalCenter; text: "pinxie's own parts"; color: n.ink; font { family: n.theme.font; pixelSize: 17 } } }
                Text { width: parent.width; wrapMode: Text.Wrap; color: Qt.alpha(n.ink, 0.55); font { family: n.theme.font; pixelSize: 12 }
                    text: "the bigger pieces that make pinxie work. hold a jar for a second to put it to sleep (the lever goes up), hold again to wake it. a sleeping part just stops showing up." }
            }
            Item {
                id: jars
                y: desk.height + 16; width: parent.width; height: 2 * 206 + 10
            readonly property var list: [
                { f: "bar", cmd: "cute-bar", name: "my bar", art: "pac0", what: "the top bar with the workspaces, weather and song" },
                { f: "osd", cmd: "cute-osd", name: "volume pop-ups", art: "topbunny", what: "volume, brightness and the do-not-disturb bell" },
                { f: "notes", cmd: "cute-notes", name: "my letters", art: "letter", what: "ur notifications, as little letters" },
                { f: "clip", cmd: "cute-clip", name: "corkboard", art: "pushpin", what: "everything u copied (Super + C)" },
                { f: "gate", cmd: "cute-polkit", name: "the dragon", art: "dragon", what: "asks for passwords" },
                { f: "wall", cmd: "cute-wall", name: "my wallpaper", art: "moon", what: "the moving wallpaper, its sky follows the sun" }
            ]
            Repeater {                  // two shelves
                model: 2
                Item {
                    required property int index
                    y: 150 + index * 206; width: parent.width; height: 14
                    Rectangle { width: parent.width; height: 10; color: Qt.darker(n.wood, 1.05) }
                    Rectangle { y: 10; width: parent.width; height: 4; color: Qt.darker(n.wood, 1.5) }
                    Rectangle { x: 30; y: 14; width: 8; height: 16; color: Qt.darker(n.wood, 1.5) }
                    Rectangle { x: parent.width - 38; y: 14; width: 8; height: 16; color: Qt.darker(n.wood, 1.5) }
                }
            }
            Repeater {
                model: jars.list
                Item {
                    id: pc
                    required property var modelData
                    required property int index
                    readonly property bool on: n.flags[modelData.f] !== false
                    property real held: 0
                    x: (index % 3) * Math.floor((parent.width - 4) / 3) + Math.floor((Math.floor((parent.width - 4) / 3) - 180) / 2); y: Math.floor(index / 3) * 206
                    width: 180; height: 206
                    // the jar with the little piece inside, a bulb on top
                    Item {
                        id: jar
                        x: 22; y: 28; width: 96; height: 122
                        transform: [Hop { press: pm.pressed; high: 4 }, Translate { x: pc.held > 0 ? ((n.tick % 2) ? 2 : -2) * Math.ceil(pc.held * 2) : 0 }]
                        Repeater { model: pc.on ? 3 : 0; Rectangle { required property int index; x: 48 - 10 - index * 10; y: -10 - index * 4; width: 20 + index * 20; height: 4; color: Cute.butter; opacity: (0.35 - index * 0.1) * (0.7 + 0.3 * (n.beat % 2)) } }
                        PixBox { x: 36; y: 0; width: 24; height: 18; radius: 8; u: 4; color: pc.on ? Cute.butter : Qt.alpha(n.ink, 0.2) }
                        Rectangle { x: 40; y: 18; width: 16; height: 8; color: Qt.alpha(n.ink, 0.45) }
                        PixBox { x: 0; y: 26; width: 96; height: 96; radius: 14; u: 4; color: pc.on ? Qt.alpha(Cute.pink, 0.22) : n.well(0.06); line: pm.containsMouse ? n.ink : Qt.alpha(n.ink, 0.35)
                            Rectangle { x: 12; y: 12; width: 6; height: 22; color: "#ffffff"; opacity: 0.55 }      // shine on the glass
                            Item { anchors.fill: parent; anchors.margins: 12; clip: true
                                PixSprite { anchors.centerIn: parent; anchors.verticalCenterOffset: pc.on ? (n.beat % 2 ? -2 : 2) : 6
                                    art: pc.modelData.art; c: pc.modelData.art === "dragon" ? 2 : 3; body: pc.modelData.art === "dragon" ? Cute.pink : Cute.butter; accent: Cute.accent; alive: pc.on && n.open
                                    mood: pc.on ? "awake" : "sleepy"; opacity: pc.on ? 1 : 0.45 } }
                        }
                        Repeater { model: !pc.on ? 3 : 0; Text { required property int index; x: 70 + index * 7; y: 30 - index * 10 - (n.tick % 4); text: "z"; color: Qt.alpha(n.ink, 0.5 - index * 0.12); font { family: n.theme.font; pixelSize: 11 + index * 3 } } }
                    }
                    // the lever: up = off, down = on; moves while you hold
                    Item {
                        id: lever
                        x: 128; y: 74; width: 30; height: 70
                        PixBox { x: 4; y: 18; width: 22; height: 40; radius: 6; u: 2; color: n.well(0.18) }
                        Rectangle { x: 13; y: 26; width: 4; height: 24; color: Qt.alpha(n.ink, 0.5) }
                        readonly property real pos: pc.on ? 1 - pc.held : pc.held          // 0 up, 1 down
                        PixBox { x: 3; y: Math.round((14 + lever.pos * 30) / 2) * 2; width: 24; height: 14; radius: 6; u: 2; color: lever.pos > 0.5 ? "#5fbf8f" : Cute.accent; line: n.ink }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; y: -2; text: "off"; color: Qt.alpha(n.ink, 0.45); font { family: n.theme.font; pixelSize: 10 } }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; y: 60; text: "on"; color: Qt.alpha(n.ink, 0.45); font { family: n.theme.font; pixelSize: 10 } }
                    }
                    // the tag hanging from the shelf
                    Item {
                        x: 18; y: 166; width: 150; height: 24
                        rotation: pm.containsMouse ? (n.beat % 2 ? 2 : -2) : 0
                        Rectangle { x: 20; y: -6; width: 2; height: 8; color: Qt.alpha(n.ink, 0.5) }
                        PixBox { y: 2; width: parent.width; height: 22; radius: 4; u: 2; color: "#fff6e6"; line: Qt.alpha(n.ink, 0.3)
                            Text { x: 8; anchors.verticalCenter: parent.verticalCenter; text: pc.modelData.name; color: n.ink; font { family: n.theme.font; pixelSize: 13 } }
                            Rectangle { anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter } width: 8; height: 8; color: pc.on ? "#5fbf8f" : Qt.alpha(n.ink, 0.3) } }
                    }
                    Text { x: 10; y: 192; width: 166; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; text: pc.modelData.what; color: Qt.alpha(n.ink, 0.5); font { family: n.theme.font; pixelSize: 11 } }
                    NumberAnimation { id: grow; target: pc; property: "held"; from: 0; to: 1; duration: 750
                        onFinished: {
                            let want = pc.on ? "off" : "on";
                            Cute.sfx(want); n.flags = Object.assign({}, n.flags, { [pc.modelData.f]: !pc.on }); pc.held = 0;
                            n.talk(pc.modelData.f === "gate" || pc.modelData.f === "notes" || pc.modelData.f === "wall" ? "switching! I'll blink for a moment..." : want === "on" ? "awake again!" : "okay, sleeping now.");
                            n.run(pc.modelData.cmd + " " + want);
                        } }
                    MouseArea { id: pm; x: 14; y: 20; width: 156; height: 172; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onContainsMouseChanged: if (containsMouse) n.talk(pc.modelData.what + (pc.on ? ". hold to put it to sleep." : ". sleeping now: hold to wake it."))
                        onPressed: grow.restart()
                        onReleased: if (grow.running) { grow.stop(); pc.held = 0; n.talk("hold it a little longer!"); } }
                }
            }
            }
        }
    }

    Component {
        id: screenPage
        Column {
            spacing: 10
            Row {                       // light / dark
                spacing: 14
                Repeater {
                    model: [["dark", "soft dark", "moon"], ["light", "soft day", "sun"]]
                    Item {
                        id: md
                        required property var modelData
                        readonly property bool on: (modelData[0] === "dark") === n.dark
                        width: 160; height: 110
                        transform: Hop { press: mdm.pressed; high: 6 }
                        PixBox { anchors.fill: parent; radius: 12; u: 4; color: md.modelData[0] === "dark" ? Cute.k("#482a37") : Cute.k("#fbe5ee"); line: md.on ? Cute.accent : Qt.alpha(n.ink, 0.25) }
                        PixSprite { anchors.horizontalCenter: parent.horizontalCenter; y: 14; art: md.modelData[2]; c: 4; body: Cute.butter; accent: Cute.butter }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; y: 80; text: md.modelData[1]; color: md.modelData[0] === "dark" ? Cute.k("#fff2f6") : Cute.k("#482a37"); font { family: n.theme.font; pixelSize: 15 } }
                        MouseArea { id: mdm; anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: { if (md.on) return; Cute.sfx("on"); n.talk(md.modelData[0] === "dark" ? "lights down..." : "good morning!"); n.run("$HOME/.local/bin/theme-toggle " + md.modelData[0]); } }
                    }
                }
            }
            Line {
                label: "brightness"; hint: n.light >= 0 ? n.light + "%" : ""
                Blocks { anchors.verticalCenter: parent.verticalCenter; value: n.light; tint: Cute.butter
                    onPicked: v => { n.light = v; n.run("p=" + v + "; brightnessctl -q -d amdgpu_bl1 set ${p}%"); } }
            }
            Line {
                label: "night light"; hint: n.s.night ? "warm and cosy" : "off"
                Toggle { anchors.verticalCenter: parent.verticalCenter; on: !!n.s.night
                    onFlipped: n.bridge(["night", String(!n.s.night)], n.s.night ? "night light off." : "warm and cosy now.") }
            }
            Line {
                label: "warmth"; hint: "how orange night light is"
                Blocks { anchors.verticalCenter: parent.verticalCenter; value: n.s.warmth ?? 50; tint: Cute.peach
                    onPicked: v => n.bridge(["warmth", String(v)], v > 60 ? "toasty!" : "a little warmer.") }
            }
        }
    }

    Component {
        id: soundsPage
        Column {
            spacing: 10
            Line {
                label: "click sounds"; hint: "the taps and ticks everywhere"
                Toggle { anchors.verticalCenter: parent.verticalCenter; on: n.s.sfx !== false
                    onFlipped: n.bridge(["sfx", String(n.s.sfx === false), String(n.s.sfxVol ?? 100)], n.s.sfx === false ? "tap tap!" : "shhh... quiet now.") }
            }
            Line {
                label: "how loud"; hint: (n.s.sfxVol ?? 100) + "%"
                Blocks { anchors.verticalCenter: parent.verticalCenter; value: n.s.sfxVol ?? 100; tint: Cute.mauve
                    onPicked: v => { n.bridge(["sfx", String(n.s.sfx !== false), String(v)], "like this?"); Cute.sfx("tap", v / 100); } }
            }
            Item {                      // a little speaker that bounces to the taps
                width: parent.width; height: 170
                PixBox { x: (parent.width - 120) / 2; y: 18 - (n.beat % 2 && n.s.sfx !== false ? 4 : 0); width: 120; height: 140; radius: 12; u: 4; color: Cute.mauve; line: n.ink
                    PixBox { anchors.horizontalCenter: parent.horizontalCenter; y: 16; width: 40; height: 40; radius: 20; u: 4; color: n.ink }
                    PixBox { anchors.horizontalCenter: parent.horizontalCenter; y: 66; width: 64; height: 64; radius: 30; u: 4; color: n.ink
                        PixBox { anchors.centerIn: parent; width: 24; height: 24; radius: 10; u: 4; color: Cute.mauve } } }
                PixSprite { visible: n.s.sfx !== false; x: parent.width / 2 + 70; y: 30 - n.beat % 3 * 6; art: "note"; c: 3; body: Cute.accent; accent: Cute.accent }
                PixSprite { visible: n.s.sfx !== false; x: parent.width / 2 - 100; y: 60 - (n.beat + 1) % 3 * 6; art: "note"; c: 3; body: Cute.accent; accent: Cute.accent }
            }
        }
    }

    // ---------------------------------------------------------------- help & backup (me → help & backup)
    property var doc: null                  // pinxie-doctor --json
    Process { id: doctorRun; command: [Quickshell.env("HOME") + "/.local/bin/pinxie-doctor", "--json"]
        stdout: StdioCollector { onStreamFinished: try { n.doc = JSON.parse(text); } catch (e) { n.doc = { ok: 0, warn: 0, bad: 1, items: [{ kind: "bad", what: "the checkup itself didn't run", fix: "run pinxie-doctor in a terminal" }] }; } } }
    function checkup() { n.doc = null; doctorRun.running = false; doctorRun.running = true; }
    Process { id: setupRun; property string say: ""
        stdout: StdioCollector { onStreamFinished: { let t = text.trim().split("\n").pop(); if (t) n.talk(t); } }
        stderr: StdioCollector { onStreamFinished: { let t = text.trim(); if (t) n.talk("hmm: " + t); } } }
    function setup(how) {           // save / share: pick where, load: pick a file. zenity is the file picker
        let pick = how === "load" ? "zenity --file-selection --title='a pinxie setup' --file-filter='pinxie setups | *.pinxie.tar.gz *.tar.gz'"
                                  : "zenity --file-selection --save --confirm-overwrite --title='where to?' --filename=\"$HOME/" + (how === "share" ? "my-pinxie-look" : "my-pinxie-setup") + ".pinxie.tar.gz\"";
        setupRun.command = ["bash", "-c", "f=$(" + pick + ") || exit 0; [ -n \"$f\" ] && ~/.local/bin/pinxie-setup " + how + " \"$f\""];
        setupRun.running = false; setupRun.running = true;
        n.talk(how === "load" ? "which one?" : "where should it go?");
    }
    function colourFile(how) {      // share my colours / put on a shared colour file
        let cmd = how === "share"
            ? "f=$(zenity --file-selection --save --confirm-overwrite --title='share ur colours' --filename=\"$HOME/my-pinxie-colours.json\") || exit 0; cute-colors share \"$f\" >/dev/null && echo \"saved! send it to a friend ♡\""
            : "f=$(zenity --file-selection --title='a pinxie colour file' --file-filter='colour files | *.json') || exit 0; n=$(cute-colors take \"$f\") && echo \"putting on $n... ♡\"";
        setupRun.command = ["bash", "-c", cmd]; setupRun.running = false; setupRun.running = true;
    }
    Component {
        id: helpPage
        Column {
            width: parent ? parent.width : 0; spacing: 0
            Component.onCompleted: if (!n.doc) n.checkup()
            Line { label: "checkup"; hint: !n.doc ? "looking at everything..." : n.doc.bad ? n.doc.bad + " thing" + (n.doc.bad > 1 ? "s" : "") + " to fix, " + n.doc.ok + " fine" : n.doc.warn ? "everything works! " + n.doc.warn + " small tip" + (n.doc.warn > 1 ? "s" : "") : "everything works perfectly ♡ (" + n.doc.ok + " checks)"
                Row { anchors.verticalCenter: parent.verticalCenter; spacing: 6
                    Chip { text: "check again"; onHit: { n.checkup(); n.talk("having a look..."); } }
                    Chip { text: "copy for a bug report"; onHit: { n.run("~/.local/bin/pinxie-doctor --short | wl-copy"); Cute.sfx("ok"); n.talk("copied! paste it in ur issue on github ♡"); } } } }
            Repeater { model: n.doc ? n.doc.items.filter(i => i.kind !== "ok") : []
                Item { required property var modelData; width: parent.width; height: dw.height + df.height + 14
                    PixBox { y: 2; width: parent.width; height: parent.height - 4; radius: 7; u: 4; color: modelData.kind === "bad" ? Qt.alpha(Cute.warn, 0.3) : n.well(0.08) }
                    Text { id: dw; x: 12; y: 6; width: parent.width - 24; wrapMode: Text.Wrap; text: (modelData.kind === "bad" ? "✗ " : "~ ") + modelData.what; color: n.ink; font { family: n.theme.font; pixelSize: 13 } }
                    Text { id: df; x: 24; y: dw.y + dw.height + 2; width: parent.width - 36; wrapMode: Text.Wrap; text: modelData.fix ? "→ " + modelData.fix : ""; color: Qt.alpha(n.ink, 0.6); font { family: n.theme.font; pixelSize: 12 } } } }
            Item { width: 1; height: 8 }
            Line { label: "the welcome"; hint: "the first-time questions: name, colour, where u live, clipboard, keys"
                Chip { anchors.verticalCenter: parent.verticalCenter; text: "say hi again"; onHit: { n.close(); n.run("qs -c overview ipc call welcome open"); } } }
            Line { label: "back up my setup"; hint: "everything in one file: look, bar, windows, sounds, naps, desk, where u live. for a new laptop or just in case"
                Chip { anchors.verticalCenter: parent.verticalCenter; text: "save..."; onHit: n.setup("save") } }
            Line { label: "share my look"; hint: "colours, bar, windows, desk widgets, fonts. no name, picture or place, so it's safe to send"
                Chip { anchors.verticalCenter: parent.verticalCenter; text: "share..."; onHit: n.setup("share") } }
            Line { label: "put on a setup"; hint: "a backup or a friend's look. what it replaces is backed up first"
                Chip { anchors.verticalCenter: parent.verticalCenter; text: "open..."; onHit: n.setup("load") } }
        }
    }

    // ---------------------------------------------------------------- fonts (look → fonts)
    property var fontList: []
    property var fontPick: ({})
    property string fontFor: "pixel"        // which one is being picked: pixel (everything) or soft (long texts)
    property string fontFind: ""
    Process { id: fontsRun; command: ["bash", "-c", "fc-list : family | cut -d, -f1 | sort -u"]
        stdout: StdioCollector { onStreamFinished: n.fontList = text.split("\n").map(x => x.trim()).filter(x => x && !/^\./.test(x)) } }
    FileView { path: Quickshell.env("HOME") + "/.config/cute/fonts.json"; watchChanges: true; printErrors: false; onFileChanged: reload()
        onLoaded: try { n.fontPick = JSON.parse(text()) || {}; } catch (e) { n.fontPick = {}; }
        onLoadFailed: n.fontPick = {} }
    function setFont(k, f) {
        let p = Object.assign({}, n.fontPick); if (f) p[k] = f; else delete p[k];
        n.run("mkdir -p ~/.config/cute && printf '%s\\n' " + JSON.stringify(JSON.stringify(p)).replace(/^"|"$/g, "'").replace(/\\"/g, '"') + " > ~/.config/cute/fonts.json");
        n.fontPick = p; Cute.sfx("ok"); n.talk(f ? "ooh, " + f + "!" : "back to the pixel font ♡");
    }
    Component {
        id: fontsPage
        Column {
            width: parent ? parent.width : 0; spacing: 8
            Component.onCompleted: if (!n.fontList.length) fontsRun.running = true
            Row { spacing: 6
                Chip { text: "everything"; on: n.fontFor === "pixel"; onHit: n.fontFor = "pixel" }
                Chip { text: "long texts (lyrics, letters)"; on: n.fontFor === "soft"; onHit: n.fontFor = "soft" } }
            Text { width: parent.width; wrapMode: Text.Wrap; color: Qt.alpha(n.ink, 0.6); font { family: n.theme.font; pixelSize: 12 }
                text: n.fontFor === "pixel" ? "pinxie was drawn for a tiny pixel font, so other fonts can look a bit big or squished in places. pixel fonts look best!" : "the soft font for lyrics, letters and notifications (when \"soft & round\" is picked on the me page)" }
            Item { width: parent.width; height: 34
                PixBox { anchors.fill: parent; radius: 7; u: 4; color: "#fff6fa"; line: ffind.activeFocus ? Cute.accent : Qt.alpha(n.ink, 0.25) }
                Text { visible: !ffind.text && !ffind.activeFocus; x: 10; anchors.verticalCenter: parent.verticalCenter; text: "find a font..."; color: Qt.alpha(n.ink, 0.45); font { family: n.theme.font; pixelSize: 13 } }
                TextInput { id: ffind; x: 10; width: parent.width - 20; anchors.verticalCenter: parent.verticalCenter; clip: true; color: n.ink; font { family: n.theme.font; pixelSize: 13 }
                    onTextChanged: n.fontFind = text.toLowerCase(); onActiveFocusChanged: n.typing = activeFocus
                    Keys.onEscapePressed: { text = ""; keys.forceActiveFocus(); } } }
            Repeater {
                model: [""].concat(n.fontList.filter(f => !n.fontFind || f.toLowerCase().indexOf(n.fontFind) >= 0).slice(0, 60))
                Item { id: fr; required property string modelData
                    readonly property bool on: (n.fontPick[n.fontFor] || "") === modelData
                    width: parent.width; height: 40
                    PixBox { anchors.fill: parent; radius: 7; u: 4; color: fr.on ? Cute.pink : frm.containsMouse ? n.well(0.14) : n.well(0.05); line: fr.on ? n.ink : "transparent" }
                    Text { x: 12; anchors.verticalCenter: parent.verticalCenter; width: 220; elide: Text.ElideRight; text: fr.modelData || (n.fontFor === "pixel" ? "pixelon (pinxie's own)" : "fredoka (soft & round)"); color: Qt.alpha(n.ink, 0.6); font { family: n.theme.font; pixelSize: 12 } }
                    Text { x: 240; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 252; elide: Text.ElideRight; text: "hi!! the bunny bakes cookies 12:34 ♡"; color: n.ink
                        font { family: fr.modelData || (n.fontFor === "pixel" ? "Pixelon UI" : "Fredoka"); pixelSize: 16 } }
                    MouseArea { id: frm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: if (!fr.on) n.setFont(n.fontFor, fr.modelData) } } }
            Text { visible: n.fontList.length > 60 && !n.fontFind; color: Qt.alpha(n.ink, 0.5); font { family: n.theme.font; pixelSize: 12 } text: "+ " + (n.fontList.length - 60) + " more, type to find them" }
        }
    }

    // ---------------------------------------------------------------- screens (screen & sound → screens)
    property var mons: []                   // hyprctl -j monitors
    property var screenPick: ({})           // ~/.config/cute/screens.json: { "<description>": { mode, scale, place } }
    Process { id: monsRun; command: ["hyprctl", "-j", "monitors"]
        stdout: StdioCollector { onStreamFinished: try { n.mons = JSON.parse(text); } catch (e) { n.mons = []; } } }
    FileView { path: Quickshell.env("HOME") + "/.config/cute/screens.json"; watchChanges: true; printErrors: false; onFileChanged: reload()
        onLoaded: try { n.screenPick = JSON.parse(text()) || {}; } catch (e) { n.screenPick = {}; }
        onLoadFailed: n.screenPick = {} }
    function setScreen(m, change) {
        let p = Object.assign({}, n.screenPick), k = m.description || m.name;
        p[k] = Object.assign({}, p[k] || {}, change);
        n.screenPick = p;
        n.run("mkdir -p ~/.config/cute && cat > ~/.config/cute/screens.json <<'EOF'\n" + JSON.stringify(p, null, 2) + "\nEOF\nhyprctl eval 'dofile(os.getenv(\"HOME\") .. \"/.config/hypr/config/screens.lua\")' >/dev/null; sleep 1; true");
        Cute.sfx("ok"); n.talk("trying it on... (it's saved for next time too)");
        Qt.callLater(() => monsLater.restart());
    }
    Timer { id: monsLater; interval: 1500; onTriggered: { monsRun.running = false; monsRun.running = true; } }
    Component {
        id: screensPage
        Column {
            width: parent ? parent.width : 0; spacing: 10
            Component.onCompleted: { monsRun.running = false; monsRun.running = true; }
            Repeater { model: n.mons
                Item { id: mc; required property var modelData; required property int index
                    readonly property var rates: [...new Set(mc.modelData.availableModes.filter(x => x.startsWith(mc.modelData.width + "x" + mc.modelData.height + "@")).map(x => Math.round(parseFloat(x.split("@")[1]))))].sort((a, b) => b - a)
                    readonly property var mine: n.screenPick[mc.modelData.description || mc.modelData.name] || {}
                    width: parent.width; height: mcol.height + 20
                    PixBox { anchors.fill: parent; radius: 9; u: 4; color: n.well(0.06) }
                    Column { id: mcol; x: 12; y: 10; width: parent.width - 24; spacing: 0
                        Text { text: (mc.index === 0 ? "♡ " : "") + mc.modelData.name + "  ·  " + mc.modelData.width + "x" + mc.modelData.height + " @ " + Math.round(mc.modelData.refreshRate) + "hz"; color: n.ink; font { family: n.theme.font; pixelSize: 15 } }
                        Text { width: parent.width; elide: Text.ElideRight; text: (mc.modelData.make + " " + mc.modelData.model).trim() + (mc.index === 0 ? "  (the bar and desk widgets live here)" : ""); color: Qt.alpha(n.ink, 0.55); font { family: n.theme.font; pixelSize: 12 } }
                        Line { label: "smoothness"; hint: "how many times a second it draws"
                            Row { anchors.verticalCenter: parent.verticalCenter; spacing: 6
                                Repeater { model: mc.rates.slice(0, 4)
                                    Chip { required property int modelData; text: modelData + "hz"; on: Math.round(mc.modelData.refreshRate) === modelData
                                        onHit: n.setScreen(mc.modelData, { mode: mc.modelData.width + "x" + mc.modelData.height + "@" + modelData }) } } } }
                        Line { label: "size"; hint: "bigger = everything larger"
                            Row { anchors.verticalCenter: parent.verticalCenter; spacing: 6
                                Repeater { model: [["auto", "auto"], ["1x", 1], ["1.25x", 1.25], ["1.5x", 1.5], ["2x", 2]]
                                    Chip { required property var modelData; text: modelData[0]
                                        on: modelData[1] === "auto" ? mc.mine.scale === "auto" : mc.mine.scale !== "auto" && Math.abs(mc.modelData.scale - modelData[1]) < 0.01
                                        onHit: n.setScreen(mc.modelData, { scale: modelData[1] }) } } } }
                        Line { visible: mc.index > 0; label: "where it sits"; hint: "next to ur first screen"
                            Row { anchors.verticalCenter: parent.verticalCenter; spacing: 6
                                Repeater { model: [["left", "auto-left"], ["right", "auto-right"], ["above", "auto-up"], ["below", "auto-down"]]
                                    Chip { required property var modelData; text: modelData[0]; on: (mc.mine.place || "auto-right") === modelData[1]
                                        onHit: n.setScreen(mc.modelData, { place: modelData[1] }) } } } }
                    } } }
            Text { width: parent.width; wrapMode: Text.Wrap; color: Qt.alpha(n.ink, 0.5); font { family: n.theme.font; pixelSize: 12 }
                text: "changes show up right away and stay for next time. if a screen goes black, wait a few seconds or press super ctrl alt r." }
        }
    }

    // ---------------------------------------------------------------- gestures (mouse & keys → gestures): Gestures.js, GesturePad.qml, ~/.config/hypr/config/gestures.lua
    property var gest: ({})                 // ~/.config/cute/gestures.json, only what's different from how pinxie came
    property int gestFingers: 3
    property string gestWay: "left"
    FileView { path: Quickshell.env("HOME") + "/.config/cute/gestures.json"; watchChanges: true; printErrors: false; onFileChanged: reload()
        onLoaded: try { n.gest = JSON.parse(text()) || {}; } catch (e) { n.gest = {}; }
        onLoadFailed: n.gest = {} }
    function gestNow(k) { return Gestures.now(gest, k); }
    function saveGest(p) {
        let o = {};
        for (let k in Gestures.usual) if (k in p && p[k] !== Gestures.usual[k] && /^\w*$/.test(p[k])) o[k] = p[k];
        gest = o;
        n.run("mkdir -p ~/.config/cute && cat > ~/.config/cute/gestures.json <<'EOF'\n" + JSON.stringify(o, null, 2) + "\nEOF");
        gestLater.restart();
    }
    function setGest(k, v) { let p = Object.assign({}, gest); p[k] = v; saveGest(p); }
    Timer { id: gestLater; interval: 700; onTriggered: n.run("hyprctl reload >/dev/null") }          // once, after the last click
    Component {
        id: gesturesPage
        Column {
            id: gp
            width: parent ? parent.width : 0; spacing: 0
            readonly property string slot: n.gestFingers + n.gestWay
            readonly property string act: n.gestNow(slot)
            readonly property bool taps: n.gestWay === "tap"
            Item { width: parent.width; height: 46
            Row { spacing: 6
                Repeater { model: [[3, "three fingers"], [4, "four fingers"]]
                    Chip { required property var modelData; text: modelData[1]; on: n.gestFingers === modelData[0]
                        onHit: { n.gestFingers = modelData[0]; if (modelData[0] === 4 && n.gestWay === "tap") n.gestWay = "left"; } } } }
            Chip { anchors.right: parent.right; visible: Object.keys(n.gest).length > 0; text: "back to how pinxie came"; onHit: { n.saveGest({}); Cute.sfx("off"); n.talk("all the usual swipes again!"); } }
            }
            Item { width: parent.width; height: pad.height + 18
            GesturePad { id: pad; x: 4; fingers: n.gestFingers; way: n.gestWay; act: Gestures.scene(gp.act); live: n.open && !n.searching }
            Column {                    // what each way does now
                id: ways
                readonly property int many: n.gestFingers === 3 ? 5 : 4          // four fingers can't tap
                x: 292; y: Math.round((pad.height - (many * 48 - 8)) / 2); width: parent.width - x; spacing: 8
                Repeater { model: ["left", "right", "up", "down", "tap"].slice(0, ways.many)
                    Item { id: wy; required property string modelData
                        readonly property bool on: n.gestWay === modelData
                        width: ways.width; height: 40
                        transform: Hop { press: wym.pressed; high: 3 }
                        PixBox { anchors.fill: parent; radius: 8; u: 4; color: wy.on ? Cute.pink : wym.containsMouse ? n.well(0.16) : n.well(0.08); line: wy.on ? n.ink : "transparent" }
                        Canvas { id: arrow; x: 14 + (wy.on ? (wy.modelData === "left" ? -nudge : wy.modelData === "right" ? nudge : 0) : 0); y: 9 + (wy.on ? (wy.modelData === "up" ? -nudge : wy.modelData === "down" ? nudge : 0) : 0); width: 22; height: 22
                            readonly property int nudge: n.beat % 2 ? 2 : 0
                            readonly property string look: String(n.ink); onLookChanged: requestPaint()
                            onPaint: { let g = getContext("2d"), w = wy.modelData; g.clearRect(0, 0, 22, 22); g.fillStyle = String(n.ink);
                                let D = (x, y) => { let q = w === "left" ? [x, y] : w === "right" ? [10 - x, y] : w === "up" ? [y, x] : [y, 10 - x]; g.fillRect(q[0] * 2, q[1] * 2, 2, 2); };
                                if (w === "tap") { [[1, 4], [4, 3], [7, 4]].forEach(q => g.fillRect(q[0] * 2, q[1] * 2, 4, 6)); return; }
                                for (let i = 0; i < 5; i++) for (let j = -i; j <= i; j++) if (i < 4) D(1 + i, 5 + j); for (let i = 5; i < 10; i++) for (let j = -1; j <= 1; j++) D(i, 5 + j); } }
                        Text { x: 50; anchors.verticalCenter: parent.verticalCenter; text: wy.modelData; color: Qt.alpha(n.ink, 0.6); font { family: n.theme.font; pixelSize: 13 } }
                        Text { anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter } text: Gestures.name(n.gestNow(n.gestFingers + wy.modelData), wy.modelData === "tap"); color: n.ink; font { family: n.theme.font; pixelSize: 15 } }
                        MouseArea { id: wym; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: { Cute.sfx("tick"); n.gestWay = wy.modelData; pad.again(); if (wy.modelData === "tap" && !n.win("tapToClick")) n.talk("tap to click is off, so taps don't count right now."); } } } }
            }
            }
            Column {                    // what it could do
                width: parent.width; spacing: 10
                Repeater { model: Gestures.groups
                    Column { id: grp; required property var modelData; width: parent.width; spacing: 6
                        Text { text: grp.modelData[0]; color: Qt.alpha(n.ink, 0.6); font { family: n.theme.font; pixelSize: 13 } }
                        Flow { width: parent.width; spacing: 6
                            Repeater { model: grp.modelData[1]
                                Chip { required property var modelData; text: modelData[1]; on: gp.act === modelData[0]
                                    onHit: { if (gp.act === modelData[0]) { pad.again(); return; } n.setGest(gp.slot, modelData[0]); n.talk((gp.taps ? "tap" : n.gestWay) + "... " + modelData[1] + "!"); } } } } } }
                Chip { text: gp.taps ? "middle click" : "nothing"; on: !Gestures.find(gp.act); tint: Cute.mint; onHit: { n.setGest(gp.slot, ""); n.talk(gp.taps ? "just a click, then." : "that one can rest."); } }
                Item { width: 1; height: 2 }
                Line { label: "swipe length"
                    Row { anchors.verticalCenter: parent.verticalCenter; spacing: 6
                        Repeater { model: ["short", "normal", "long"]
                            Chip { required property string modelData; text: modelData; on: n.gestNow("far") === modelData; onHit: n.setGest("far", modelData) } } } }
                Line { label: "volume & light speed"
                    Row { anchors.verticalCenter: parent.verticalCenter; spacing: 6
                        Repeater { model: ["slow", "normal", "fast"]
                            Chip { required property string modelData; text: modelData; on: n.gestNow("speed") === modelData; onHit: n.setGest("speed", modelData) } } } }
            }
        }
    }

    // ---------------------------------------------------------------- keys (mouse & keys → keys)
    property var binds: []                  // what's bound now, as "SUPER+M" (hyprctl binds -j)
    property var keyRemap: ({})             // ~/.config/cute/keys.json
    property var bookRows: []               // [label, default "SUPER+M"] from the shortcut book
    property string keyEdit: ""             // the default key of the row being changed
    property var keyMods: ({ SUPER: true })
    property string keyKey: ""
    Process { id: bindsRun; command: ["hyprctl", "-j", "binds"]
        stdout: StdioCollector { onStreamFinished: try { n.binds = JSON.parse(text).map(b => KeyNames.fromBind(b)); } catch (e) { n.binds = []; } } }
    FileView { path: Quickshell.env("HOME") + "/.config/cute/keys.json"; watchChanges: true; printErrors: false; onFileChanged: reload()
        onLoaded: try { n.keyRemap = JSON.parse(text()) || {}; } catch (e) { n.keyRemap = {}; }
        onLoadFailed: n.keyRemap = {} }
    FileView { path: Quickshell.shellPath("Cheatsheet.qml"); printErrors: false
        onLoaded: { let rows = [], re = /\["([^"]+)", "([^"]+)"/g, m, t = text(), seen = {};
            while ((m = re.exec(t))) { let c = KeyNames.fromBook(m[1]); if (c && !seen[c]) { seen[c] = 1; rows.push([m[2], c]); } }
            n.bookRows = rows; } }
    function keyNow(c) { return c in n.keyRemap ? n.keyRemap[c] : c; }          // a row's key today ("" = off)
    function keyOwner(c) {          // which default key does combo c belong to now? ("" = free)
        for (let r of n.bookRows) if (KeyNames.norm(n.keyNow(r[1])) === c && n.keyNow(r[1]) !== "") return r[1];
        return n.binds.indexOf(c) >= 0 ? "?" : "";
    }
    function saveKeys(p) {
        for (let k in p) if (p[k] !== "" && KeyNames.norm(p[k]) === k) delete p[k];      // back to its own key: no need to keep it
        n.keyRemap = p;
        n.run("mkdir -p ~/.config/cute && cat > ~/.config/cute/keys.json <<'EOF'\n" + JSON.stringify(p, null, 2) + "\nEOF\nhyprctl reload >/dev/null");
        Qt.callLater(() => bindsLater.restart());
    }
    Timer { id: bindsLater; interval: 1200; onTriggered: { bindsRun.running = false; bindsRun.running = true; } }
    function keyCombo() { return KeyNames.norm(KeyNames.MODS.filter(m => n.keyMods[m]).concat([n.keyKey]).join("+")); }
    function keyLabel(c) { let r = n.bookRows.find(x => x[1] === c); return r ? r[0] : "something else"; }
    Component {
        id: keysPage
        Column {
            width: parent ? parent.width : 0; spacing: 4
            Component.onCompleted: { bindsRun.running = false; bindsRun.running = true; n.keyEdit = ""; }
            Text { width: parent.width; wrapMode: Text.Wrap; color: Qt.alpha(n.ink, 0.6); font { family: n.theme.font; pixelSize: 12 }
                text: "click a key to change it. the shortcut book (super /) shows ur new keys too. " + (Object.keys(n.keyRemap).length ? Object.keys(n.keyRemap).length + " changed so far." : "") }
            Chip { visible: Object.keys(n.keyRemap).length > 0; text: "all back to the usual keys"; onHit: { n.saveKeys({}); n.keyEdit = ""; Cute.sfx("off"); n.talk("every key is back where it was!"); } }
            Item { width: 1; height: 4 }
            Repeater { model: n.bookRows.filter(r => n.keyNow(r[1]) === "" || n.binds.indexOf(KeyNames.norm(n.keyNow(r[1]))) >= 0)      // only real desktop keys (not keys inside a pop-up)
                Item { id: kr; required property var modelData
                    readonly property string def: modelData[1]
                    readonly property string now: n.keyNow(def)
                    readonly property bool editing: n.keyEdit === def
                    width: parent.width; height: editing ? 128 : 36
                    PixBox { anchors.fill: parent; radius: 7; u: 4; color: kr.editing ? n.well(0.12) : krm.containsMouse ? n.well(0.08) : "transparent" }
                    Text { x: 10; y: 9; width: parent.width - 220; elide: Text.ElideRight; text: kr.modelData[0]; color: n.ink; font { family: n.theme.font; pixelSize: 14 } }
                    Row { anchors.right: parent.right; anchors.rightMargin: 10; y: 6; spacing: 6
                        Text { visible: kr.now !== kr.def; y: 3; text: "changed"; color: Cute.isLight ? "#bc237c" : Cute.accent; font { family: n.theme.font; pixelSize: 11 } }
                        PixBox { width: kcap.implicitWidth + 16; height: 24; radius: 6; u: 2; color: kr.now === "" ? n.well(0.1) : Cute.butter; line: Cute.k("#3a1f2b")
                            Text { id: kcap; anchors.centerIn: parent; text: kr.now === "" ? "off" : KeyNames.toBookKeys(kr.now); color: Cute.k("#3a1f2b"); font { family: n.theme.font; pixelSize: 13 } } } }
                    MouseArea { id: krm; width: parent.width; height: 36; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: { if (kr.editing) { n.keyEdit = ""; return; }
                            let parts = KeyNames.norm(kr.now || kr.def).split("+"); let m = {}; parts.slice(0, -1).forEach(x => m[x] = true);
                            n.keyMods = m; n.keyKey = ""; n.keyEdit = kr.def; Cute.sfx("tick"); kgrab.forceActiveFocus(); n.talk("press the new key!"); } }
                    Item { visible: kr.editing; x: 10; y: 40; width: parent.width - 20; height: 84
                        readonly property string combo: n.keyKey ? n.keyCombo() : ""
                        readonly property string owner: combo ? n.keyOwner(combo) : ""
                        readonly property bool clash: owner !== "" && owner !== kr.def
                        Row { spacing: 6
                            Repeater { model: ["SUPER", "SHIFT", "CTRL", "ALT"]
                                Chip { required property string modelData; text: modelData.toLowerCase(); on: !!n.keyMods[modelData]
                                    onHit: { let m = Object.assign({}, n.keyMods); m[modelData] = !m[modelData]; n.keyMods = m; kgrab.forceActiveFocus(); } } }
                            Text { y: 7; text: "+"; color: n.ink; font { family: n.theme.font; pixelSize: 14 } }
                            Item { width: 110; height: 30
                                PixBox { anchors.fill: parent; radius: 7; u: 4; color: "#fff6fa"; line: kgrab.activeFocus ? Cute.accent : Qt.alpha(n.ink, 0.25) }
                                Text { anchors.centerIn: parent; text: n.keyKey ? KeyNames.toBookKeys(n.keyKey) : kgrab.activeFocus ? "press a key" : "click, then press"; color: n.keyKey ? Cute.k("#3a1f2b") : Qt.alpha(Cute.k("#3a1f2b"), 0.45); font { family: n.theme.font; pixelSize: 13 } }
                                MouseArea { anchors.fill: parent; onClicked: kgrab.forceActiveFocus() }
                                Item { id: kgrab; focus: kr.editing
                                    onActiveFocusChanged: n.typing = activeFocus
                                    Keys.onPressed: e => { if (e.key === Qt.Key_Escape) { n.keyEdit = ""; keys.forceActiveFocus(); e.accepted = true; return; }
                                        let k = KeyNames.fromQt(e.key, e.text); if (k) { n.keyKey = k; Cute.sfx("tick"); } e.accepted = true; } } } }
                        Text { y: 38; width: parent.width; elide: Text.ElideRight; font { family: n.theme.font; pixelSize: 12 }
                            color: parent.clash ? (Cute.isLight ? "#bc237c" : Cute.warn) : Qt.alpha(n.ink, 0.6)
                            text: !parent.combo ? (KeyNames.norm(parent.combo || "x").startsWith("x") && !Object.keys(n.keyMods).some(m => n.keyMods[m]) ? "add at least one of super, shift, ctrl or alt" : "")
                                : !Object.keys(n.keyMods).some(m => n.keyMods[m]) ? "add super, shift, ctrl or alt too, or it'd fire while u type"
                                : parent.clash ? KeyNames.toBookKeys(parent.combo) + " already does: " + n.keyLabel(parent.owner) + ". swap them?" : KeyNames.toBookKeys(parent.combo) + " is free ♡" }
                        Row { y: 56; spacing: 6
                            Chip { visible: !!parent.parent.combo && Object.keys(n.keyMods).some(m => n.keyMods[m]); text: parent.parent.clash ? "swap them" : "use it"; tint: Cute.mint; on: true
                                onHit: { let p = Object.assign({}, n.keyRemap), c = parent.parent.combo, o = parent.parent.owner;
                                    if (parent.parent.clash) { if (o === "?") { n.talk("that key belongs to something not in the book, pick another one"); return; } p[o] = kr.now || kr.def; }
                                    p[kr.def] = n.keyKey ? KeyNames.MODS.filter(m => n.keyMods[m]).concat([n.keyKey]).join("+") : c;
                                    n.saveKeys(p); n.keyEdit = ""; keys.forceActiveFocus(); Cute.sfx("ok"); n.talk("done! try it ♡"); } }
                            Chip { text: "switch it off"; onHit: { let p = Object.assign({}, n.keyRemap); p[kr.def] = ""; n.saveKeys(p); n.keyEdit = ""; keys.forceActiveFocus(); n.talk("off! nothing happens on that key now"); } }
                            Chip { visible: kr.now !== kr.def; text: "the usual key"; onHit: { let p = Object.assign({}, n.keyRemap); delete p[kr.def]; n.saveKeys(p); n.keyEdit = ""; keys.forceActiveFocus(); n.talk("back to " + KeyNames.toBookKeys(kr.def)); } }
                            Chip { text: "cancel"; onHit: { n.keyEdit = ""; keys.forceActiveFocus(); } } } } } }
        }
    }

    Component {
        id: napsPage
        Item {
            readonly property var kinds: [["dim", "dim", "a little sleepy"], ["lock", "lock", "the Kirby title"], ["dpms", "screen off", "lights out"], ["suspend", "sleep", "the whole computer naps"]]
            Row {                       // four clocks on the wall, one for each step
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 24
                Repeater {
                    model: parent.parent.kinds
                    Item {
                        id: clk
                        required property var modelData
                        required property int index
                        readonly property var a: n.s.nap ? n.s.nap[modelData[0]] : null
                        readonly property bool on: !!(a && a.on)
                        readonly property int secs: a ? a.secs : 0
                        width: 132; height: 196
                        Rectangle { x: 64; width: 4; height: 10; color: Qt.alpha(n.ink, 0.4) }         // nail
                        Canvas {                // the clock face; the hand shows the wait
                            id: face
                            x: 22; y: 8; width: 88; height: 88
                            transform: Hop { id: clkHop; press: facem.pressed; high: 4 }
                            property int sweep: 0
                            Timer { running: clk.on && n.open; repeat: true; interval: 1000; onTriggered: face.sweep = (face.sweep + 1) % 12 }
                            readonly property string key: [clk.on, clk.secs, sweep, facem.containsMouse].join()
                            onKeyChanged: requestPaint()
                            onPaint: {
                                let g = getContext("2d"), c = 4, m = 10.5; g.clearRect(0, 0, width, height);
                                let rim = String(clk.on ? [Cute.pink, Cute.mint, Cute.mauve, Cute.peach][clk.index] : Qt.alpha(n.ink, 0.3)), paper = facem.containsMouse ? "#ffffff" : "#fff6ea", ink = String(n.ink);
                                for (let y = 0; y < 22; y++) for (let x = 0; x < 22; x++) { let d = Math.hypot(x - m, y - m); if (d > 10.6) continue; g.fillStyle = d > 8.6 ? rim : paper; g.fillRect(x * c, y * c, c, c); }
                                g.fillStyle = String(Qt.alpha(n.ink, 0.45));
                                for (let k = 0; k < 12; k++) { let t = k / 12 * Math.PI * 2; g.fillRect(Math.round(m + Math.sin(t) * 7.2) * c, Math.round(m - Math.cos(t) * 7.2) * c, c, c); }
                                if (!clk.on) { g.fillStyle = String(Qt.alpha(n.ink, 0.5)); for (let i = -3; i <= 3; i++) { g.fillRect((m + i) * c, (m + i) * c, c, c); g.fillRect((m + i) * c, (m - i) * c, c, c); } return; }
                                let hand = (len, t, col) => { g.fillStyle = col; for (let r = 0; r <= len; r += 0.5) g.fillRect(Math.round(m + Math.sin(t) * r) * c, Math.round(m - Math.cos(t) * r) * c, c, c); };
                                hand(6.5, Math.min(1, clk.secs / 3600) * Math.PI * 2 * 0.999, ink);          // the wait: a full turn = an hour
                                hand(4.5, sweep / 12 * Math.PI * 2, String(Cute.accent));                   // ticking along
                                g.fillStyle = ink; g.fillRect(Math.round(m) * c, Math.round(m) * c, c, c);
                            }
                            MouseArea { id: facem; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onContainsMouseChanged: if (containsMouse) n.talk(clk.modelData[2] + ": click the clock to turn it " + (clk.on ? "off." : "on."))
                                onClicked: { clkHop.go(); n.bridge(["nap", clk.modelData[0], String(!clk.on), "0"], clk.on ? "no " + clk.modelData[1] + ", got it." : "okay, " + clk.modelData[1] + " again."); } }
                        }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; y: 102; text: clk.modelData[1]; color: n.ink; font { family: n.theme.font; pixelSize: 15 } }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; y: 124; text: clk.on ? "after " + n.mins(clk.secs) : "never"; color: Qt.alpha(n.ink, 0.6); font { family: n.theme.font; pixelSize: 12 } }
                        Row {
                            anchors.horizontalCenter: parent.horizontalCenter; y: 146; spacing: 10
                            opacity: clk.on ? 1 : 0.35
                            Repeater { model: [-1, 1]
                                Item { id: pb; required property int modelData; width: 30; height: 30; transform: Hop { press: pbm.pressed; high: 3 }
                                    PixBox { anchors.fill: parent; radius: 6; u: 4; color: pbm.containsMouse ? Cute.pink : n.well(0.12) }
                                    Text { anchors.centerIn: parent; text: pb.modelData < 0 ? "-" : "+"; color: n.ink; font { family: n.theme.font; pixelSize: 19 } }
                                    MouseArea { id: pbm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; enabled: clk.on
                                        onClicked: { let t = clk.secs, st = t < 300 ? 30 : 60, v = Math.max(30, Math.min(7200, t + pb.modelData * st)); Cute.sfx("tick"); n.bridge(["nap", clk.modelData[0], "true", String(v)], "after " + n.mins(v) + ", then."); } } } }
                        }
                    }
                }
            }
            // the bed, with a sheep fast asleep under the blanket
            Canvas {
                id: bed
                x: Math.round((parent.width - width) / 2); y: 206; width: 340; height: 140
                readonly property string key: [n.beat % 2, Cute.pink].join()
                onKeyChanged: requestPaint()
                onPaint: {
                    let g = getContext("2d"), c = 4; g.clearRect(0, 0, width, height);
                    let px = (x, y, w_, h, col) => { g.fillStyle = String(col); g.fillRect(x * c, y * c, w_ * c, h * c); };
                    let wood = n.wood, dark = Qt.darker(n.wood, 1.5), breathe = n.beat % 2;
                    px(2, 6, 6, 28, wood); px(2, 6, 6, 2, dark); px(77, 16, 5, 18, wood); px(77, 16, 5, 2, dark);       // head and foot boards
                    px(8, 22, 69, 6, "#f4ecf6"); px(8, 28, 69, 4, dark);                                              // mattress and frame
                    px(10, 15, 16, 8, "#ffffff"); px(10, 22, 16, 1, "#d8cfe0");                                       // pillow
                    // sheep: woolly head on the pillow
                    let wool = "#fdfaf6", face = "#6a5560";
                    px(14, 9, 10, 9, wool); px(13, 10, 1, 7, wool); px(24, 10, 1, 7, wool); px(15, 8, 8, 1, wool);
                    px(16, 12, 7, 6, face); px(14, 13, 2, 2, face); px(23, 13, 2, 2, face);
                    px(17, 14, 2, 1, "#f2d8e4"); px(20, 14, 2, 1, "#f2d8e4"); px(18, 16, 3, 1, "#f2a0bd");            // closed eyes, nose
                    // blanket, rising and falling as it breathes
                    let top = 18 - breathe;
                    for (let y = top; y < 28; y++) for (let x = 24; x < 76; x++) px(x, y, 1, 1, ((Math.floor(x / 4) + Math.floor((y - top) / 4)) % 2) ? Cute.pink : Qt.lighter(Cute.pink, 1.15));
                    px(24, top, 52, 1, Qt.darker(Cute.pink, 1.2));
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: n.talk(["shh, it's counting sheep.", "baa... zzz", "it dreams of fluffy clouds."][n.beat % 3]) }
            }
            Repeater {                  // zzz from the sheep
                model: 3
                Text { required property int index; x: bed.x + 104 - index * 8; y: 236 - index * 14 - (n.tick % 6); text: "z"; color: Qt.alpha(n.ink, 0.55 - index * 0.13); font { family: n.theme.font; pixelSize: 13 + index * 4 } }
            }
            Text { y: 360; width: parent.width; wrapMode: Text.Wrap; horizontalAlignment: Text.AlignHCenter; color: Qt.alpha(n.ink, 0.55); font { family: n.theme.font; pixelSize: 12 }
                text: "music playing and focus mode keep everything awake. on battery it still sleeps after 15 min." }
        }
    }
}
