// Super+D: find and open anything. A space map: nothing typed = the eight apps you use most as planets on a path, and the
// rocket flies to the one you point at; typing finds apps, open windows, files, little
// jobs (lock, wallpaper...) and does sums. Start with > to run a command. Enter opens, arrows move, Esc closes.
// Tab: on the map the other galaxy (your last files, as moons), while typing the next kind (folders, photos, papers, inside files).
// A file shows itself on the big planet; the right arrow goes to what you can do with it. finder.py does the searching.
// How often you open things is remembered in ~/.local/state/cute-launcher.json and slowly forgotten (half after two weeks).
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import "pixelui" // PIXEL

Pop {
    id: p
    title: withFile ? "open it with?" : home && galaxy === "files" ? "which one?" : "where to?"
    face: ""
    cardWidth: 820; ears: Cute.mauve
    visible: open || fade > 0 || blast.running          // until the rocket has left the screen
    property alias line: input
    property var used: ({})                 // name -> [points, time]
    property var windows: []
    property var files: []                  // what finder.py found
    property var latest: null               // the files galaxy (null = not asked yet)
    property string galaxy: "apps"          // the map: apps | files
    property string view: "all"             // typing: all | folders | photos | papers | inside
    readonly property var views: home ? [["apps", "󰣆", "apps"], ["files", "󰈙", "files"]] : [["all", "󰓎", "all"], ["folders", "󰉋", "folders"], ["photos", "󰋩", "photos"], ["papers", "󰈙", "papers"], ["inside", "󰍉", "inside files"]]
    property bool digging: false            // finder.py is still looking
    property var withFile: null             // choosing another app for this file
    property var withApps: []
    property string typedBefore: ""
    property int tool: -1                   // the button under the planet the keyboard is on
    property string told: ""                // "copied!"
    property var peek: ({})                 // what finder.py saw in the picked file
    readonly property var acts: !picked || picked.kind !== "file" ? [] : picked.dir ? [["open", "󰏌", "open"], ["term", "󰆍", "terminal"], ["copy", "󰆏", "copy"]]
        : [["open", "󰏌", "open"], ["show", "󰉋", "folder"], ["copy", "󰆏", "copy"], ["phone", "󰄜", "phone"], ["with", "󰀻", "other app"]]
    // showcase mode: never my real files (known from the start, and it can go on while this is open)
    readonly property bool secret: Showcase.on
    onSecretChanged: { fd.ask++; fd.running = false; near_.running = false; withFile = null; peek = {}; latest = secret ? pretend : null; if (!open) return; if (!secret && galaxy === "files") near_.running = true; ask(); }
    readonly property var pretend: ["moon cake recipe.md", "bunny in the garden.png", "star map.pdf", "letter to the moon.docx", "tiny robot.png", "song ideas.txt", "space trip plan.pdf", "sleepy cat.jpg"].map((n, i) => ({ p: Quickshell.env("HOME") + "/Documents/" + n, d: false, s: 40000 * (i + 1), m: Date.now() - i * 5400000, fake: true }))
    property var hits: []
    property int at: 0
    property var near: []                   // the apps that are planets now
    // where the planets are: x, y, size. The first one is the app you use most.
    readonly property var spots: [[84, 268, 112], [186, 92, 100], [300, 262, 92], [408, 116, 88], [502, 276, 84], [588, 92, 80], [688, 254, 76], [722, 88, 68]]
    readonly property var tints: [Cute.accent, Cute.mauve, Cute.mint, Cute.peach, "#9fc4ff", Cute.butter, Cute.pink, Cute.mint]
    property int beat: 0                    // the sky twinkles and bobs on this
    Timer { running: p.open; repeat: true; interval: 420; onTriggered: p.beat++ }
    function way(t) {                       // the winding path, t = 0 at the first planet, 1 at the second...
        let P = spots, i = Math.max(0, Math.min(P.length - 2, Math.floor(t))), f = t - i, a = P[Math.max(0, i - 1)], b = P[i], c = P[i + 1], d = P[Math.min(P.length - 1, i + 2)];
        let go = k => 0.5 * (2 * b[k] + (c[k] - a[k]) * f + (2 * a[k] - 5 * b[k] + 4 * c[k] - d[k]) * f * f + (3 * b[k] - a[k] - 3 * c[k] + d[k]) * f * f * f);
        return [go(0), go(1)];
    }
    property bool off: false                // the rocket is flying
    property bool moved: false              // you chose a line yourself: late results must not move it
    Connections { target: DesktopEntries.applications; function onValuesChanged() { if (p.open) p.refresh(true); } }
    readonly property bool home: input.text.trim() === "" && !withFile
    readonly property var picked: hits[at] ?? null
    onPickedChanged: { tool = -1; told = ""; peek = {}; if (open && !home && picked && picked.kind === "file" && !picked.fake) glance.restart(); else glance.stop(); }
    onOpenChanged: if (!open) { look.stop(); glance.stop(); fd.running = false; eye.running = false; near_.running = false; apps_.running = false; digging = false; }

    readonly property var jobs: [
        ["Lock the screen", "lock kunci", "󰌾", [Quickshell.env("HOME") + "/.local/bin/cute-lock"]], ["Change wallpaper", "wallpaper background latar", "󰸉", [Quickshell.env("HOME") + "/.local/bin/cute-wall", "pick"]],
        ["My workshop", "settings pengaturan workshop", "󰒓", ["qs", "-c", "overview", "ipc", "call", "workshop", "toggle", ""]], ["Light or dark", "theme dark light gelap terang", "󰔎", [Quickshell.env("HOME") + "/.local/bin/theme-toggle"]],
        ["Focus mode", "focus timer pomodoro fokus", "󰔛", [Quickshell.env("HOME") + "/.local/bin/focus-mode"]], ["Clipboard", "clipboard copied paste salin", "󰅌", [Quickshell.env("HOME") + "/.local/bin/cute-clip", "toggle"]],
        ["Screenshot", "screenshot picture tangkapan layar", "󰹑", [Quickshell.env("HOME") + "/.local/bin/cute-cam", "photo"]], ["Mute notifications", "notifications mute dnd quiet", "󰂛", "quiet"],
        ["Music", "music song player lagu", "󰝚", "music"], ["Sound", "volume sound audio suara", "󰕾", "volume"], ["Wi-Fi and Bluetooth", "wifi bluetooth network internet", "󰤨", "network"],
        ["Calendar and weather", "calendar weather events kalender cuaca", "󰸗", "calendar"], ["Battery and power", "battery power shutdown restart sleep baterai", "󰂄", "system"]]

    FileView { id: mem; path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/cute-launcher.json"; blockLoading: true; printErrors: false }
    Process {
        id: wins
        command: ["hyprctl", "-j", "clients"]
        stdout: StdioCollector { onStreamFinished: { try { p.windows = JSON.parse(text).filter(w => w.mapped && w.title); } catch (e) {} if (!p.home) p.refresh(true); } }
    }
    readonly property string finder: Qt.resolvedUrl("finder.py").toString().replace("file://", "")
    Process {
        id: fd
        property int ask: 0
        stdout: SplitParser { onRead: l => {
            let r; try { r = JSON.parse(l); } catch (e) { return; }
            if (r.t !== String(fd.ask)) return;                 // an answer to what was typed before
            if (r.items) { p.files = r.items; p.digging = false; }
            else if (r.done !== undefined) p.digging = false;
            else p.files = p.files.concat([r]);
            if (!p.home && !p.withFile) p.refresh(true);
        } }
    }
    Timer { id: look; interval: p.view === "inside" ? 260 : 90; onTriggered: {
        let q = input.text.trim();
        if (p.secret) { p.files = p.pretend.filter(f => p.view !== "folders" && (p.view !== "photos" || /g$/.test(f.p)) && (p.view !== "papers" || !/g$/.test(f.p)) && q.toLowerCase().split(/\s+/).every(w => f.p.split("/").pop().indexOf(w) >= 0)); p.digging = false; p.refresh(true); return; }
        fd.running = false; fd.ask++; fd.environment = { FINDER_TAG: String(fd.ask) };
        fd.command = ["python3", p.finder].concat(p.view === "inside" ? ["inside"] : ["names", p.view], q.split(/\s+/)); fd.running = true;
    } }
    function ask() {                        // look for files again: the words or the kind changed
        let q = input.text.trim(); files = []; fd.ask++; tool = -1;
        if (q.length > (view === "inside" ? 2 : 1) && q[0] !== ">" && !withFile) { digging = true; look.restart(); } else { digging = false; look.stop(); fd.running = false; }
        refresh();
    }
    Process {                               // the files galaxy
        id: near_
        command: ["python3", p.finder, "latest"]
        stdout: StdioCollector { onStreamFinished: { if (p.secret) return; try { p.latest = JSON.parse(text).items; } catch (e) { p.latest = []; } if (p.home && p.galaxy === "files") p.refresh(true); } }
    }
    Process {                               // a look at the picked file
        id: eye
        stdout: StdioCollector { onStreamFinished: { try { let r = JSON.parse(text); if (p.picked && p.picked.go === r.p) p.peek = r; } catch (e) {} } }
    }
    Timer { id: glance; interval: 110; onTriggered: { eye.running = false; eye.command = ["python3", p.finder, "look", p.picked.go]; eye.running = true; } }
    Process {                               // apps that can open the file (Burrow knows)
        id: apps_
        stdout: StdioCollector { onStreamFinished: { try { let r = JSON.parse(text); p.withApps = r.apps.concat(r.others); } catch (e) { p.withApps = []; } if (p.withFile) p.refresh(true); } }
    }
    function swap() {                       // the planets drift off, the other galaxy pops up
        if (warping.running || off) return;
        Cute.sfx("hop"); warping.restart();
    }
    function setView(v) { if (v === view) return; view = v; Cute.sfx("tick"); ask(); }
    function next(by) {
        if (withFile || input.text.trim()[0] === ">") return;
        if (home) swap(); else setView(views[(views.findIndex(v => v[0] === view) + by + views.length) % views.length][0]);
    }
    property real warp: 0
    SequentialAnimation {
        id: warping
        NumberAnimation { target: p; property: "warp"; to: 1; duration: 170; easing.type: Easing.InQuad }
        ScriptAction { script: { p.near = []; p.galaxy = p.galaxy === "apps" ? "files" : "apps"; p.warp = 0; if (p.galaxy === "files" && !p.latest) { if (p.secret) p.latest = p.pretend; else near_.running = true; } p.refresh(); } }
    }
    function sizeOf(b) { let u = ["B", "KB", "MB", "GB"], i = 0; while (b >= 1000 && i < 3) { b /= 1000; i++; } return (b < 10 && i ? b.toFixed(1) : Math.round(b)) + " " + u[i]; }
    function whenOf(ms) {
        let a = new Date(ms), n = new Date(), d = Math.round((new Date(n.getFullYear(), n.getMonth(), n.getDate()) - new Date(a.getFullYear(), a.getMonth(), a.getDate())) / 86400000);
        return d <= 0 ? "today " + Qt.formatTime(a, "HH:mm") : d === 1 ? "yesterday" : d < 7 ? d + " days ago" : Qt.formatDate(a, a.getFullYear() === n.getFullYear() ? "d MMM" : "d MMM yyyy");
    }
    function fileRow(f) {
        let n = f.p.split("/").pop();
        return { key: "f" + f.p, kind: "file", name: n, sub: f.note || tilde(f.p.slice(0, f.p.length - n.length)), glyph: fileIcon(f.d ? "/" : f.p), go: f.p, dir: f.d, pic: f.pic || "", fake: !!f.fake, facts: f.d ? "" : sizeOf(f.s) + ", " + whenOf(f.m) };
    }
    function act(what) {                    // the buttons under the planet
        let h = picked; if (!h || h.kind !== "file" || off || told) return;
        if (h.fake) { Cute.sfx("bad"); return; }
        if (what === "open") { pick(); return; }
        if (what === "with") {
            typedBefore = input.text; withApps = []; withFile = h; view = "all"; input.text = ""; ask(); Cute.sfx("tick");
            apps_.command = ["python3", finder, "apps", h.go]; apps_.running = true; return;
        }
        remember(h.go);
        if (what === "copy") {              // the file itself, to paste in a folder or a chat
            Quickshell.execDetached(["sh", "-c", 'printf "%s\\r\\n" "$1" | wl-copy -t text/uri-list', "sh", "file://" + h.go.split("/").map(encodeURIComponent).join("/")]);
            told = "copied!"; Cute.sfx("snap"); bye2.start(); return;
        }
        if (what === "show") start(["sh", "-c", 'if [ -x "$HOME/.local/bin/burrow" ]; then exec "$HOME/.local/bin/burrow" "$1"; fi; exec xdg-open "$(dirname "$1")"', "sh", h.go]);
        else if (what === "term") start(["kitty", "--directory", h.go]);
        else if (what === "phone") start(["sh", "-c", 'command -v localsend >/dev/null && exec localsend "$1"; exec notify-send "to phone" "this needs LocalSend"', "sh", h.go]);
        off = true; Cute.sfx("ok"); fly(); bye.start();
    }
    Timer { id: bye2; interval: 620; onTriggered: p.close() }
    function back_() {                      // Esc: one step back, then out
        if (withFile) { let t = typedBefore; withFile = null; input.text = t; ask(); Cute.sfx("tick"); }
        else if (tool >= 0) tool = -1;
        else close();
    }

    function show() {
        try { used = JSON.parse(mem.text()); } catch (e) {}
        off = false; files = []; latest = secret ? pretend : null; galaxy = "apps"; view = "all"; withFile = null; told = ""; tool = -1; warp = 0; input.text = ""; wins.running = true; refresh(); open = true; input.forceActiveFocus();
    }
    function points(name) { let u = used[name]; return u ? u[0] * Math.pow(0.5, (Date.now() / 86400000 - u[1]) / 14) : 0; }
    function remember(name) { let u = Object.assign({}, used); for (let k in u) if (k[0] === "/" && points(k) < 0.02) delete u[k]; u[name] = [Math.round((points(name) + 1) * 1000) / 1000, Math.round(Date.now() / 864000) / 100]; used = u; mem.setText(JSON.stringify(u)); }

    // how well do the typed words fit? 0 = not at all
    function fit(q, name, more) {
        let n = name.toLowerCase(), words = n.split(/[\s\-_.]+/);
        if (n === q) return 200;
        if (n.startsWith(q)) return 150;
        if (words.some(w => w.startsWith(q))) return 110;
        if (q.length > 1 && words.map(w => w[0] ?? "").join("").startsWith(q)) return 90;
        if (n.indexOf(q) >= 0) return 70;
        if (more && q.split(/\s+/).every(w => (" " + n + " " + more.toLowerCase()).indexOf(" " + w) >= 0)) return 45;
        if (q.length > 2) { let i = 0; for (let c of n) if (c === q[i]) i++; if (i === q.length) return 15; }
        return 0;
    }
    function sum(q) {
        let s = q.replace(/(\d),(\d)/g, "$1.$2").replace(/[x×]/gi, "*").replace(/[÷:]/g, "/").replace(/(\d)\s*%\s*(of|dari)\s*/gi, "$1/100*").replace(/(\d)\s*%/g, "$1/100").replace(/\^/g, "**").replace(/=\s*$/, "");
        if (!/^[\d\s.+\-*\/()]+$/.test(s) || !/\d\s*[+\-*\/)]+\s*[\d(.\-]/.test(s)) return null;
        try { let v = eval("(" + s + ")"); return typeof v === "number" && isFinite(v) ? String(Math.round(v * 1e8) / 1e8) : null; } catch (e) { return null; }
    }
    function tilde(f) { return f.replace(Quickshell.env("HOME"), "~").replace(/\/$/, ""); }
    function fileIcon(f) {
        if (f.endsWith("/")) return "󰉋";
        let e = f.split(".").pop().toLowerCase(), m = { "󰋩": "png jpg jpeg webp gif svg", "󰕧": "mp4 mkv webm mov avi", "󰎆": "mp3 wav flac ogg m4a", "󰈙": "txt md doc docx odt pdf pptx xlsx" };
        for (let k in m) if (m[k].split(" ").indexOf(e) >= 0) return k;
        return "󰈔";
    }

    function refresh(keep) {
        let q = input.text.trim().toLowerCase(), raw = input.text.trim(), out = [], seen = {}, was = keep && moved && picked ? picked.key : "";
        let apps = DesktopEntries.applications.values.filter(a => !a.noDisplay && a.name && !seen[a.name] && (seen[a.name] = true));
        if (withFile) {
            out = withApps.filter(a => !q || fit(q, a.name, "") > 15).slice(0, 40).map(a => ({ key: "o" + a.id, kind: "with", name: a.name, sub: a.default ? "the usual one" : "", icon: (DesktopEntries.byId(a.id.replace(/\.desktop$/, "")) || {}).icon || "", glyph: "󰣆", go: a }));
        } else if (!q && galaxy === "files") {
            out = (latest || []).map(fileRow); near = out;
        } else if (!q) {
            out = apps.map(a => [points(a.name), a]).sort((a, b) => b[0] - a[0] || a[1].name.localeCompare(b[1].name)).slice(0, 8).map(x => appRow(x[1])); near = out;
        } else if (q[0] === ">") {
            let c = raw.slice(1).trim();
            if (c) out = [{ key: "run", kind: "run", name: c, sub: "run this command", glyph: "󰆍", go: c }, { key: "term", kind: "term", name: c, sub: "run it in a terminal", glyph: "󰆍", go: c }];
        } else if (view !== "all") {
            out = files.map(fileRow);
        } else {
            let v = sum(raw);
            if (v !== null) out.push({ key: "sum", kind: "sum", name: "= " + v, sub: "Enter copies it", glyph: "󰃬", go: v });
            let l = [];
            for (let a of apps) { let s = fit(q, a.name, [a.genericName, (a.keywords || []).join(" ")].join(" ")); if (s) l.push([s + Math.min(60, Math.log(1 + points(a.name)) * 18), appRow(a), s <= 45 && points(a.name) < 1]); }
            for (let w of windows) { let s = fit(q, w.title, w.class); if (s > 15) l.push([s * 0.6 + 8, { key: "w" + w.address, kind: "window", name: w.title, sub: "open window, " + (w.workspace.name.startsWith("special") ? "Alt + " + w.workspace.name.slice(8).toUpperCase() : "workspace " + w.workspace.name), icon: (DesktopEntries.heuristicLookup(w.class) || {}).icon || "", glyph: "󰖯", go: w.address }]); }
            for (let j of jobs) { let s = fit(q, j[0], j[1]); if (s > 15) l.push([s * 0.7, { key: "j" + j[0], kind: "job", name: j[0], sub: "", glyph: j[2], go: j[3] }, s === 70]); }
            l.sort((a, b) => b[0] - a[0]);
            let sure = l.filter(x => !x[2]).slice(0, 8), rest = l.filter(x => x[2]).slice(0, 8 - sure.length);
            out = out.concat(sure.map(x => x[1]), files.slice(0, 6).map(fileRow), rest.map(x => x[1]));       // apps that only half fit, and that you never use, come after the files
            out.push({ key: "web", kind: "web", name: "search the web", sub: raw, glyph: "󰖟", go: raw });
        }
        hits = out;
        if (!keep) moved = false;
        at = keep && moved ? Math.max(0, out.findIndex(h => h.key === was)) : 0;
        if (!keep) list.contentY = 0;
    }
    function appRow(a) { return { key: "a" + a.id, kind: "app", name: a.name, sub: a.genericName || a.comment || "", icon: a.icon, glyph: "󰣆", go: a }; }

    // programs start without this shell's own settings (Mesa only, small memory pools), or games couldn't use the NVIDIA card
    readonly property var clean: ({ MALLOC_CONF: null, __EGL_VENDOR_LIBRARY_FILENAMES: null, QSG_RENDER_LOOP: null })
    function start(cmd, dir) { Quickshell.execDetached({ command: cmd, workingDirectory: dir || Quickshell.env("HOME"), environment: clean }); }
    function pick(i) {
        let h = hits[i ?? at];
        if (!h || off) return;
        if (h.kind === "app") { remember(h.name); start(h.go.runInTerminal ? ["kitty", "-e"].concat(h.go.command) : h.go.command, h.go.workingDirectory); }
        else if (h.kind === "window") Hyprland.dispatch('hl.dsp.focus({window="address:' + h.go + '"})');
        else if (h.kind === "file") { if (h.fake) { Cute.sfx("bad"); return; } remember(h.go); start(["xdg-open", h.go]); }
        else if (h.kind === "with") { remember(withFile.go); start(h.go.file ? ["gio", "launch", h.go.file, withFile.go] : ["gtk-launch", h.go.id.replace(/\.desktop$/, ""), withFile.go]); }
        else if (h.kind === "web") start(["zen-browser", "--search", h.go]);
        else if (h.kind === "run") start(["sh", "-c", h.go]);
        else if (h.kind === "term") start(["kitty", "--hold", "sh", "-c", h.go]);
        else if (h.kind === "sum") Quickshell.execDetached(["wl-copy", "--", h.go]);
        off = true; Cute.sfx("ok");
        if (h.kind === "job") later = h.go; else fly();          // a screenshot should not have a rocket in it
        bye.start();
    }
    property var later: null                // jobs wait until the launcher has let go of the keyboard
    Timer { id: bye; interval: p.later ? 190 : 110; onTriggered: { p.close(); if (p.later) job.start(); } }
    Timer { id: job; interval: 60; onTriggered: { let j = p.later; p.later = null; if (j === "quiet") Quickshell.execDetached(["qs", "-c", "overview", "ipc", "call", "bar", "quiet"]); else if (typeof j === "string") Panels.open(j); else p.start(j); } }
    function fly() { let q = ship.mapToItem(rise.parent, 0, 0); rise.x = q.x; rise.from = q.y; blast.restart(); }
    function climb(up) {                    // up and down go to the neighbour on the path that is higher or lower
        for (let i of [at + 1, at - 1]) if (hits[i] && spots[i] && (spots[i][1] < spots[at][1]) === up) { move(i - at); return; }
    }
    function move(by) { tool = -1; if (hits.length) { moved = true; at = Math.max(0, Math.min(hits.length - 1, at + by)); if (!home) { let y = at * 46; if (y < list.contentY) list.contentY = y; else if (y + 46 > list.contentY + list.height) list.contentY = y + 46 - list.height; } } }

    component Face: Item {                  // an app's picture in chunky pixels, or a pixel sign
        id: fc
        property var hit
        property int s: 32
        property color ink: p.theme.cAccent2
        width: s; height: s
        readonly property string src: hit && hit.icon ? (hit.icon[0] === "/" ? "file://" + hit.icon : Quickshell.iconPath(hit.icon, true)) : ""
        PixBox { visible: tiny.status === Image.Ready; anchors.fill: parent; anchors.margins: -4; radius: 8; u: 4; color: "#fff6fa" }
        Image { id: tiny; anchors.fill: parent; source: fc.hit && fc.hit.pic ? "file://" + fc.hit.pic.split("/").map(encodeURIComponent).join("/") : ""; sourceSize: Qt.size(160, 160); fillMode: Image.PreserveAspectCrop; asynchronous: true; autoTransform: true }
        Image { id: im; anchors.fill: parent; visible: fc.src !== "" && status === Image.Ready; source: fc.src; sourceSize: Qt.size(fc.s * 2, fc.s * 2); fillMode: Image.PreserveAspectFit; layer { enabled: true; smooth: false; textureSize: Qt.size(fc.s, fc.s) } }
        PixIcon { visible: !im.visible && tiny.status !== Image.Ready; anchors.centerIn: parent; icon: fc.hit ? fc.hit.glyph : ""; size: fc.s * 0.72; color: fc.ink }
    }

    PxRect {
        width: parent.width; height: 44; radius: 20
        color: Cute.isLight ? Qt.alpha(Cute.surface0, 0.92) : Qt.alpha(Qt.tint(Cute.shade, Qt.alpha("#1f2a5a", 0.4)), 0.85)
        border.width: 2
        border.color: Qt.alpha(p.theme.cAccent, input.text ? 0.9 : 0.35)
        PixSprite { art: "bigstar"; c: 2; x: 18; anchors.verticalCenter: parent.verticalCenter; accent: input.text ? Cute.butter : Cute.pink }
        TextInput {
            id: input
            x: 48; width: parent.width - 66; anchors.verticalCenter: parent.verticalCenter
            color: p.theme.cText; clip: true
            font { family: p.theme.font; pixelSize: 16 }
            focus: p.open
            onTextChanged: if (p.open) { if (!text.trim()) p.view = "all"; p.ask(); }
            Keys.onPressed: e => {
                e.accepted = true;
                let k = Vim.key(e, true), n = p.acts.length;
                if (k === Qt.Key_Escape) p.back_();
                else if (k === Qt.Key_Return || k === Qt.Key_Enter) { if (p.tool > 0 && p.tool < n) p.act(p.acts[p.tool][0]); else p.pick(); }
                else if (k === Qt.Key_Down) { if (p.home) p.climb(false); else p.move(1); }
                else if (k === Qt.Key_Up) { if (p.home) p.climb(true); else p.move(-1); }
                else if (k === Qt.Key_Tab) p.next(1);
                else if (k === Qt.Key_Backtab) p.next(-1);
                else if (p.home && k === Qt.Key_Right) p.move(1);
                else if (p.home && k === Qt.Key_Left) p.move(-1);
                else if (k === Qt.Key_Right && n && cursorPosition === text.length && !e.modifiers) { p.tool = Math.min(n - 1, Math.max(0, p.tool) + 1); Cute.sfx("tick"); }
                else if (k === Qt.Key_Left && p.tool >= 0) { p.tool--; Cute.sfx("tick"); }
                else e.accepted = false;
            }
            Text { visible: !parent.text; text: p.withFile ? "for " + p.withFile.name : p.galaxy === "files" ? "your last files" : "an app, a file, 12 x 8, > command"; width: parent.width; elide: Text.ElideMiddle; color: Qt.alpha(p.theme.cSub, 0.6); font: parent.font }
        }
    }
    Item {                                  // the map
        id: map
        width: parent.width; height: 366
        property real along: 0              // where the rocket is on the path
        readonly property int to: p.home ? p.at : 0
        onToChanged: if (p.home) along = to
        Behavior on along { enabled: p.open; NumberAnimation { id: trip; duration: 300; easing.type: Easing.InOutQuad } }
        property real far: p.home ? 0 : 1   // 0 = the map, 1 = typing: the planets have drifted off
        Behavior on far { enabled: p.open; NumberAnimation { duration: 260; easing.type: Easing.InOutQuad } }
        readonly property real gone: Math.max(far, p.warp)
        readonly property bool flying: trip.running || far > 0 && far < 1

        Repeater {                          // the dotted path; the part behind the rocket is lit
            model: Math.max(0, p.near.length - 1) * 11
            Rectangle {
                required property int index
                readonly property real t: (index + 0.5) / 11
                readonly property var q: p.way(t)
                readonly property bool past: t < map.along
                x: Math.round(q[0] / 4) * 4; y: Math.round(q[1] / 4) * 4; width: 6; height: 6
                color: past ? Cute.butter : Cute.mauve; opacity: (past ? 1 : 0.75) * (1 - map.gone); visible: opacity > 0
            }
        }
        Repeater {
            model: p.near
            Item {
                id: star
                required property var modelData
                required property int index
                readonly property var spot: p.spots[index]
                readonly property bool on: p.home && index === p.at
                property real come: 0
                SequentialAnimation { running: true; PauseAnimation { duration: star.index * 28 } NumberAnimation { target: star; property: "come"; to: 1; duration: 240; easing.type: Easing.OutBack } }
                readonly property bool moon: modelData.kind === "file"
                x: spot[0] + Math.round((spot[0] - map.width / 2) * map.gone * 0.9); y: spot[1] + Math.round((spot[1] - 180) * map.gone * 0.9) + Math.round((1 - come) * 40)
                opacity: Math.min(1, come * 1.4) * (1 - map.gone); visible: opacity > 0
                Item {
                    y: star.on ? [0, -2, -4, -2][p.beat % 4] : [0, 0, -2, -2][(p.beat + star.index) % 4]
                    Planet { id: ball; x: -width / 2; y: -height / 2; size: star.spot[2]; tint: star.moon ? Qt.tint(p.tints[star.index], Qt.alpha("#fff2f6", 0.45)) : p.tints[star.index]; kind: star.moon ? 0 : [2, 1, 0, 3, 2, 1, 0, 3][star.index]; seed: star.index + 3; lit: star.on || tm.containsMouse }
                    Face { hit: star.modelData; ink: star.moon ? "#5a2a5a" : p.theme.cAccent2; s: Math.round(star.spot[2] * (star.modelData.pic ? 0.3 : 0.25)) * 2; x: -s / 2; y: -s / 2 }
                }
                Rectangle { anchors.fill: tag; anchors.margins: -3; anchors.leftMargin: -7; anchors.rightMargin: -7; color: star.on ? Cute.accent : Cute.isLight ? Qt.alpha(Cute.surface0, 0.85) : Qt.alpha(Cute.k("#1c0f26"), 0.6) }
                Text { id: tag; x: Math.round(-width / 2); y: star.spot[2] / 2 + 9; width: Math.min(implicitWidth, 124); elide: star.moon ? Text.ElideMiddle : Text.ElideRight; textFormat: Text.PlainText; text: star.modelData.name; color: star.on ? Cute.crust : p.theme.cText; font { family: p.theme.font; pixelSize: 13 } }
                MouseArea {                 // point: the rocket comes; click: go
                    id: tm
                    property point was: Qt.point(-1, -1)
                    enabled: p.home
                    x: -width / 2; y: -star.spot[2] / 2; width: star.spot[2] + 8; height: star.spot[2] + 28; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onPositionChanged: e => { if (was.x >= 0 && (Math.abs(e.x - was.x) + Math.abs(e.y - was.y) > 1)) { p.moved = true; p.at = star.index; } was = Qt.point(e.x, e.y); }
                    onClicked: { p.at = star.index; p.pick(); }
                }
            }
        }

        Item {                              // typing: the one you are about to open comes close
            id: goal
            readonly property var hit: p.home ? null : p.withFile || p.picked
            readonly property bool paper: !!hit && hit.kind === "file"
            x: 630 + Math.round((1 - map.far) * 260); y: (paper ? 126 : 176) + [0, -2, -4, -2][p.beat % 4]; opacity: map.far; visible: opacity > 0
            Behavior on y { enabled: p.open && !p.home; NumberAnimation { duration: 160; easing.type: Easing.OutQuad } }
            readonly property int sort: hit ? ["app", "window", "file", "job", "web", "sum", "run", "term"].indexOf(hit.kind) : 0
            readonly property var seen: paper && p.peek.p === hit.go ? p.peek : ({})
            readonly property bool pic: !!seen.pic && shot.status === Image.Ready
            readonly property bool words: !pic && !!seen.text
            Planet { x: -width / 2; y: -height / 2; size: goal.pic || goal.words ? 208 : 176; tint: p.tints[Math.max(0, goal.sort)]; kind: [2, 3, 0, 3, 2, 0, 0, 3][Math.max(0, goal.sort)]; seed: goal.sort + 5; lit: true }
            Face { visible: !goal.pic && !goal.words; hit: goal.hit; s: 80; x: -40; y: -40 }
            Item {                              // the file itself, held up in front of the planet
                id: card_
                readonly property real k: Math.min(1, 248 / Math.max(1, shot.implicitWidth), 186 / Math.max(1, shot.implicitHeight))
                readonly property real up: Math.max(1, Math.min(4, 120 / Math.max(1, Math.max(shot.implicitWidth, shot.implicitHeight))))     // tiny pictures: bigger, whole pixels
                width: goal.pic ? Math.max(24, Math.round(shot.implicitWidth * k * Math.floor(up))) : 168; height: goal.pic ? Math.max(24, Math.round(shot.implicitHeight * k * Math.floor(up))) : 164
                x: Math.round(-width / 2); y: Math.round(-height / 2)
                visible: goal.pic || goal.words
                property real pop: visible ? 1 : 0.8
                Behavior on pop { NumberAnimation { duration: 170; easing.type: Easing.OutBack } }
                scale: pop
                PixBox { anchors.fill: parent; anchors.margins: -8; radius: 12; u: 4; color: "#fff6fa"; line: Cute.isLight ? Cute.rim : Cute.crust }
                Image { id: shot; anchors.fill: parent; source: goal.seen.pic ? "file://" + goal.seen.pic.split("/").map(encodeURIComponent).join("/") : ""; sourceSize: Qt.size(496, 372); fillMode: Image.PreserveAspectFit; asynchronous: true; autoTransform: true; smooth: card_.up < 2; visible: goal.pic }
                Text {
                    visible: goal.words; anchors.fill: parent; anchors.margins: 4; clip: true; textFormat: Text.PlainText; wrapMode: Text.Wrap; elide: Text.ElideRight; lineHeight: 1.1
                    text: goal.words ? goal.seen.text : ""; color: "#4a1838"; font { family: Cute.soft; pixelSize: 12 }
                }
            }
        }
        Text {                                  // how big, how old
            visible: goal.paper && !p.withFile; opacity: map.far; x: 480; width: 300; y: 238; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
            text: p.told || (goal.hit ? goal.hit.dir ? (goal.seen.n >= 0 ? goal.seen.n === 1 ? "1 thing inside" : goal.seen.n + " things inside" : "") : goal.hit.facts || "" : ""); color: p.told ? Cute.mint : p.theme.cText; font { family: p.theme.font; pixelSize: 14 }
        }
        Row {                                   // what to do with it
            id: deeds
            visible: goal.paper && !p.withFile; opacity: map.far; x: 630 - width / 2; y: 266; spacing: 8
            Repeater {
                model: deeds.visible ? p.acts : []
                Item {
                    id: deed
                    required property var modelData
                    required property int index
                    readonly property bool on: Math.max(0, p.tool) === index
                    width: 54; height: 62
                    transform: Hop { press: dm.pressed }
                    PixBox { width: 54; height: 42; radius: 10; u: 4; color: deed.on ? p.tints[deed.index] : dm.containsMouse ? Cute.surface1 : Cute.surface0; line: deed.on && p.tool >= 0 ? "#fff6fa" : "transparent" }
                    PixIcon { x: 27 - width / 2; y: 21 - height / 2; icon: deed.modelData[1]; size: 26; color: deed.on ? "#3d1233" : p.theme.cText }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; y: 47; text: deed.modelData[2]; color: p.theme.cText; opacity: deed.on ? 1 : 0.75; font { family: p.theme.font; pixelSize: 11 } }
                    MouseArea { id: dm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { p.act(deed.modelData[0]); input.forceActiveFocus(); } }
                }
            }
        }
        PixBox { visible: map.far > 0; opacity: map.far; width: 470; height: list.height + 24; radius: 16; u: 4; color: Cute.isLight ? Qt.alpha(Cute.surface0, 0.9) : Qt.alpha(Qt.tint(Cute.shade, Qt.alpha("#1f2a5a", 0.4)), 0.85) }
        Text {                                  // nothing in the list
            visible: map.far > 0 && !p.hits.length; x: 20; y: 26; width: 430; horizontalAlignment: Text.AlignHCenter
            text: p.digging || apps_.running ? "digging" + ["", ".", "..", "..."][p.beat % 4] : "nothing out here"; color: p.theme.cSub; font { family: p.theme.font; pixelSize: 15 }
        }
        Flickable {                             // typed: best matches first
            id: list
            visible: !p.home
            x: 10; y: 12; width: 450; height: Math.min(7, Math.max(1, p.hits.length)) * 46
            contentHeight: p.hits.length * 46; clip: true; boundsBehavior: Flickable.StopAtBounds
            Column {
                Repeater {
                    model: p.home ? [] : p.hits
                    Item {
                        id: row
                        required property var modelData
                        required property int index
                        readonly property bool on: index === p.at
                        width: list.width; height: 46
                        PxRect { anchors { fill: parent; topMargin: 2; bottomMargin: 2 } radius: 14; color: row.on ? Qt.alpha(p.theme.cAccent, 0.38) : rm.containsMouse ? Qt.alpha(p.theme.cAccent2, 0.14) : "transparent" }
                        Face { hit: row.modelData; s: 28; x: 12; anchors.verticalCenter: parent.verticalCenter }
                        Column {
                            x: 54; width: parent.width - 100; anchors.verticalCenter: parent.verticalCenter
                            Text { width: parent.width; elide: Text.ElideRight; textFormat: Text.PlainText; text: row.modelData.name; color: p.theme.cText; font { family: p.theme.font; pixelSize: row.modelData.kind === "sum" ? 19 : 15 } }
                            Text { visible: text !== ""; width: parent.width; elide: Text.ElideMiddle; textFormat: Text.PlainText; text: row.modelData.sub; color: Qt.alpha(p.theme.cSub, 0.85); font { family: p.theme.font; pixelSize: 11 } }
                        }
                        PixSprite { visible: row.on; art: "enter"; c: 2; accent: p.theme.cAccent2; anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter } }
                        MouseArea { id: rm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { p.at = row.index; p.pick(); } }
                    }
                }
            }
        }

        PixSprite {                         // someone is already out here
            art: "astro"; c: 3; body: Cute.peach; accent: Cute.accent; alive: p.open; look: p.home ? (p.at < 4 ? -1 : 1) : goal.paper ? 1 : -1; mood: p.off ? "happy" : "awake"
            x: p.home ? 478 : goal.paper ? 476 : 722; y: (p.home ? 22 : goal.paper ? 176 : 296) + [0, 2, 4, 6, 4, 2][p.beat % 6]
            rotation: p.home ? -12 : 10
            Behavior on x { NumberAnimation { duration: 320; easing.type: Easing.InOutQuad } } Behavior on y { NumberAnimation { duration: 320; easing.type: Easing.InOutQuad } }
        }
        Repeater {                          // puffs behind the rocket
            model: 5
            Rectangle {
                required property int index
                readonly property var q: p.way(Math.max(0, Math.min(7, map.along + (map.along < map.to ? -1 : 1) * (index + 1.5) * 0.09)))
                visible: trip.running && p.home; width: index < 2 ? 8 : 4; height: width; x: Math.round(q[0] / 4) * 4; y: Math.round(q[1] / 4) * 4
                color: index < 2 ? Cute.butter : Cute.peach; opacity: 1 - index * 0.17
            }
        }
        Item {                              // the rocket: on the path while flying, parked beside the planet when there
            id: ship
            width: 27; height: 39; visible: !p.off && !blast.running
            readonly property var q: p.way(map.along)
            readonly property real half: map.along % 1
            readonly property real park: (1 - Math.sin(Math.PI * half)) * ((p.spots[Math.floor(map.along)] ?? p.spots[7])[2] * (1 - half) + (p.spots[Math.ceil(map.along)] ?? p.spots[7])[2] * half) / 2
            property real come: p.open ? 1 : 0
            Behavior on come { NumberAnimation { duration: 420; easing.type: Easing.OutCubic } }
            x: Math.round((q[0] + park * 0.72 - 8) * (1 - map.far) + (goal.paper ? 482 : 536) * map.far - (1 - come) * 160)
            y: Math.round((q[1] - park * 0.72 - 30) * (1 - map.far) + (goal.paper ? 8 : 52) * map.far + (1 - come) * 220)
            rotation: trip.running && p.home ? (map.along < map.to ? 1 : -1) * 45 : 0
            PixSprite { art: "rocket"; c: 3; body: Cute.pink; accent: Cute.accent; lamp: p.beat % 2 === 1 }
        }
    }
    Row {                                   // which galaxy, or which kind of thing
        id: kinds
        anchors.horizontalCenter: parent.horizontalCenter; spacing: 10
        opacity: p.withFile || input.text.trim()[0] === ">" ? 0 : 1
        Repeater {
            model: p.views
            Item {
                id: kind_
                required property var modelData
                required property int index
                readonly property bool on: modelData[0] === (p.home ? p.galaxy : p.view)
                width: kt.implicitWidth + 50; height: 34
                transform: Hop { press: km.pressed }
                PixBox { anchors.fill: parent; radius: 12; u: 4; color: kind_.on ? p.tints[kind_.index] : km.containsMouse ? Cute.surface1 : Cute.surface0 }
                PixIcon { x: 12; anchors.verticalCenter: parent.verticalCenter; icon: kind_.modelData[1]; size: 20; color: kt.color }
                Text { id: kt; x: 38; anchors.verticalCenter: parent.verticalCenter; text: kind_.modelData[2]; color: kind_.on ? "#3d1233" : p.theme.cText; font { family: p.theme.font; pixelSize: 14 } }
                MouseArea { id: km; anchors.fill: parent; enabled: kinds.opacity > 0; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { if (!kind_.on) { if (p.home) p.swap(); else p.setView(kind_.modelData[0]); } input.forceActiveFocus(); } }
            }
        }
    }

    // ---- the sky
    back: [
        Canvas {
            id: sky
            anchors.fill: parent
            renderStrategy: Canvas.Immediate
            readonly property bool lit: Cute.isLight
            onLitChanged: requestPaint()
            readonly property color tinted: Cute.base; onTintedChanged: requestPaint()
            onPaint: {
                let g = getContext("2d"), W = width, H = height, r0 = 77, rnd = () => (r0 = (r0 * 1103 + 377) % 2833) / 2833;
                g.clearRect(0, 0, W, H);
                let tone = Cute.isLight ? [Cute.k("#fdbcd3"), Cute.k("#fec6da"), Cute.k("#ffd0df"), Cute.k("#ffd9e5"), Cute.k("#ffe2eb"), Cute.k("#ffeaf0")] : [0, 1, 2, 3, 4, 5].map(i => String(Qt.tint(Qt.tint(Cute.shade, Qt.alpha("#1f2a5a", 0.55)), Qt.alpha(Qt.tint(Cute.base, Qt.alpha("#5a4a9a", 0.35)), i / 5)))), band = H / tone.length;       // pastel dawn sky in light mode
                for (let i = 0; i < tone.length; i++) {
                    g.fillStyle = tone[i]; g.fillRect(0, Math.floor(i * band / 4) * 4, W, H);
                    if (i) for (let k = 0; k < 2; k++) for (let x = k * 4; x < W; x += 8 + k * 8) g.fillRect(x, Math.floor(i * band / 4) * 4 - 4 - k * 4, 4, 4);       // dithered edges
                }
                for (let c = 0; c < 3; c++) {       // dust clouds
                    let X = [150, 610, 400][c], Y = [150, 330, 440][c]; g.fillStyle = ["rgba(255,143,177,0.07)", "rgba(163,230,218,0.06)", "rgba(220,189,255,0.07)"][c];
                    for (let i = 0; i < 9; i++) { let w = 60 + rnd() * 120, x = X + (rnd() - 0.5) * 220, y = Y + (rnd() - 0.5) * 90; g.fillRect(Math.round((x - w / 2) / 4) * 4, Math.round(y / 4) * 4, Math.round(w / 4) * 4, 12); }
                }
                for (let i = 0; i < 90; i++) { let z = i % 7 === 0 ? 3 : 2; g.fillStyle = [Cute.k("#fff2f6"), Cute.k("#ffc8e6"), "#dcbdff", "#a3e6da"][i % 4]; g.globalAlpha = 0.25 + rnd() * 0.5; g.fillRect(Math.round(rnd() * W / 2) * 2, Math.round(rnd() * H / 2) * 2, z, z); }
                g.globalAlpha = 1;
                for (let j = 0; j < 6; j++) { let k = Math.round(6 - Math.sqrt(36 - (5.5 - j) * (5.5 - j))) * 4; for (let y of [j * 4, H - 4 - j * 4]) { g.clearRect(0, y, k, 4); g.clearRect(W - k, y, k, 4); } }      // same corners as the card
            }
        },
        Repeater {                          // stars that twinkle
            model: [[60, 130], [250, 108], [356, 300], [468, 140], [560, 420], [640, 170], [772, 300], [180, 470], [420, 470], [30, 330], [700, 480], [330, 24], [520, 34]]
            PixSprite { required property var modelData; required property int index; art: (p.beat + index) % 4 === 0 ? "sparkle" : "dot"; c: 2; accent: [Cute.butter, Cute.pink, Cute.mint][index % 3]; body: accent; x: modelData[0] - width / 2; y: modelData[1] - height / 2; opacity: (p.beat + index) % 4 === 0 ? 0.9 : 0.35 }
        },
        Item {                              // now and then one falls
            readonly property int t: p.beat % 24
            visible: t > 5 && t < 9; x: 560 - (t - 6) * 70; y: 40 + (t - 6) * 34
            Repeater { model: 7; Rectangle { required property int index; x: index * 8; y: -index * 4; width: 6; height: 4; color: Cute.k("#fff2f6"); opacity: 0.8 - index * 0.11 } }
        }
    ]

    Item {                                  // blast-off: out of the card and off the top of the screen, while the app is already starting
        id: rise
        parent: p.contentItem
        property real from: 0
        property real t: 0
        visible: blast.running; z: 10
        y: from - (from + 120) * t * t
        PixSprite { art: "rocket"; c: 3; body: Cute.pink; accent: Cute.accent; lamp: Math.floor(rise.t * 12) % 2 === 1 }
        Repeater { model: 9; Rectangle { required property int index; readonly property int w: index < 3 ? 12 : 8; width: w; height: w; x: 13 - w / 2 + [0, 3, -4, 5, -6, 2, 7, -7, 0][index]; y: 40 + index * 13 * Math.min(1, rise.t * 3); color: index < 2 ? "#fff6fa" : index < 5 ? Cute.butter : Cute.peach; opacity: 1 - index * 0.1 } }
        NumberAnimation { id: blast; target: rise; property: "t"; from: 0; to: 1; duration: 480 }
    }
}
