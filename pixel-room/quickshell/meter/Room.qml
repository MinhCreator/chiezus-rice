pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The light in the wallpaper room right now: same sun, keyframes and daynight.json as the wallpaper itself
// (~/.config/cute/daynight), so the skins get brighter and darker together with it.
Singleton {
    id: r
    readonly property string dir: Quickshell.env("HOME") + "/.config/cute/"
    property real lat: 0
    property real lon: 0
    // which painted room the wallpaper is (the wallpaper shell writes it, see cute-scene): pink, blue, or "" for any other picture
    property string scene: "pink"
    readonly property bool blue: scene === "blue"
    readonly property bool kit: scene !== "" && scene !== "blue" && scene !== "pink"      // a room you made with cute-room-kit
    // on a new computer that folder isn't there yet, and a file in a missing folder can't be watched: the widgets never noticed a new wallpaper
    readonly property string wallDir: Quickshell.env("HOME") + "/.cache/cute/wallpaper"
    property bool wallReady: false
    Process { running: true; command: ["mkdir", "-p", r.wallDir]; onExited: r.wallReady = true }
    FileView { path: !r.wallReady ? "" : r.wallDir + "/scene_" + (Quickshell.screens.length ? Quickshell.screens[0].name : "eDP-1")
        watchChanges: true; printErrors: false; onFileChanged: reload(); onLoaded: { r.scene = text().trim(); r.update(); } onLoadFailed: if (r.wallReady) r.scene = "pink" }
    property var pinkKeys: []
    property var kitKeys: []
    property var blueKeys: []
    readonly property var keys: blue ? blueKeys : kit && kitKeys.length ? kitKeys : pinkKeys
    onKeysChanged: update()
    // the room's light map, and a tint that turns a widget's own colours into this room's night light
    readonly property string lightPath: r.dir + (blue ? "daynight/scenes/blue/light.png" : "daynight/assets/dn-light.png")
    // light mode in the pink room: the painted morning light (same picture and same fade as the wallpaper)
    readonly property string dayPath: r.dir + "daynight/scenes/pink/day.png"
    property bool lightMode: false
    FileView { path: r.dir + "theme.json"; watchChanges: true; printErrors: false; onFileChanged: reload(); onLoaded: { try { r.lightMode = JSON.parse(text()).theme.mode === "light"; } catch (e) {} } }
    property real bright: lightMode && scene === "pink" && !off && elev > 8 ? 1 : 0
    property real vivid: lightMode && scene === "pink" && !off ? 1 : 0       // light mode glow: brighter + more colour, amounts are in the shader (keep DayNight.qml the same)
    Behavior on vivid { NumberAnimation { duration: 1600; easing.type: Easing.InOutQuad } }
    onLightModeChanged: update()
    Behavior on bright { NumberAnimation { duration: 1600; easing.type: Easing.InOutQuad } }
    property bool off: false
    property var forced: null
    property vector4d intMul: Qt.vector4d(1, 1, 1, 0)
    property vector4d winAdd: Qt.vector4d(0, 0, 0, 0)
    property real monitor: 0
    property real elev: 30             // the sun's height right now (or the forced one), for skins that care about evening

    function sunElev(dt) {
        var rad = Math.PI / 180;
        var d = dt.getTime() / 86400000 - 10957.5;               // days since J2000 (UTC)
        var g = (357.529 + 0.98560028 * d) * rad;
        var q = 280.459 + 0.98564736 * d;
        var Ls = (q + 1.915 * Math.sin(g) + 0.020 * Math.sin(2 * g)) * rad;
        var ob = (23.439 - 0.00000036 * d) * rad;
        var ra = Math.atan2(Math.cos(ob) * Math.sin(Ls), Math.cos(Ls));
        var dec = Math.asin(Math.sin(ob) * Math.sin(Ls));
        var gmst = (18.697374558 + 24.06570982441908 * d) % 24;
        var ha = (gmst * 15 + lon) * rad - ra;
        var la = lat * rad;
        return Math.asin(Math.sin(la) * Math.sin(dec) + Math.cos(la) * Math.cos(dec) * Math.cos(ha)) / rad;
    }
    function hx(s) { return [parseInt(s.substr(1, 2), 16) / 255, parseInt(s.substr(3, 2), 16) / 255, parseInt(s.substr(5, 2), 16) / 255]; }
    function lerp(a, b, f) {
        if (typeof a === "string") { a = hx(a); b = hx(b); }
        if (Array.isArray(a)) return a.map(function (v, i) { return v + (b[i] - v) * f; });
        return a + (b - a) * f;
    }
    function update() {
        if (off || !keys.length) { intMul = Qt.vector4d(1, 1, 1, 0); winAdd = Qt.vector4d(0, 0, 0, 0); monitor = 0; return; }
        let e = Math.max(-90, Math.min(90, lightMode && scene === "pink" ? 2 : forced !== null ? forced : sunElev(new Date())));
        elev = e;
        for (let i = 0; i < keys.length - 1; i++) {
            let a = keys[i], b = keys[i + 1];
            if (e < a.e || e > b.e) continue;
            let f = (e - a.e) / (b.e - a.e); f = f * f * (3 - 2 * f);
            let m = lerp(a.intMul, b.intMul, f), w = lerp(a.winAdd, b.winAdd, f);
            intMul = Qt.vector4d(m[0], m[1], m[2], lerp(a.intDesat, b.intDesat, f));
            winAdd = Qt.vector4d(w[0], w[1], w[2], lerp(a.winAmt, b.winAmt, f));
            monitor = lerp(a.monitor, b.monitor, f);
            break;
        }
    }
    Timer { interval: 60000; repeat: true; running: !Sys.covered; triggeredOnStart: true; onTriggered: r.update() }
    FileView { path: r.dir + "place.json"; printErrors: false; onLoaded: { try { let j = JSON.parse(text()); r.lat = +j.lat; r.lon = +j.lon; } catch (e) {} r.update(); } }
    FileView { path: r.dir + "daynight/dn-keys.json"; watchChanges: true; onFileChanged: reload(); onLoaded: { try { r.pinkKeys = JSON.parse(text()).keys; } catch (e) {} r.update(); } }
    FileView { path: r.dir + "daynight/scenes/kit-keys.json"; watchChanges: true; printErrors: false; onFileChanged: reload(); onLoaded: { try { r.kitKeys = JSON.parse(text()); } catch (e) {} r.update(); } }      // rooms made with cute-room-kit
    FileView { path: r.dir + "daynight/scenes/blue/keys.json"; watchChanges: true; onFileChanged: reload(); onLoaded: { try { r.blueKeys = JSON.parse(text()); } catch (e) {} r.update(); } }
    FileView { path: r.dir + "daynight/daynight.json"; watchChanges: true; onFileChanged: reload(); onLoaded: { try { let j = JSON.parse(text()); r.off = !!j.off; r.forced = typeof j.elev === "number" ? j.elev : null; } catch (e) {} r.update(); } }
}
