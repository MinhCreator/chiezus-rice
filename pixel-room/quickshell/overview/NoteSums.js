.pragma library
.import "CalculatorEngine.js" as Engine
// Sums inside notes (Fridge.qml): type "25000 + 12000 =" and the answer appears; "total =" adds up the lines above.
// Numbers may be written 25000, 25.000, 25,000, 25 000 or 2,5; the answer comes back in the same style.
function num(t) {
    var s = t.replace(/[.,\s]+$/, ""), sep = "";
    if (/^\d{1,3}( \d{3})+$/.test(s)) { sep = " "; s = s.replace(/ /g, ""); }
    else if (/^\d{1,3}(\.\d{3})+(,\d+)?$/.test(s)) { sep = "."; s = s.replace(/\./g, "").replace(",", "."); }
    else if (/^\d{1,3}(,\d{3})+(\.\d+)?$/.test(s)) { sep = ","; s = s.replace(/,/g, ""); }
    else s = s.replace(",", ".");
    return { v: s, sep: sep };
}
var NUM = /\d{1,3}(?: \d{3})+(?!\d)|\d[\d.,]*/g;
function write(v, sep) {
    var s = Engine.toPlain(Engine.format(v)); if (/e/i.test(s) || !sep) return s;
    var p = s.split("."); p[0] = p[0].replace(/\B(?=(\d{3})+(?!\d))/g, sep); return p.join(sep === "." ? "," : ".");
}
// before: the whole text up to the cursor. "" = nothing to add up
function answer(before) {
    var lines = before.split("\n"), line = lines.pop(), sep = "", m;
    if (/^\s*(?:[-*+]\s+(?:\[.\]\s*)?)?(total|sum|jumlah)\s*:?\s*$/i.test(line)) {
        var all = 0, n = 0;
        for (var i = lines.length - 1; i >= 0 && lines[i].trim(); i--) {
            m = lines[i].replace(/^\s*[-*+]\s+(\[.\]\s*)?/, "").match(NUM); if (!m) continue;
            var k = num(m[m.length - 1]); sep = sep || k.sep; all += Number(k.v); n++;
        }
        return n ? write(all, sep) : "";
    }
    m = line.match(/(?:^|[^\w.,])([(\-−]*\s*\d(?:[\d.,\s+\-−*\/×÷^%()]|x(?=\s*[\d(]))*)$/); if (!m) return "";
    var e = m[1].replace(NUM, function (t) { var k = num(t); sep = sep || k.sep; return k.v; }).replace(/x/g, "×").replace(/\*/g, "×").replace(/\//g, "÷").replace(/-/g, "−").replace(/\s+/g, "");
    e = e.replace(/^−(?=\d+$)/, ""); if (!Engine.hasOperation(e)) return "";
    try { return write(Engine.evaluate(Engine.closeParens(Engine.trimTrailing(e)), "deg"), sep); } catch (x) { return ""; }
}
