.pragma library
// How my lock screen looks: every choice, what it starts as, and what's allowed. Picked in super + , → lock screen, kept in ~/.config/cute/lock.json.
// clean() turns anything (a broken file too) into a complete, safe look: a bad choice can never stop the screen from locking.

var colours = ["cream", "pink", "rose", "lilac", "peach", "butter", "mint", "sky", "milk"];
function tint(name, C) {       // C = Cute
    return String({ pink: C.pink, rose: C.accent, lilac: C.mauve, peach: C.peach, butter: C.butter, mint: "#a3e6da", sky: "#a9d8ff", milk: "#fff6fa" }[name] || "#fff6c0");
}

var spec = {                   // a list = one of these (the first is how it starts); [lowest, start, highest] with n: a number; w: words, at most this long
    pic: { w: 400 },           // the picture or video ("" = the kirby room)
    dim: { n: [0, 0, 60] }, falls: ["none", "snow", "petals", "leaves", "stars", "hearts", "rain", "bubbles", "fireflies"],
    clock: [true, false], clockStyle: ["outline", "shadow", "cards", "neon"], clockSize: [1, 1.5, 2, 3], clockColour: colours, clockDate: [true, false], clock24: [true, false],
    clockX: { n: [20, 126, 380] }, clockY: { n: [10, 68, 215] },
    who: ["bunny", "cat", "puppy", "ham", "chick", "frog", "axo", "piggy", "owl", "octo", "ghost", "dragon", "nobody"],
    wear: ["nothing", "nightcap", "crown", "party", "santa", "witch", "chef", "bow", "flower", "sprout"],
    whoColour: ["pink"].concat(colours.filter(c => c !== "pink")), whoSize: [1, 1.5, 2], whoX: { n: [30, 200, 370] },
    box: ["pink"].concat(colours.filter(c => c !== "pink")), paper: ["dark", "milk", "glass"], place: ["bottom", "middle", "top"],
    letters: ["heart", "flower", "sparkle", "moon", "coin", "note", "secret"],
    name: { w: 18 }, hi: { w: 38 }, no: { w: 38 }, yay: { w: 38 },
    tv: [true, false], tv1: { w: 7 }, tv2: { w: 7 }, tv3: { w: 7 },
    song: [true, false], enter: ["melt", "curtain", "blocks", "iris", "fade"]
};
function usual(k) { let s = spec[k]; return Array.isArray(s) ? s[0] : s.n ? s.n[1] : ""; }
function clean(j) {
    let o = {}; if (!j || typeof j !== "object") j = {};
    for (let k in spec) {
        let s = spec[k], v = j[k];
        if (Array.isArray(s)) o[k] = s.indexOf(v) >= 0 ? v : s[0];
        else if (s.n) o[k] = typeof v === "number" && isFinite(v) ? Math.max(s.n[0], Math.min(s.n[2], v)) : s.n[1];
        else o[k] = typeof v === "string" ? v.replace(/[\u0000-\u001f\u007f]/g, " ").slice(0, s.w) : "";
    }
    return o;
}
function read(text) { try { return clean(JSON.parse(text)); } catch (e) { return clean({}); } }
function changes(o) { let r = {}; o = clean(o); for (let k in spec) if (o[k] !== usual(k)) r[k] = o[k]; return r; }     // only what's different gets saved
function isKirby(path) { return /(^|\/)kirby[^\/]*\.mp4$/i.test(String(path)); }                                       // the room with the star window and the TV

