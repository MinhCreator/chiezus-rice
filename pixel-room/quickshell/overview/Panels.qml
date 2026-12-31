pragma Singleton
import QtQuick
import Quickshell

// Which of my panels is open. One at a time; each is created when opened and destroyed after its fade-out.
Singleton {
    id: root
    readonly property var names: ["music", "volume", "network", "calendar", "system"]
    property string current: ""
    property string info: ""            // size of the open one, for `panel status`
    property var fading: []             // closed, but still fading out
    property var radios: [true, true]   // Wi-Fi and Bluetooth before airplane mode
    property string _was: ""
    // New Year: hats on Dec 31 and Jan 1, fireworks from midnight till 5. `force` is for trying things: ipc call panel tryit KEY VALUE
    property var force: ({})
    function test(k, v) { let f = Object.assign({}, force); if (v === "") delete f[k]; else f[k] = v; force = f; }
    function party(d) { return force.party !== undefined ? force.party === "1" : d.getMonth() === 11 && d.getDate() === 31 || d.getMonth() === 0 && d.getDate() === 1; }
    function boom(d) { return force.boom !== undefined ? force.boom === "1" : d.getMonth() === 0 && d.getDate() === 1 && d.getHours() < 5; }

    onCurrentChanged: {
        if (_was && _was !== current) fading = fading.filter(x => x !== _was).concat([_was]);
        if (current) fading = fading.filter(x => x !== current);
        _was = current;
    }
    function alive(name) { return current === name || fading.indexOf(name) >= 0; }
    function gone(name) { fading = fading.filter(x => x !== name); }
    function open(name) {
        if (names.indexOf(name) < 0) return;
        current = name;
        Cute.sfx("open");
    }
    function step(by) { if (current) open(names[(names.indexOf(current) + by + names.length) % names.length]); }     // Tab / Shift+Tab
    function toggle(name) { if (current === name) current = ""; else open(name); }
}
