import QtQuick
import Quickshell
import Quickshell.Io
import qs

// A pink paper note taped to the wall under the homework note, leaning with the wall like it: one quest at a time
// (it moves on every few seconds), the next step written out, ticks along the bottom for how far along. Today's Study quests (Obsidian, Study/Quests/*.md). Each line is the next part of
// one quest, with a box to tick (ticks the same line in the vault, ~/.local/bin/quest-card) and a bar of how far along.
// Hover a line to read the part's whole name; click the name side to open the quest in Obsidian.
Art {
    id: r
    patch: !!q
    aw: Room.blue ? 28 : 30; ah: Room.blue ? 35 : 34; ax: Room.blue ? 315 : 64; ay: Room.blue ? 93 : 62          // blue room: over the poster under the calendar
    property var list: []
    property var doneToday: []
    property int hot: -1
    property int at: 0                   // which quest it shows
    readonly property var q: list.length ? list[at % list.length] : null
    onAtChanged: redraw()
    onListChanged: redraw()
    onHotChanged: redraw()
    readonly property var tints: Room.scene === "pink" ? ({ Linux: "#5e1622", Arch: "#2a1650", Neovim: "#4a0a2c" }) : ({ Linux: "#5e1622", Arch: "#1d3550", Neovim: "#173f3c" })        // dark inks, like a pen

    Process {
        id: lister; command: [Quickshell.env("HOME") + "/.local/bin/quest-card", "list"]
        property string last: ""
        stdout: StdioCollector { onStreamFinished: { if (text === lister.last) return; lister.last = text; try { let j = JSON.parse(text); r.list = j.quests.slice(0, 3); r.doneToday = j.today; } catch (e) {} } }
    }
    Process { id: ticker; onExited: lister.running = true }
    function tick(q) { if (ticker.running || !q.next) return; ticker.command = [Quickshell.env("HOME") + "/.local/bin/quest-card", "tick", q.file, String(q.next.line)]; ticker.running = true; }
    Timer { interval: 120000; repeat: true; running: !Sys.covered; triggeredOnStart: true; onTriggered: if (!lister.running) lister.running = true }

    Timer { interval: 6000; repeat: true; running: r.list.length > 1 && !Sys.covered && !Sys.calm && r.hot < 0; onTriggered: r.at = (r.at + 1) % r.list.length }

    readonly property int bx: 2
    readonly property int by: 2
    readonly property int bw: Room.blue ? 24 : 26
    readonly property int bh: 30
    function lines(name, room) {
        let ls = [""];
        for (let wd of fit(name, 999).split(" ")) {
            let cur = ls[ls.length - 1], t = cur ? cur + " " + wd : wd;
            if (wide(t) <= room) ls[ls.length - 1] = t;
            else if (!cur) ls[ls.length - 1] = fit(wd, room);          // one long word: no empty line before it
            else if (ls.length < 3) ls.push(fit(wd, room));
            else { if (wide(ls[2] + "..") <= room) ls[2] += ".."; break; }          // more words: dots if they fit, never half a word
        }
        return ls;
    }
    draw: g => {                                        // pink paper, tape on top, written in pen; lit by the room
        if (!q) return;
        g.wall(bx);
        let paper = "#5f4a54", shade = "#3e2f37", ink = "#1c1214", col = tints[q.quest] || "#3a2a22";
        g.box(bx + 1, by + bh, bw, 1, "#120b10");                                                    // its shadow on the wall
        // the paper gets a little dimmer further down, away from the window's light, like the calendar beside it
        for (let j = 0; j < bh; j++) g.box(bx, by + j, bw, 1, mix(paper, "#2a1e24", Math.max(0, Math.min(1, (ay + by + j - 40) / 60)) * 0.45));
        g.box(bx, by + bh - 1, bw, 1, shade); g.box(bx + bw - 1, by + 1, 1, bh - 1, shade);
        g.box(bx + 9, by - 2, 8, 3, "#3d3b40");                                                       // tape
        g.text(bx + (Room.blue ? 1 : 2), by + 2, fit(({ Linux: "TUX", Neovim: "VIM" })[q.quest] || q.quest, bw - 9), col);                                           // which quest, in its colour
        g.map(bx + bw - 7, by + 2, ["#####", "#...#", "#...#", "#...#", "#####"], hot === 0 ? col : ink);   // a box to tick
        g.box(bx + 2, by + 8, bw - 4, 1, shade);                                                     // a line under it
        let ls = lines(q.next ? q.next.name.replace(/neovim/gi, "vim") : "ALL DONE", bw - 3), gap = ls.length < 3 ? 7 : 6;          // short ones get a bit more air
        ls.forEach((t, i) => g.text(bx + 2, by + 10 + i * gap, t, hot === 1 ? col : ink));
        // little ticks for the steps done, then dots for what's left
        let total = Math.min(q.total, 11);
        for (let i = 0; i < total; i++) g.box(bx + 2 + i * 2, by + bh - 2, 1, 1, i < Math.round(q.done * total / Math.max(1, q.total)) ? col : shade);
        if (list.length > 1) for (let i = 0; i < list.length; i++) g.box(bx + bw - 3 - (list.length - 1 - i) * 2, by + bh - 2, 1, 1, i === at % list.length ? ink : shade);
    }
    MouseArea {                                         // the box: tick it
        x: (r.bx + r.bw - 8) * r.c; y: (r.by + 2) * r.c; width: 7 * r.c; height: 7 * r.c; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
        onEntered: r.hot = 0; onExited: r.hot = -1
        onClicked: if (r.q) r.tick(r.q)
    }
    MouseArea {                                         // the words: open the quest in Obsidian
        x: r.bx * r.c; y: (r.by + 9) * r.c; width: r.bw * r.c; height: 19 * r.c; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
        onEntered: r.hot = 1; onExited: r.hot = -1
        onClicked: if (r.q) Qt.openUrlExternally("obsidian://open?vault=" + encodeURIComponent("Obsidian Vault") + "&file=" + encodeURIComponent("Study/Quests/" + r.q.file.replace(/\.md$/, "")))
    }
    MouseArea {                                         // the dots: next quest
        x: (r.bx + r.bw - 10) * r.c; y: (r.by + r.bh - 5) * r.c; width: 10 * r.c; height: 5 * r.c; cursorShape: Qt.PointingHandCursor
        onClicked: if (r.list.length) r.at = (r.at + 1) % r.list.length
    }
}