// where a hat sits (middle, row) and how many rows of each friend show above the box
var friends = {
    bunny: { hat: [10, 1], peek: 11 }, cat: { hat: [10, 3], peek: 10 }, puppy: { hat: [9, 1], peek: 11 }, ham: { hat: [8, 2], peek: 11 }, chick: { hat: [8, 1], peek: 8 }, frog: { hat: [10, 3], peek: 9 },
    axo: { hat: [9, 1], peek: 9 }, piggy: { hat: [9, 3], peek: 10 }, owl: { hat: [8, 3], peek: 9 }, octo: { hat: [7, 1], peek: 8 }, ghost: { hat: [10, 1], peek: 11 }, dragon: { hat: [9, 4], peek: 11 }
};
var hatInk = { o: "#36202a", w: "#fff6fa", r: "#ff6f91", y: "#ffe08a", b: "#8fd0ff", p: "#ff9ec4", v: "#a98be0", d: "#7a5fb8", g: "#8fd48a", k: "#5f9e6a", s: "#e3d3e6" };
var hats = {
    nightcap: ["........ooo.", "......oobbbo", "....oobbbbow", "...obbwbboww", "..obbbbbbo..", ".obbwbbwbbo.", "owwwwwwwwwwo", "owwwwwwwwwwo", ".oooooooooo."],
    crown: ["o...oo...o", "yo.oyyo.oy", "yyoyyyyoyy", "yyyyyyyyyy", "yryybbyyry", "oooooooooo"],
    party: ["....ww....", "...wwww...", "....pp....", "...pypp...", "...pppp...", "..ppppyp..", "..pyppppp.", ".pppppyppp", ".oooooooo."],
    santa: ["......ooo...", "....oorrro..", "...orrrrroo.", "..orrrrrroww", ".orrrrrrroww", ".orrrrrrro..", "owwwwwwwwwo.", "owwwwwwwwwo.", ".ooooooooo.."],
    witch: [".......oo...", ".....oovvo..", "....ovvvo...", "....ovvvvo..", "...ovvvvvo..", "...oyyyyyo..", "ooovvvvvvooo", "ovvvvvvvvvvo", ".oooooooooo."],
    chef: ["..ooo.ooo..", ".owwwowwwo.", "owwwwwwwwwo", "owwwwwwwwwo", ".owwwwwwwo.", "..owswswo..", "..owswswo..", "..ooooooo.."],
    bow: ["oo.......oo", "orroo.oorro", "orrrororrro", "orrrororrro", "orroo.oorro", "oo.......oo"],
    flower: ["..ppp..", "..ppp..", "pppyppp", "ppyyypp", "pppyppp", "..ppp..", "..ppp.."],
    sprout: ["ogg...ggo", "ogggogggo", ".oggkggo.", "..ookoo..", "....k....", "....k...."]
};

var font = {
        " ": ["..", "..", "..", "..", ".."], ".": [".", ".", ".", ".", "#"], "%": ["#.#", "..#", ".#.", "#..", "#.#"], "°": ["##", "##", "..", "..", ".."], "-": ["...", "...", "###", "...", "..."],
        "↓": [".#.", ".#.", ".#.", "###", ".#."], "↑": [".#.", "###", ".#.", ".#.", ".#."],
        ":": [".", "#", ".", "#", "."], "!": ["#", "#", "#", ".", "#"],
        "0": ["###", "#.#", "#.#", "#.#", "###"], "1": ["##.", ".#.", ".#.", ".#.", "###"], "2": ["###", "..#", "###", "#..", "###"], "3": ["###", "..#", ".##", "..#", "###"], "4": ["#.#", "#.#", "###", "..#", "..#"],
        "5": ["###", "#..", "###", "..#", "###"], "6": ["###", "#..", "###", "#.#", "###"], "7": ["###", "..#", "..#", ".#.", ".#."], "8": ["###", "#.#", "###", "#.#", "###"], "9": ["###", "#.#", "###", "..#", "###"],
        A: [".#.", "#.#", "###", "#.#", "#.#"], B: ["##.", "#.#", "##.", "#.#", "##."], C: ["###", "#..", "#..", "#..", "###"], D: ["##.", "#.#", "#.#", "#.#", "##."], E: ["###", "#..", "##.", "#..", "###"], F: ["###", "#..", "##.", "#..", "#.."],
        G: ["###", "#..", "#.#", "#.#", "###"], H: ["#.#", "#.#", "###", "#.#", "#.#"], I: ["###", ".#.", ".#.", ".#.", "###"], J: ["..#", "..#", "..#", "#.#", "###"], K: ["#.#", "#.#", "##.", "#.#", "#.#"], L: ["#..", "#..", "#..", "#..", "###"],
        M: ["#...#", "##.##", "#.#.#", "#...#", "#...#"], N: ["#..#", "##.#", "#.##", "#..#", "#..#"], O: ["###", "#.#", "#.#", "#.#", "###"], P: ["###", "#.#", "###", "#..", "#.."], R: ["##.", "#.#", "##.", "#.#", "#.#"],
        S: ["###", "#..", "###", "..#", "###"], T: ["###", ".#.", ".#.", ".#.", ".#."], U: ["#.#", "#.#", "#.#", "#.#", "###"], V: ["#.#", "#.#", "#.#", "#.#", ".#."], W: ["#...#", "#...#", "#.#.#", "##.##", "#...#"], Y: ["#.#", "#.#", ".#.", ".#.", ".#."],
        X: ["#.#", "#.#", ".#.", "#.#", "#.#"], Z: ["###", "..#", ".#.", "#..", "###"], Q: ["###", "#.#", "#.#", "###", "..#"], "?": ["###", "..#", ".#.", "...", ".#."]
};
