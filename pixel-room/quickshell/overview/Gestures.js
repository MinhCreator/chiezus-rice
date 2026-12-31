.pragma library
// Trackpad gestures: what each one can do, for the workshop (mouse & keys → gestures) and the shortcut book.
// The doing is in ~/.config/hypr/config/gestures.lua (same names), the choices in ~/.config/cute/gestures.json.
var usual = { "3left": "wsnext", "3right": "wsprev", "3up": "away", "3down": "island", "3tap": "launcher",
              "4left": "next", "4right": "prev", "4up": "louder", "4down": "quieter", far: "normal", speed: "normal" };
// [name, on the button, scene on the little laptop]
var groups = [
    ["desktop", [["wsnext", "next workspace", "slide-"], ["wsprev", "previous workspace", "slide+"], ["wsback", "go back", "slide+"], ["overview", "all workspaces", "grid"], ["island", "island", "island"], ["away", "close / see all", "grid"]]],
    ["open", [["launcher", "apps", "search"], ["calendar", "calendar", "panel"], ["music", "music", "panel"], ["volume", "volume", "panel"], ["network", "wi-fi", "panel"], ["power", "battery", "panel"], ["walls", "wallpapers", "strip"],
        ["clip", "clipboard", "panel"], ["note", "quick note", "note"], ["emoji", "emoji", "panel"], ["files", "files", "window"], ["browser", "browser", "window"], ["terminal", "terminal", "drop"], ["workshop", "settings", "window"]]],
    ["sound & light", [["next", "next song", "song+"], ["prev", "previous song", "song-"], ["play", "play / pause", "song"], ["louder", "louder", "bars+"], ["quieter", "quieter", "bars-"], ["mute", "mute", "bars-"], ["brighter", "brighter", "sun+"], ["darker", "darker", "sun-"]]],
    ["windows & more", [["close", "close window", "close"], ["full", "fullscreen", "grow"], ["big", "big window", "grow"], ["float", "float", "float"], ["shot", "screenshot", "flash"], ["quiet", "quiet mode", "moon"], ["focus", "focus mode", "moon"], ["theme", "light / dark", "theme"], ["lock", "lock", "lock"]]]
];
function find(id) { for (var g = 0; g < groups.length; g++) for (var i = 0; i < groups[g][1].length; i++) if (groups[g][1][i][0] === id) return groups[g][1][i]; return null; }
function now(saved, k) { var v = saved ? saved[k] : undefined; return v === undefined || (v !== "" && k in usual && /\d/.test(k) && !find(v)) ? usual[k] : v; }
function name(id, tap) { var a = find(id); return a ? a[1] : tap ? "middle click" : "nothing"; }
function scene(id) { var a = find(id); return a ? a[2] : "none"; }
// a line for the shortcut book: "← → workspaces, ↓ island, ↑ close / see all"
var pairs = { "wsnext,wsprev": "workspaces", "next,prev": "songs", "louder,quieter": "volume", "brighter,darker": "brightness" };
function book(saved, fingers) {
    var v = function (d) { return now(saved, fingers + d); }, out = [];
    var two = function (a, b, arrows) {
        var p = pairs[v(a) + "," + v(b)] || pairs[v(b) + "," + v(a)];
        if (p) { out.push(arrows.join(" ") + " " + p); return; }
        if (v(a)) out.push(arrows[0] + " " + name(v(a)));
        if (v(b)) out.push(arrows[1] + " " + name(v(b)));
    };
    two("left", "right", ["←", "→"]); two("up", "down", ["↑", "↓"]);
    return out.length ? out.join(", ") : "nothing";
}
