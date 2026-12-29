.pragma library
// Key names between the shortcut book ("Super Ctrl Alt R", "Super ,"), Hyprland ("SUPER + CTRL + ALT + R", modmask 64 + key "comma")
// and ~/.config/cute/keys.json (old key → new key, "" = off; the same names keybinds.lua uses: "SUPER+CTRL+ALT+R").

var MODS = ["SUPER", "SHIFT", "CTRL", "ALT"];
var toHypr = { ",": "comma", ".": "period", "/": "slash", "slash": "slash", "Enter": "RETURN", "Space": "SPACE", "~": "grave", "Tab": "TAB" };
var toBook = { "COMMA": ",", "PERIOD": ".", "SLASH": "/", "RETURN": "Enter", "SPACE": "Space", "GRAVE": "~", "TAB": "Tab",
               "MINUS": "-", "EQUAL": "=", "BRACKETLEFT": "[", "BRACKETRIGHT": "]", "SEMICOLON": ";", "APOSTROPHE": "'", "BACKSLASH": "\\" };

// "SUPER + ctrl + r" → "SUPER+CTRL+R"
function norm(s) {
    var mods = {}, key = "";
    String(s).split("+").forEach(function (p) {
        p = p.trim(); var u = p.toUpperCase();
        if (MODS.indexOf(u) >= 0) mods[u] = true; else if (p) key = u;
    });
    return MODS.filter(function (m) { return mods[m]; }).concat([key]).join("+");
}
// a book key ("Super Ctrl Alt R") → "SUPER+CTRL+ALT+R", or "" when it isn't one plain key (arrows, 1–0, wheel...)
function fromBook(s) {
    var w = String(s).split(" "), mods = [], key = "";
    for (var i = 0; i < w.length; i++) {
        var u = w[i].toUpperCase();
        if (MODS.indexOf(u) >= 0) mods.push(u);
        else if (key) return "";
        else key = w[i];
    }
    if (!key || !mods.length) return "";
    if (toHypr[key]) key = toHypr[key];
    else if (!/^([A-Za-z0-9]|F[0-9]{1,2})$/.test(key)) return "";
    return norm(mods.concat([key]).join("+"));
}
// "SUPER+ALT+COMMA" → "Super Alt ,"
function toBookKeys(c) {
    return norm(c).split("+").map(function (p, i, a) {
        if (i < a.length - 1) return p.charAt(0) + p.slice(1).toLowerCase();
        return toBook[p] || (p.length === 1 ? p : p.charAt(0) + p.slice(1).toLowerCase());
    }).join(" ");
}
// a Hyprland bind (hyprctl binds -j) → "SUPER+R"
function fromBind(b) {
    var m = b.modmask, mods = [];
    if (m & 64) mods.push("SUPER"); if (m & 1) mods.push("SHIFT"); if (m & 4) mods.push("CTRL"); if (m & 8) mods.push("ALT");
    return norm(mods.concat([b.key]).join("+"));
}
// what a book row shows once ur own keys are in: the new key, or "(off)"
function shown(bookKeys, remap) {
    var c = fromBook(bookKeys);
    if (!c || !(c in remap)) return bookKeys;
    return remap[c] === "" ? "off" : toBookKeys(remap[c]);
}
// a pressed key (Qt key code + text) → the name Hyprland wants, or ""
function fromQt(key, text) {
    if (key >= 0x41 && key <= 0x5a) return String.fromCharCode(key);          // A-Z
    if (key >= 0x30 && key <= 0x39) return String.fromCharCode(key);          // 0-9
    if (key >= 0x01000030 && key <= 0x0100003b) return "F" + (key - 0x01000030 + 1);   // F1-F12
    var t = { 0x2c: "comma", 0x2e: "period", 0x2f: "slash", 0x01000004: "RETURN", 0x01000005: "RETURN", 0x20: "SPACE", 0x01000001: "TAB",
              0x60: "grave", 0x7e: "grave", 0x2d: "minus", 0x3d: "equal", 0x5b: "bracketleft", 0x5d: "bracketright", 0x3b: "semicolon",
              0x27: "apostrophe", 0x5c: "backslash" };
    return t[key] || "";
}
