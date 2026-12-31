import QtQuick
import qs

// The black screen under the desk shows how the laptop is doing. CPU and GPU take turns between load and temperature.
Art {
    id: r
    aw: Room.blue ? 34 : 51; ah: Room.blue ? 21 : 27; ax: Room.blue ? 259 : 143; ay: Room.blue ? 114 : 183          // blue room: the main monitor
    click: Room.blue ? (() => Sys.panel("system")) : null
    property int page: 0                // blue room: load, then how warm, then memory and disk
    Timer { interval: 4000; running: Room.blue && !Sys.covered; repeat: true; onTriggered: { r.page = (r.page + 1) % 3; r.redraw(); } }
    property bool temps: false
    Timer { interval: 4000; running: !Sys.covered; repeat: true; onTriggered: { r.temps = !r.temps; r.redraw(); } }
    Connections { target: Sys; function onCpuChanged() { r.redraw(); } function onMemChanged() { r.redraw(); } }
    function pc(v) { return String(Math.round(v * 100)).padStart(2, "0") + "%"; }
    glow: g => {
        if (Room.blue) {                                // the monitor: only its own screen pixels (read off the picture, row by row). Words and bars go on a flat plate, and the plate is tilted onto the screen
            let scr = { 1: [0, 15], 2: [0, 28], 3: [0, 28], 4: [0, 28], 5: [2, 29], 6: [2, 29], 7: [2, 29], 8: [3, 29], 9: [3, 29], 10: [3, 29],
                        11: [3, 30], 12: [3, 30], 13: [3, 30], 14: [4, 30], 15: [4, 30], 16: [4, 30], 17: [10, 31], 18: [19, 31], 19: [27, 31] };
            let hot = t => t >= 85, pcs = v => v >= 0.995 ? "100" : Math.round(v * 100) + "%";
            for (let y in scr) g.box(scr[y][0], +y, scr[y][1] - scr[y][0] + 1, 1, "#184cae");
            let sh = sheet(29, 17);
            sh.box(0, 0, 29, 1, "#12408f"); sh.box(26, 0, 1, 1, "#ff9ac8"); sh.box(24, 0, 1, 1, "#8eddff");
            let rows = page === 0 ? [["CPU", Sys.cpu, pcs(Sys.cpu), "#ff9ac8"], ["GPU", Sys.gpu, pcs(Sys.gpu), "#8eddff"]]
                     : page === 1 ? [["CPU", Math.min(1, Sys.cpuTemp / 100), Math.round(Sys.cpuTemp) + "°", hot(Sys.cpuTemp) ? "#ff5a6a" : "#ff9ac8"], ["GPU", Math.min(1, Sys.gpuTemp / 100), Math.round(Sys.gpuTemp) + "°", hot(Sys.gpuTemp) ? "#ff5a6a" : "#8eddff"]]
                     : [["RAM", Sys.mem, pcs(Sys.mem), "#c9b8ff"], ["SSD", Sys.disk, pcs(Sys.disk), "#cbefff"]];
            rows.forEach((q, i) => {
                let y = 2 + i * 7, n = Math.max(q[1] > 0.01 ? 1 : 0, Math.round(25 * Math.min(1, q[1])));
                sh.text(2, y, q[0], "#cbefff"); sh.text(27 - wide(q[2]), y, q[2], q[3]);
                sh.box(2, y + 6, 25, 1, "#2d62c4"); sh.box(2, y + 6, n, 1, q[3]);
            });
            lay(g, quad([0, 1], [29, 2.2], [32, 20], [4, 17]), sh, 4);
            return;
        }
        let hot = t => t >= 85;
        let rows = [["CPU", Sys.cpu, temps ? Math.round(Sys.cpuTemp) + "°" : pc(Sys.cpu), hot(Sys.cpuTemp) ? "#d8484e" : "#b2606f"],
                    ["GPU", Sys.gpu, temps ? Math.round(Sys.gpuTemp) + "°" : pc(Sys.gpu), hot(Sys.gpuTemp) ? "#d8484e" : "#4f9391"],
                    ["RAM", Sys.mem, Sys.memUsedGb.toFixed(1) + "G", "#7a69ab"], ["SSD", Sys.disk, Math.round(Sys.diskUsedGb) + "G", "#a3875c"]];
        rows.forEach((q, i) => {
            q[3] = lit(q[3]);
            let y = i * 7, n = Math.max(q[1] > 0.01 ? 1 : 0, Math.round(q[1] * 6));
            g.text(0, y, q[0], day || lively ? mix("#3d3358", q[3], 0.75) : mix("#000000", q[3], 0.62));
            for (let k = 0; k < 6; k++) g.box(15 + k * 3, y + 1, 2, 3, k < n ? q[3] : day || lively ? "#2a2542" : "#141317");
            g.text(51 - wide(q[2]), y, q[2], q[3]);
        });
    }
}
