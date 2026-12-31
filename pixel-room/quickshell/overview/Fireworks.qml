// Pixel fireworks: rockets climb, pop into rings and willows, and fade. Draws only while `on`.
import QtQuick

Item {
    id: f
    property bool on: false
    property var shots: []
    readonly property var hues: ["#ff9ac8", "#fff0a8", "#a8f0d4", "#cdb4ff", "#ffc6a0", "#9fc4ff"]
    onOnChanged: if (!on) { shots = []; pic.requestPaint(); }
    clip: true
    Timer {
        running: f.on; repeat: true; interval: 60
        property int n: 0
        onTriggered: {
            let W = pic.width, H = pic.height, l = f.shots.filter(s => s.t < 46);
            for (let s of l) s.t++;
            if (n++ % 8 === 0) l.push({ x: Math.round(W * (0.12 + Math.random() * 0.76)), y: Math.round(H * (0.14 + Math.random() * 0.4)), t: 0, hue: Math.floor(Math.random() * 6), big: 9 + Math.random() * 8, kind: Math.floor(Math.random() * 3) });
            f.shots = l; pic.requestPaint();
        }
    }
    Canvas {
        id: pic
        width: Math.floor(f.width / 4); height: Math.floor(f.height / 4)
        scale: 4; transformOrigin: Item.TopLeft; smooth: false; renderStrategy: Canvas.Immediate
        onPaint: {
            let g = getContext("2d"); g.clearRect(0, 0, width, height);
            for (let s of f.shots) {
                let col = f.hues[s.hue], alt = f.hues[(s.hue + 2) % 6];
                if (s.t < 14) {                                 // going up, with a little tail
                    let y = Math.round(height + (s.y - height) * (1 - Math.pow(1 - s.t / 14, 2)));
                    g.globalAlpha = 1; g.fillStyle = "#ffffff"; g.fillRect(s.x, y, 1, 1);
                    g.fillStyle = col; g.globalAlpha = 0.6; g.fillRect(s.x, y + 1, 1, 2); g.globalAlpha = 0.25; g.fillRect(s.x, y + 3, 1, 3);
                    continue;
                }
                let k = (s.t - 14) / 32, r = s.big * (1 - Math.pow(1 - k, 3)), n = s.kind === 1 ? 12 : 18;
                for (let i = 0; i < n; i++) {
                    let a = i / n * Math.PI * 2, rr = r * (s.kind === 2 && i % 2 ? 0.55 : 1), fall = k * k * (s.kind === 1 ? 11 : 5);
                    for (let j = 0; j < 4; j++) {               // the spark and what it leaves behind
                        let q = rr * (1 - j * 0.16), x = Math.round(s.x + Math.cos(a) * q), y = Math.round(s.y + Math.sin(a) * q + fall * (1 - j * 0.3));
                        g.globalAlpha = (k < 0.55 ? 1 : (1 - k) / 0.45) * (1 - j * 0.28) * (k > 0.65 && (i + s.t) % 2 ? 0.4 : 1);
                        g.fillStyle = j === 0 && k < 0.12 ? "#ffffff" : i % 2 ? col : alt;
                        let z = j === 0 && k < 0.5 ? 2 : 1; g.fillRect(x, y, z, z);
                    }
                }
                if (s.t < 17) { g.globalAlpha = 0.9; g.fillStyle = "#ffffff"; g.fillRect(s.x - 1, s.y, 3, 1); g.fillRect(s.x, s.y - 1, 1, 3); }
            }
            g.globalAlpha = 1;
        }
    }
}
