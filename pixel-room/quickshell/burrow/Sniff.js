.pragma library
// How a name fits what's typed: any word order, accents don't matter, "pdf invoice" and "today" work too.
// The same words as the launcher's finder.py (which does the deep search).
var photo = "png jpg jpeg webp gif svg bmp avif heic tif tiff cr2 cr3 nef arw dng psd", film = "mp4 mkv webm mov avi m4v";
var kinds = {};
[["pdf pdfs", "pdf"], ["photo photos picture pictures image images pic pics foto gambar", photo], ["video videos movie film", film],
 ["song songs audio lagu", "mp3 wav flac ogg m4a opus"], ["doc docs word document documents dokumen", "doc docx odt rtf"], ["slides slide ppt powerpoint presentation presentasi", "ppt pptx odp"],
 ["sheet sheets excel spreadsheet", "xls xlsx ods csv"], ["zip archive", "zip 7z rar tar gz xz zst"], ["notes markdown", "md txt"], ["folder folders directory", "/"]]
    .forEach(function (k) { k[0].split(" ").forEach(function (w) { kinds[w] = k[1].split(" "); }); });
var days = { today: 0, yesterday: 1, kemarin: 1, recent: 6, week: 6 };

function fold(s) { return s.toLowerCase().normalize("NFKD").replace(/[\u0300-\u036f]/g, ""); }
function parse(q) {
    var w = fold(q).split(/\s+/).filter(function (x) { return x; });
    if (!w.length) return null;
    var k = w.filter(function (x) { return kinds[x]; }), d = w.filter(function (x) { return days[x] !== undefined; });
    var t = new Date(), ways = [{ words: w }];
    if (k.length || d.length) {
        var from = 0, to = Infinity;
        if (d.length) {
            from = new Date(t.getFullYear(), t.getMonth(), t.getDate() - days[d[0]]).getTime();
            if (days[d[0]] === 1) to = new Date(t.getFullYear(), t.getMonth(), t.getDate()).getTime();
        }
        ways.push({ words: w.filter(function (x) { return !kinds[x] && days[x] === undefined && !(d.length && x === "this"); }),
                    only: k.length ? [].concat.apply([], k.map(function (x) { return kinds[x]; })) : null, day: d.length > 0, from: from, to: to });
    }
    return ways;
}
function fits(ways, name, dir, mod) {
    if (!ways) return true;
    var n = fold(name), e = dir ? "/" : n.indexOf(".") >= 0 ? n.split(".").pop() : "";
    return ways.some(function (v) {
        if (v.only && v.only.indexOf(e) < 0) return false;
        if (v.day && (dir || mod < v.from || mod >= v.to)) return false;
        return v.words.every(function (w) { return n.indexOf(w) >= 0; });
    });
}
// for the jump box: how well a folder fits (0 = no). Its own name counts most, the folders above it can help
function rank(q, path, home) {
    var w = fold(q).split(/\s+/).filter(function (x) { return x; }), p = fold(path.indexOf(home) === 0 ? path.slice(home.length) : path), n = p.split("/").pop() || "home", s = 0, hit = false;
    if (path === home) n = "home";
    var bits = n.split(/[\s\-_.()\[\],&]+/);
    for (var i = 0; i < w.length; i++) {
        var x = w[i], c = 0;
        if (n === x) c = 60;
        else if (n.indexOf(x) === 0) c = 45;
        else if (bits.some(function (b) { return b.indexOf(x) === 0; })) c = 34;
        else if (n.indexOf(x) >= 0) c = 20;
        else if (x.length > 1 && bits.map(function (b) { return b[0] || ""; }).join("").indexOf(x) === 0) c = 24;      // "gd" for Graphic Design
        if (c) hit = true;
        else if (p.indexOf(x) >= 0) c = 5;
        else if (x.length > 1 && inOrder(x, n)) { c = 8; hit = true; }                                                 // "dwn" for Downloads
        else return 0;
        s += c;
    }
    return hit ? s / w.length : 0;
}
function inOrder(x, n) { if (x[0] !== n[0]) return false; for (var i = 0, j = 0; j < n.length && i < x.length; j++) if (n[j] === x[i]) i++; return i === x.length; }
