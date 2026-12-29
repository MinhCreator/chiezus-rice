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
    aw: 30; ah: 34; ax: 64; ay: 62
    property var list: []
    property var doneToday: []
    property int hot: -1
    property int at: 0                   // which quest it shows
    readonly property var q: list.length ? list[at % list.length] : null
    onAtChanged: redraw()
    onListChanged: redraw()
    onHotChanged: redraw()
    readonly property var tints: ({ Linux: "#5e1622", Arch: "#1d3550", Neovim: "#173f3c" })        // dark inks, like a pen

    Process {
        id: lister; command: [Quickshell.env("HOME") + "/.local/bin/quest-card", "list"]
        property string last: ""
        stdout: StdioCollector { onStreamFinished: { if (text === lister.last) return; lister.last = text; try { let j = JSON.parse(text); r.list = j.quests.slice(0, 3); r.doneToday = j.today; } catch (e) {} } }
    }
    Process { id: ticker; onExited: lister.running = true }
    function tick(q) { if (ticker.running || !q.next) return; ticker.command = [Quickshell.env("HOME") + "/.local/bin/quest-card", "tick", q.file, String(q.next.line)]; ticker.running = true; }
    Timer { interval: 120000; repeat: true; running: !Sys.covered; triggeredOnStart: true; onTriggered: if (!lister.running) lister.running = true }

    Timer { interval: 6000; repeat: true; running: r.list.length > 1 && !Sys.covered && r.hot < 0; onTriggered: r.at = (r.at + 1) % r.list.length }

    readonly property int bx: 2
    readonly property int by: 2
    readonly property int bw: 26
    readonly property int bh: 30
    function lines(name, room) {
        let ls = [""];
        for (let wd of fit(name, 999).split(" ")) {
            let cur = ls[ls.length - 1], t = cur ? cur + " " + wd : wd;
            if (wide(t) <= room) ls[ls.length - 1] = t;
            else if (ls.length < 3) ls.push(fit(wd, room));
            else { ls[2] = fit(ls[2], room - 4) + ".."; break; }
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
        g.text(bx + 2, by + 3, fit(q.quest, bw - 10), col);                                           // which quest, in its colour
        g.box(bx + bw - 7, by + 3, 5, 5, hot === 0 ? col : ink); g.box(bx + bw - 6, by + 4, 3, 3, paper);   // a box to tick
        g.box(bx + 2, by + 9, bw - 4, 1, shade);                                                     // a line under it
        lines(q.next ? q.next.name : "ALL DONE", bw - 4).forEach((t, i) => g.text(bx + 2, by + 11 + i * 6, t, hot === 1 ? col : ink));
        // little ticks for the steps done, then dots for what's left
        let total = Math.min(q.total, 11);
        for (let i = 0; i < total; i++) g.box(bx + 2 + i * 2, by + bh - 3, 1, 1, i < Math.round(q.done * total / Math.max(1, q.total)) ? col : shade);
        if (list.length > 1) for (let i = 0; i < list.length; i++) g.box(bx + bw - 3 - (list.length - 1 - i) * 2, by + bh - 3, 1, 1, i === at % list.length ? ink : shade);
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
