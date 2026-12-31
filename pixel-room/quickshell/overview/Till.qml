// Super+K: the piggy's shop. The till does sums (type them, Enter prints the answer on the receipt), and changes money and
// units. The third counter is the piggy bank: type "15000 lunch" (or 15k, 15rb) and it remembers what you spent (piggy.json).
// Settings, history and exchange rates are the same files Serpantinum's calculator uses.
import QtQuick
import Quickshell
import Quickshell.Io
import "CalculatorEngine.js" as Engine
import "ConverterEngine.js" as Conv
import "NoteSums.js" as Sums

Pop {
    id: n
    tool: "calculator"; sign: Cute.crust
    title: bank ? "piggy bank" : trade ? "money and units" : "calculator"
    cardWidth: 812; ears: Cute.butter
    readonly property color ink: Cute.k("#3a1f2b")
    readonly property color till: Cute.k("#ff9fbd")
    readonly property string dir: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/cute/quickactions/"
    readonly property string pages: "https://cdn.jsdelivr.net/npm/@fawazahmed0/currency-api@latest/v1 https://latest.currency-api.pages.dev/v1"

    property string expr: ""
    property string err: ""
    property bool done: false           // what stands there is an answer
    property string lastSum: ""
    property var history: []
    property string angle: "deg"
    property var rest: ({})             // the other settings in the file, kept as they are
    property int at: -1                 // line of the receipt picked with the arrows
    property string said: ""
    property string hit: ""
    property int beat: 0
    Timer { running: n.open; repeat: true; interval: 500; onTriggered: n.beat++ }
    Timer { id: let_go; interval: 120; onTriggered: n.hit = "" }
    Timer { id: hush; interval: 1300; onTriggered: n.said = "" }
    readonly property string live: { if (done || !Engine.hasOperation(expr)) return ""; try { return Engine.format(Engine.evaluate(Engine.closeParens(Engine.trimTrailing(expr)), angle)); } catch (e) { return ""; } }

    // money and units
    property bool trade: false

    // the piggy bank
    property bool bank: false
    property string entry: ""
    property var spent: []              // { t: when, a: how much, w: what }
    property var toy: [[0, 25000, "noodles"], [0, 12000, "iced tea"], [1, 48000, "stickers"], [2, 20000, "bus"], [2, 35000, "lunch"], [4, 90000, "a plushie"]].map(x => ({ t: Date.now() - x[0] * 864e5, a: x[1], w: x[2] }))      // showcase mode: make-believe
    readonly property var purse: Showcase.on ? toy : spent
    property int ago: 0                 // weeks back
    property int row: -1
    readonly property var monday: { let d = new Date(); d.setHours(0, 0, 0, 0); d.setDate(d.getDate() - (d.getDay() + 6) % 7 - ago * 7); return d; }
    readonly property var sunday: { let d = new Date(monday); d.setDate(d.getDate() + 7); return d; }
    readonly property var week: purse.filter(x => x.t >= monday.getTime() && x.t < sunday.getTime()).sort((a, b) => b.t - a.t)
    readonly property real weekSum: week.reduce((s, x) => s + x.a, 0)
    readonly property var perDay: { let l = [0, 0, 0, 0, 0, 0, 0]; for (let x of week) l[(new Date(x.t).getDay() + 6) % 7] += x.a; return l; }
    readonly property real dayTop: Math.max(1, ...perDay)
    function flipBank() { bank = !bank; if (bank) trade = false; entry = ""; row = -1; ago = 0; Cute.sfx("tick"); }
    function keepSpent(l) { if (Showcase.on) toy = l; else { spent = l; if (purseOk) purseFile.setText(JSON.stringify(l)); } }
    function feed() {
        let m = entry.match(/^\s*(\d[\d.,]*)\s*(k|rb|ribu|jt|juta)?(?=\s|$)\s*(.*)$/i), what = m ? m[3] : "";
        if (!m) { let q = entry.match(/^\s*(.*\D)\s+(\d[\d.,]*)\s*(k|rb|ribu|jt|juta)?\s*$/i); if (q) { m = [0, q[2], q[3]]; what = q[1]; } }
        let a = m ? Number(Sums.num(m[1]).v) * (/^j/i.test(m[2] || "") ? 1e6 : m[2] ? 1e3 : 1) : 0;
        if (!(a > 0)) { said = entry ? "how much was it?" : "feed me!"; hush.restart(); Cute.sfx("bad"); return; }
        keepSpent(purse.concat([{ t: Date.now(), a: a, w: what.trim().slice(0, 40) }]).slice(-3000)); entry = ""; ago = 0; row = -1; said = "yum, " + pretty(String(a)) + "!"; hush.restart(); gulp.restart(); coin.restart(); oink.go(); Cute.sfx("ok");
    }
    function takeOut() { let x = week[row]; if (!x) return; keepSpent(purse.filter(y => y !== x)); row = Math.min(row, week.length - 1); said = "all right, forgotten"; hush.restart(); Cute.sfx("off"); }
    property bool purseOk: false
    FileView { id: purseFile; path: n.dir + "piggy.json"; blockLoading: true; printErrors: false; onLoaded: { try { let l = JSON.parse(text() || "[]"); if (Array.isArray(l)) { n.spent = l.filter(x => x && x.a > 0 && x.t > 0); n.purseOk = true; } } catch (e) {} } onLoadFailed: error => { if (error === FileViewError.FileNotFound) n.purseOk = true; } }
    property string kind: "currency"
    property var pairs: ({})
    property string amount: "1"
    property bool clean: true           // the next digit starts a new amount
    property var rates: ({})
    property var names: ({})
    property real ratesAt: 0
    property int choosing: 0            // 1 = from, 2 = to
    property string find: ""
    property int sel: 0
    readonly property var pair: { let p = pairs[kind]; return Array.isArray(p) && p.length === 2 ? p : Conv.defaultPair(kind); }
    readonly property real value: { try { return Engine.evaluate(amount || "0", "deg"); } catch (e) { return NaN; } }
    readonly property string result: pretty(Conv.formatValue(Conv.convert(kind, pair[0], pair[1], value, rates), kind))
    readonly property var favs: ["IDR", "USD", "EUR", "JPY", "SGD", "MYR", "GBP", "AUD", "KRW", "CNY", "THB"]
    readonly property var choices: {
        if (!choosing) return [];
        let all = Conv.unitIds(kind, rates), q = find.toLowerCase();
        if (kind !== "currency") return all.filter(u => u.toLowerCase().includes(q));
        if (!q) return favs.filter(f => rates[f]).concat(all.filter(u => !favs.includes(u)));
        return all.filter(u => (u + " " + (names[u] || "")).toLowerCase().includes(q)).sort((a, b) => ((b.toLowerCase() === q) - (a.toLowerCase() === q)) || favs.includes(b) - favs.includes(a) || (b.toLowerCase().startsWith(q) - a.toLowerCase().startsWith(q)));
    }
    onChoicesChanged: sel = 0
    function pretty(s) { let p = String(s).split("."); if (/E/.test(s) || !/^−?\d+$/.test(p[0])) return s; p[0] = p[0].replace(/\B(?=(\d{3})+(?!\d))/g, " "); return p.join("."); }

    function show() { err = ""; said = ""; at = -1; choosing = 0; clean = true; open = true; keys.forceActiveFocus(); if (trade) fresh(); }
    onOpenChanged: if (!open) keep_.flush()
    onTradeChanged: if (open && trade) fresh()
    function flip() { bank = false; trade = !trade; choosing = 0; clean = true; keep_.restart(); Cute.sfx("tick"); }

    function press(k) {
        hit = k; let_go.restart(); Cute.click();
        if (bank) { if (k === "=") feed(); else if (k === "C") entry = ""; else if (k === "del") entry = entry.slice(0, -1); else if (/^[0-9.]$/.test(k)) entry += k; return; }
        if (trade) { money(k); return; }
        if (k === "=") { equals(); return; }
        err = "";
        if (k === "C") { expr = ""; done = false; at = -1; return; }
        if (k === "del") { if (done) { expr = ""; done = false; } else expr = Engine.removeLastToken(expr); return; }
        let op = /^[+−×÷^%!]$/.test(k);
        if (done && !op) expr = "";
        done = false;
        if (/^[+−×÷^]$/.test(k)) { if (!expr && k !== "−") return; if (/[+−×÷^]$/.test(expr) && !(k === "−" && /[×÷^]$/.test(expr))) expr = expr.slice(0, -1); }
        if (k === "()") k = Engine.openParens(expr) > 0 && /[\d)πe%!]$/.test(expr) ? ")" : "(";
        if (k === ".") { if (/\.\d*$/.test(expr)) return; if (!/\d$/.test(expr)) k = "0."; }
        if (expr.length < 160) expr += k;
    }
    function equals() {
        let e = Engine.closeParens(Engine.trimTrailing(expr)); if (!e) return;
        try {
            let r = Engine.format(Engine.evaluate(e, angle));
            if (Engine.hasOperation(e)) { history = history.concat([{ expr: e, result: r }]).slice(-50); coin.restart(); Cute.sfx("ok"); keep_.restart(); }
            lastSum = e; expr = r; done = true; at = -1;
        } catch (x) { err = { div0: "can't divide by zero", domain: "that has no answer", empty: "" }[x.message] ?? "hm, I can't read that"; Cute.sfx("bad"); }
    }
    function money(k) {
        if (/^[0-9]$/.test(k)) { amount = clean || amount === "0" ? k : (amount + k).slice(0, 15); clean = false; }
        else if (k === ".") { if (clean) amount = "0."; else if (!amount.includes(".")) amount += "."; clean = false; }
        else if (k === "C") { amount = "0"; clean = true; }
        else if (k === "del") { amount = amount.length > 1 ? amount.slice(0, -1) : "0"; clean = false; }
        else if (k === "=") { coin.restart(); copy(); return; }
        keep_.restart();
    }
    function choose(u) { if (!u) return; let p = pair.slice(); if (p[2 - choosing] === u) p.reverse(); else p[choosing - 1] = u; setPair(p); choosing = 0; find = ""; Cute.sfx("ok"); }
    function setPair(p) { pairs = Object.assign({}, pairs, { [kind]: p }); keep_.restart(); }
    function setKind(k) { kind = k; choosing = 0; keep_.restart(); }
    function copy() { let t = trade ? Conv.formatValue(Conv.convert(kind, pair[0], pair[1], value, rates), kind) : done ? expr : live || expr; if (!t) return; Quickshell.execDetached(["wl-copy", "--", Engine.toPlain(t)]); said = "copied!"; hush.restart(); Cute.sfx("ok"); }
    function paste() { let t = Quickshell.clipboardText; if (trade) { let m = /\d[\d .,]*/.exec(t || ""); if (m) { amount = m[0].replace(/ /g, "").replace(/,(?=\d{3}\b)/g, "").replace(",", ".").replace(/[.]$/, ""); clean = false; } return; } let c = Engine.normalizeClipboard(t || ""); if (Engine.isValid(c)) { expr = done ? c : expr + c; done = false; } else { err = "that isn't a sum"; } }
    function reuse(i) { let h = history[i]; if (!h) return; if (done || !expr) expr = h.result; else expr += h.result; done = !Engine.hasOperation(expr); err = ""; Cute.sfx("tick"); }

    FileView {
        id: state
        path: n.dir + "calculator.json"; blockLoading: true; printErrors: false
        onLoaded: {
            try {
                let d = JSON.parse(text()); n.rest = d;
                if (Array.isArray(d.history)) n.history = d.history.filter(h => h && typeof h.expr === "string" && typeof h.result === "string");
                n.angle = ["deg", "rad", "grad"].includes(d.angleMode) ? d.angleMode : "deg"; n.trade = d.converter === true;
                if (Conv.CATEGORIES.includes(d.convCategory)) n.kind = d.convCategory;
                if (d.convPairs && typeof d.convPairs === "object") n.pairs = d.convPairs;
                if (d.convAmount) n.amount = String(d.convAmount);
            } catch (e) {}
        }
    }
    Timer {
        id: keep_; interval: 600; onTriggered: save()
        function flush() { if (running) { stop(); save(); } }
        function save() { state.setText(JSON.stringify(Object.assign({}, n.rest, { history: n.history, angleMode: n.angle, converter: n.trade, convCategory: n.kind, convPairs: n.pairs, convAmount: n.amount }))); }
    }
    FileView { id: rateFile; path: n.dir + "rates.json"; blockLoading: true; printErrors: false; onLoaded: { try { let d = JSON.parse(text()); n.rates = d.rates || {}; n.names = d.names || {}; n.ratesAt = d.ts || 0; } catch (e) {} } }
    function fresh() { if (kind === "currency" && Date.now() - ratesAt > 24 * 3600e3 && !fetch.running) fetch.running = true; }
    Process {
        id: fetch
        command: ["bash", "-c", "for b in " + n.pages + "; do r=$(curl -fsS -m 15 \"$b/currencies/usd.min.json\") && m=$(curl -fsS -m 15 \"$b/currencies.min.json\") && { printf '{\"rates\":%s,\"names\":%s}' \"$r\" \"$m\"; exit 0; }; done; exit 1"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { let p = Conv.parseRates(JSON.parse(text)); if (!Object.keys(p.rates).length) return; n.rates = p.rates; n.names = p.names; n.ratesAt = Date.now(); rateFile.setText(JSON.stringify({ ts: n.ratesAt, rates: p.rates, names: p.names })); } catch (e) {}
            }
        }
    }

    Item {
        id: scene
        width: parent.width; height: 452
        readonly property int counter: 400
        Item {
            id: keys
            focus: n.open
            Keys.onPressed: e => {
                let ctrl = e.modifiers & Qt.ControlModifier, t = e.text;
                if (n.choosing) {
                    if (Vim.key(e, true) === Qt.Key_Escape) { if (n.find) n.find = ""; else n.choosing = 0; }
                    else if (Vim.key(e, true) === Qt.Key_Up) n.sel = Math.max(0, n.sel - 1);
                    else if (Vim.key(e, true) === Qt.Key_Down) n.sel = Math.min(n.choices.length - 1, n.sel + 1);
                    else if (Vim.key(e, true) === Qt.Key_Return || Vim.key(e, true) === Qt.Key_Enter) n.choose(n.choices[n.sel]);
                    else if (Vim.key(e, true) === Qt.Key_Tab) n.choosing = 3 - n.choosing;
                    else if (Vim.key(e, true) === Qt.Key_Backspace) n.find = n.find.slice(0, -1);
                    else if (!ctrl && t && t >= " ") n.find += t;
                    else return;
                    e.accepted = true; return;
                }
                if (n.toolKey(e)) return;
                if (ctrl && Vim.key(e, true) === Qt.Key_B) { n.flipBank(); e.accepted = true; return; }
                if (n.bank && !(ctrl && e.key === Qt.Key_U)) {
                    let v = Vim.key(e, true);
                    if (v === Qt.Key_Escape) { if (n.entry) n.entry = ""; else if (n.row >= 0) n.row = -1; else n.close(); }
                    else if (v === Qt.Key_Return || v === Qt.Key_Enter) n.feed(); else if (v === Qt.Key_Backspace) n.entry = n.entry.slice(0, -1); else if (v === Qt.Key_Delete) n.takeOut();
                    else if (v === Qt.Key_Down) n.row = Math.min(n.week.length - 1, n.row + 1); else if (v === Qt.Key_Up) n.row = Math.max(-1, n.row - 1);
                    else if (v === Qt.Key_Left) { n.ago++; n.row = -1; Cute.sfx("tick"); } else if (v === Qt.Key_Right) { n.ago = Math.max(0, n.ago - 1); n.row = -1; Cute.sfx("tick"); }
                    else if (!ctrl && t && t >= " " && n.entry.length < 60) { n.entry += t; Cute.sfx("tap"); } else return;
                    e.accepted = true; return;
                }
                if (Vim.key(e, true) === Qt.Key_Escape) n.close();
                else if (ctrl && Vim.key(e, true) === Qt.Key_C) n.copy();
                else if (ctrl && Vim.key(e, true) === Qt.Key_V) n.paste();
                else if (ctrl && Vim.key(e, true) === Qt.Key_U || Vim.key(e, true) === Qt.Key_F2) n.flip();
                else if (Vim.key(e, true) === Qt.Key_Return || Vim.key(e, true) === Qt.Key_Enter || t === "=") { if (!n.trade && n.at >= 0) { n.reuse(n.at); n.at = -1; } else n.press("="); }
                else if (Vim.key(e, true) === Qt.Key_Backspace) n.press("del");
                else if (Vim.key(e, true) === Qt.Key_Delete) n.press("C");
                else if (n.trade && (Vim.key(e, true) === Qt.Key_Left || Vim.key(e, true) === Qt.Key_Right)) n.choosing = Vim.key(e, true) === Qt.Key_Left ? 1 : 2;
                else if (n.trade && (Vim.key(e, true) === Qt.Key_Up || Vim.key(e, true) === Qt.Key_Down)) n.setPair(n.pair.slice().reverse());
                else if (!n.trade && Vim.key(e, true) === Qt.Key_Up) n.at = n.at < 0 ? n.history.length - 1 : Math.max(0, n.at - 1);
                else if (!n.trade && Vim.key(e, true) === Qt.Key_Down) n.at = n.at < 0 || n.at >= n.history.length - 1 ? -1 : n.at + 1;
                else if (!ctrl && t && t >= " ") {
                    let k = Engine.sanitizeTyped(t).trim();
                    if (!k) return;
                    if (/^[a-zA-Z]$/.test(k) && n.trade) { n.choosing = 2; n.find = k; }
                    else n.press(k);
                } else return;
                e.accepted = true;
            }
        }

        // shelves with little goods, behind the piggy
        Repeater {
            model: [[0, 92, 200], [0, 196, 130]]
            Item { required property var modelData; x: modelData[0]; y: modelData[1]; Rectangle { width: modelData[2]; height: 10; color: Qt.tint(Cute.oak, Qt.alpha(Cute.shade, 0.5)) } Rectangle { y: 10; width: modelData[2]; height: 4; color: Qt.rgba(0.1, 0, 0.05, 0.35) } }
        }
        PixSprite { art: "cup"; c: 4; body: Cute.pink; accent: Cute.accent; x: 14; y: 92 - height }
        PixSprite { art: "mug"; c: 4; body: Cute.mint; accent: Cute.accent; x: 62; y: 92 - height }
        PixSprite { art: "tomato"; c: 4; body: "#f2665f"; x: 112; y: 92 - height }
        PixSprite { art: "egg"; c: 4; body: "#fff6fa"; accent: Cute.butter; x: 156; y: 92 - height }
        PixSprite { art: "popcorn"; c: 3; body: "#fff6fa"; accent: Cute.accent; x: 16; y: 196 - height }
        PixSprite { art: "chest"; c: 4; body: "#a8703f"; x: 66; y: 196 - height }

        // piggy
        PixSprite {
            id: pig; art: "piggy"; c: 8; body: "#ffb3cf"; accent: "#ff6f9c"; alive: n.open
            mood: n.said || n.done && !n.trade ? "happy" : n.err ? "sleepy" : "awake"; look: n.choosing ? 1 : 0
            x: 16; y: scene.counter - height + 8; transform: Hop { id: oink; press: pm.pressed; high: 10 }
            MouseArea { id: pm; anchors.fill: parent; onClicked: Cute.click() }
        }
        Rectangle { visible: n.bank; x: pig.x + pig.width / 2 - 20; y: pig.y + 12; width: 40; height: 8; color: "#7a2f4a" } Rectangle { visible: n.bank; x: pig.x + pig.width / 2 - 24; y: pig.y + 8; width: 48; height: 4; color: "#ffd3e2" }      // the slot
        Item { visible: gulp.running; x: pig.x + pig.width / 2 - 20; y: 0; width: 60; height: pig.y + 14; clip: true; PixSprite { art: "coin"; c: 5; body: "#fbd45f"; accent: "#e0a030"; y: Math.round((40 + gulp.t * (pig.y - 20)) / 4) * 4 } }
        NumberAnimation { id: gulp; property real t: 0; target: gulp; property: "t"; from: 0; to: 1; duration: 460; easing.type: Easing.InQuad }
        Connections { target: n; function onHistoryChanged() { if (n.open) oink.go(); } }
        Item {                          // what the piggy says
            visible: words.text !== ""
            x: 18; y: 218; width: words.implicitWidth + 24; height: 30
            PixBox { anchors.fill: parent; radius: 8; u: 4; color: "#fff6fa" }
            Rectangle { x: 60; y: 30; width: 12; height: 4; color: "#fff6fa" } Rectangle { x: 64; y: 34; width: 4; height: 4; color: "#fff6fa" }
            Text { id: words; anchors.centerIn: parent; text: n.said || n.err; color: n.ink; font { family: n.theme.font; pixelSize: 12 } }
        }
        Rectangle { x: -18; y: scene.counter; width: 812; height: 8; color: Cute.isLight ? Cute.k("#ffc3d6") : Qt.lighter(Qt.tint(Cute.oak, Qt.alpha(Cute.shade, 0.4)), 1.15) }
        Rectangle { x: -18; y: scene.counter + 8; width: 812; height: 44; color: Cute.isLight ? Cute.milkLine : Qt.tint(Cute.oak, Qt.alpha(Cute.shade, 0.5)) }
        Repeater { model: 10; Rectangle { required property int index; x: -8 + index * 84; y: scene.counter + 8; width: 4; height: 44; color: Qt.rgba(0.1, 0, 0.05, 0.25) } }

        // the till
        Item {
            id: box
            x: 196; y: 0; width: 336; height: 406
            Rectangle { x: 10; y: 402; width: 326; height: 10; color: Qt.rgba(0.1, 0, 0.05, 0.4) }
            Rectangle { x: 150; y: 82; width: 40; height: 24; color: Qt.darker(n.till, 1.9) }
            PixBox { x: 8; y: -2; width: 320; height: 92; radius: 16; u: 4; color: Qt.darker(n.till, 1.25); line: Qt.darker(n.till, 2.1) }      // display
            Rectangle {
                id: lcd
                x: 22; y: 10; width: 292; height: 68; color: "#24382f"; clip: true
                Repeater { model: 17; Rectangle { required property int index; y: index * 4; width: 292; height: 1; color: "#1b2c25" } }
                Text { x: 10; y: 6; width: 272; horizontalAlignment: Text.AlignRight; elide: Text.ElideLeft; text: n.bank ? "what did u spend?" : n.trade ? n.pair[0] + " to " + n.pair[1] : n.done ? n.lastSum + " =" : n.live ? "= " + n.pretty(n.live) : " "; color: "#6fae8c"; font { family: n.theme.font; pixelSize: 15 } }
                Text { visible: n.bank && !n.entry; x: 10; y: 27; width: 272; horizontalAlignment: Text.AlignRight; text: "15000 lunch"; color: "#3f6b54"; font { family: n.theme.font; pixelSize: 31 } }
                Text { visible: !n.bank || !!n.entry; readonly property string show: n.bank ? n.entry : n.trade ? n.pretty(n.amount) : n.pretty(n.expr) || "0"; x: 10; y: 27; width: 272; horizontalAlignment: Text.AlignRight; elide: Text.ElideLeft; text: show; color: "#aef2c4"; font { family: n.theme.font; pixelSize: show.length > 22 ? 19 : show.length > 14 ? 25 : 31 } }
            }
            PixBox { x: 0; y: 98; width: 336; height: 270; radius: 20; u: 4; color: n.till; line: Qt.darker(n.till, 2.1) }
            Rectangle { x: 16; y: 104; width: 304; height: 4; color: Qt.lighter(n.till, 1.15) }
            Grid {
                x: 18; y: 118; columns: 5; spacing: 6
                Repeater {
                    model: ["C", "7", "8", "9", "÷", "del", "4", "5", "6", "×", "()", "1", "2", "3", "−", "%", "0", ".", "^", "+", "√(", "π", "sin(", "ln(", "="]
                    Item {
                        id: key
                        required property string modelData
                        readonly property bool num: /^[0-9.]$/.test(modelData)
                        readonly property bool off: (n.trade || n.bank) && !num && !/^(C|del|=)$/.test(modelData)
                        readonly property bool down: n.hit === modelData || km.pressed
                        readonly property color tone: modelData === "=" ? Cute.butter : modelData === "C" ? Cute.warn : num ? "#fff6fa" : /^[+−×÷]$/.test(modelData) ? Cute.mauve : Cute.pink
                        width: 55; height: 42; opacity: off ? 0.35 : 1
                        PixBox { y: 4; width: parent.width; height: 38; radius: 8; u: 4; color: Qt.darker(n.till, 1.9) }
                        PixBox { y: key.down ? 4 : 0; width: parent.width; height: 38; radius: 8; u: 4; color: km.containsMouse && !key.off ? Qt.lighter(key.tone, 1.08) : key.tone
                            Text { anchors.centerIn: parent; text: ({ "√(": "√", "sin(": "sin", "ln(": "ln", "()": "( )" })[key.modelData] ?? key.modelData; color: n.ink; font { family: n.theme.font; pixelSize: key.num || key.modelData.length === 1 ? 21 : 15 } } }
                        MouseArea { id: km; anchors.fill: parent; hoverEnabled: true; enabled: !key.off; cursorShape: Qt.PointingHandCursor; onClicked: n.press(key.modelData) }
                    }
                }
            }
            PixBox { id: drawer; x: 6 - (coin.running ? 4 : 0); y: 366 + (coin.running ? 4 : 0); width: 324 + (coin.running ? 8 : 0); height: 40; radius: 10; u: 4; color: Qt.darker(n.till, 1.2); line: Qt.darker(n.till, 2.1)       // cash drawer
                Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: 14; width: 56; height: 10; color: Cute.butter } }
            Repeater {                  // ka-ching
                model: 4
                PixSprite { required property int index; art: "coin"; c: 4; body: "#fbd45f"; accent: "#e0a030"; visible: coin.running; x: 70 + index * 55 + (index - 1.5) * coin.t * 40; y: 372 - Math.sin(Math.min(1, coin.t * (1.1 - index * 0.05)) * Math.PI) * (70 + index % 2 * 34) }
            }
            NumberAnimation { id: coin; property real t: 0; target: coin; property: "t"; from: 0; to: 1; duration: 620 }
        }

        // sums: the receipt
        Item {
            visible: !n.trade && !n.bank
            x: 556; y: 0; width: 220; height: 396
            PixBox { x: -6; y: 362; width: 232; height: 36; radius: 10; u: 4; color: Cute.mauve; line: Qt.darker(Cute.mauve, 2.1) }
            Rectangle { x: 6; y: 366; width: 208; height: 8; color: Cute.crust }
            Item {
                x: 12; y: 0; width: 196; height: 370; clip: true
                Rectangle {
                    id: slip
                    width: 196; height: Math.min(364, Math.max(130, list.contentHeight + 84)); y: 370 - height
                    Behavior on height { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
                    color: "#fff6fa"
                    Repeater { model: 14; Rectangle { required property int index; x: index * 14 + 4; y: -3; width: 7; height: 5; color: "#fff6fa" } }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; y: 12; text: "piggy & co"; color: n.ink; font { family: n.theme.font; pixelSize: 19 } }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; y: 34; text: n.history.length ? "thank you, come again" : "your sums get printed here"; color: Qt.alpha(n.ink, 0.5); font { family: n.theme.font; pixelSize: 12 } }
                    Row { x: 12; y: 54; spacing: 4; Repeater { model: 22; Rectangle { width: 4; height: 2; color: Qt.alpha(n.ink, 0.4) } } }
                    ListView {
                        id: list
                        x: 8; y: 62; width: 180; height: parent.height - 78; clip: true; model: n.history.length; boundsBehavior: Flickable.StopAtBounds
                        onCountChanged: positionViewAtEnd()
                        Connections { target: n; function onAtChanged() { if (n.at >= 0) list.positionViewAtIndex(n.at, ListView.Contain); } }
                        delegate: Rectangle {
                            required property int index
                            readonly property var h: n.history[index] || ({ expr: "", result: "" })
                            width: 180; height: 38; color: n.at === index ? Cute.butter : lm.containsMouse ? Qt.alpha(Cute.butter, 0.5) : "transparent"
                            Text { x: 6; y: 3; width: 168; elide: Text.ElideRight; text: parent.h.expr; color: Qt.alpha(n.ink, 0.6); font { family: n.theme.font; pixelSize: 12 } }
                            Text { x: 6; y: 17; width: 168; horizontalAlignment: Text.AlignRight; elide: Text.ElideRight; text: n.pretty(parent.h.result); color: n.ink; font { family: n.theme.font; pixelSize: 17 } }
                            MouseArea { id: lm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: n.reuse(parent.index) }
                        }
                    }
                }
            }
        }

        // the piggy bank's notebook: a pile of coins for every day, and what they were for
        Item {
            visible: n.bank
            x: 552; y: 0; width: 226; height: 396
            Rectangle { x: 6; y: 6; width: parent.width; height: parent.height; color: Qt.rgba(0.1, 0, 0.05, 0.35) }
            PixBox { anchors.fill: parent; radius: 12; u: 4; color: Cute.pink; line: Qt.darker(Cute.pink, 1.9) } Rectangle { x: 20; y: 8; width: 198; height: 380; color: "#fff6fa" }
            Repeater { model: 11; Item { required property int index; y: 22 + index * 34; Rectangle { x: 26; width: 8; height: 8; color: Cute.k("#d9b8c6") } Rectangle { x: 8; y: 2; width: 22; height: 4; color: "#b99aa8" } } }
            Repeater { model: [[-1, 44], [1, 188]]; Item { id: tn; required property var modelData; visible: modelData[0] < 0 || n.ago > 0; x: modelData[1]; y: 14; width: 24; height: 24; transform: Hop { press: tnm.pressed; high: 4 } PixSprite { anchors.centerIn: parent; art: tn.modelData[0] < 0 ? "larr" : "rarr"; c: 2; body: Cute.accent; accent: "#c23c66" } MouseArea { id: tnm; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { n.ago = Math.max(0, n.ago - tn.modelData[0]); n.row = -1; Cute.sfx("tick"); } } } }
            Text { x: 68; y: 18; width: 120; horizontalAlignment: Text.AlignHCenter; text: n.ago === 0 ? "this week" : n.ago === 1 ? "last week" : "from " + Qt.formatDate(n.monday, "d MMM").toLowerCase(); color: n.ink; font { family: n.theme.font; pixelSize: 15 } }
            Repeater { model: 7
                Item { id: pile; required property int index; readonly property real v: n.perDay[index]; readonly property int k: v > 0 ? Math.max(1, Math.round(v / n.dayTop * 9)) : 0; readonly property bool today: !n.ago && index === (new Date().getDay() + 6) % 7
                    x: 42 + index * 24; y: 44; width: 22; height: 86
                    Repeater { model: pile.k; Item { required property int index; x: index % 3 === 1 ? 2 : 0; y: 60 - index * 6; Rectangle { x: 0; width: 18; height: 8; color: "#c98a2a" } Rectangle { x: 2; y: 2; width: 14; height: 4; color: "#fbd45f" } Rectangle { x: 4; y: 2; width: 4; height: 2; color: "#fff3c4" } } }
                    Rectangle { y: 68; width: 20; height: 2; color: Qt.alpha(n.ink, 0.35) }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; y: 73; text: "mtwtfss"[pile.index]; color: pile.today ? "#c23c66" : Qt.alpha(n.ink, 0.55); font { family: n.theme.font; pixelSize: 12 } } } }
            ListView {
                x: 40; y: 136; width: 172; height: 200; clip: true; model: n.week; boundsBehavior: Flickable.StopAtBounds; currentIndex: n.row
                delegate: Rectangle { id: bit; required property var modelData; required property int index; width: 172; height: 34; color: index === n.row ? Cute.butter : "transparent"
                    Text { x: 4; y: 2; width: 164; elide: Text.ElideRight; textFormat: Text.PlainText; text: (bit.modelData.w || "something") + ", " + Qt.formatDate(new Date(bit.modelData.t), "ddd").toLowerCase(); color: Qt.alpha(n.ink, 0.65); font { family: n.theme.font; pixelSize: 12 } }
                    Text { x: 4; y: 14; width: 164; horizontalAlignment: Text.AlignRight; text: n.pretty(String(bit.modelData.a)); color: n.ink; font { family: n.theme.font; pixelSize: 17 } }
                    Rectangle { y: 33; width: 172; height: 1; color: Qt.alpha("#7fb7ee", 0.45) }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { n.row = n.row === bit.index ? -1 : bit.index; Cute.sfx("tick"); } } } }
            Text { visible: !n.week.length; x: 40; y: 190; width: 172; horizontalAlignment: Text.AlignHCenter; text: "nothing spent!"; color: Qt.alpha(n.ink, 0.5); font { family: n.theme.font; pixelSize: 15 } }
            Rectangle { x: 40; y: 342; width: 172; height: 2; color: n.ink } Text { x: 40; y: 352; width: 172; horizontalAlignment: Text.AlignRight; text: n.pretty(String(n.weekSum)); color: "#c23c66"; font { family: n.theme.font; pixelSize: 25 } }
        }

        // money and units: two price tags, or the list to choose from
        Item {
            visible: n.trade
            x: 552; y: 0; width: 226; height: 396
            Flow {
                visible: !n.choosing; width: parent.width; spacing: 5
                Repeater { model: Conv.CATEGORIES; CuteChip { required property string modelData; text: ({ currency: "money", temperature: "heat" })[modelData] ?? modelData; on: n.kind === modelData; tint: Cute.butter; onTapped: n.setKind(modelData) } }
            }
            Repeater {
                model: n.choosing ? [] : [0, 1]
                Item {
                    id: tag
                    required property int modelData
                    y: modelData ? 262 : 138; width: 226; height: modelData ? 124 : 84
                    transform: Hop { press: tm.pressed; high: 4 }
                    Rectangle { x: 6; y: 6; width: parent.width; height: parent.height; color: Qt.rgba(0.1, 0, 0.05, 0.35) }
                    PixBox { anchors.fill: parent; radius: 12; u: 4; color: tag.modelData ? Cute.butter : "#fff6fa" }
                    Rectangle { x: 10; y: 12; width: 8; height: 8; color: Cute.crust }
                    Text { x: 26; y: 7; width: 190; elide: Text.ElideRight; text: n.kind === "currency" && n.names[n.pair[tag.modelData]] || (tag.modelData ? "to" : "from"); color: Qt.alpha(n.ink, 0.6); font { family: n.theme.font; pixelSize: 12 } }
                    Text { x: 14; y: 26; text: n.pair[tag.modelData]; color: n.ink; font { family: n.theme.font; pixelSize: 25 } }
                    Text { id: big; readonly property string show: tag.modelData ? n.result || "..." : n.pretty(n.amount); x: 12; anchors { bottom: parent.bottom; bottomMargin: 8 } width: 202; horizontalAlignment: Text.AlignRight; elide: Text.ElideLeft; text: show; color: tag.modelData ? "#c23c66" : n.ink; font { family: n.theme.font; pixelSize: tag.modelData ? (show.length > 14 ? 21 : 31) : 21 } }
                    PixSprite { art: "darr"; c: 2; body: Cute.accent; accent: "#c23c66"; x: 202; y: 12 }
                    MouseArea { id: tm; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { n.find = ""; n.choosing = tag.modelData + 1; Cute.click(); } }
                }
            }
            CuteChip { visible: !n.choosing; anchors.horizontalCenter: parent.horizontalCenter; y: 229; text: "swap"; on: true; tint: Cute.mint; onTapped: n.setPair(n.pair.slice().reverse()) }
            PixBox {
                visible: !!n.choosing; width: 226; height: 390; radius: 12; u: 4; color: "#fff6fa"
                Text { x: 14; y: 10; text: (n.choosing === 1 ? "from: " : "to: ") + n.find; color: n.ink; font { family: n.theme.font; pixelSize: 19 } }
                Rectangle { x: 12; y: 36; width: 202; height: 2; color: Qt.alpha(n.ink, 0.3) }
                Text { visible: !n.choices.length; x: 14; y: 48; text: "nothing found"; color: Qt.alpha(n.ink, 0.5); font { family: n.theme.font; pixelSize: 15 } }
                ListView {
                    id: units
                    x: 8; y: 42; width: 210; height: 338; clip: true; model: n.choices; currentIndex: n.sel; highlightMoveDuration: 80; boundsBehavior: Flickable.StopAtBounds
                    delegate: Rectangle {
                        required property string modelData
                        required property int index
                        width: 210; height: 30; color: index === n.sel ? Cute.butter : um.containsMouse ? Qt.alpha(Cute.butter, 0.45) : "transparent"
                        Text { x: 8; y: 6; text: parent.modelData; color: n.ink; font { family: n.theme.font; pixelSize: 17 } }
                        Text { x: 70; y: 10; width: 134; elide: Text.ElideRight; text: n.kind === "currency" ? n.names[parent.modelData] || "" : ""; color: Qt.alpha(n.ink, 0.55); font { family: n.theme.font; pixelSize: 12 } }
                        MouseArea { id: um; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: n.choose(parent.modelData) }
                    }
                }
            }
        }
        Row {
            anchors.right: parent.right; y: 412; spacing: 8
            CuteChip { visible: n.bank; text: "take it out"; opacity: n.row >= 0 ? 1 : 0.4; onTapped: n.takeOut() }
            CuteChip { text: n.bank ? "back to sums" : "piggy bank"; on: true; tint: Cute.pink; onTapped: n.flipBank() }
            CuteChip { text: n.trade ? "back to sums" : "money and units"; on: true; tint: Cute.mint; onTapped: n.flip() }
            CuteChip { text: "copy"; visible: !n.bank; onTapped: n.copy() }
            CuteChip { text: "clear"; visible: !n.trade && !n.bank && n.history.length > 0; onTapped: { n.history = []; keep_.restart(); } }
        }
    }
    KeyHints {
        theme: n.theme
        hints: n.choosing ? [["a b c", "search"], ["Enter", "pick"], ["Esc", "back"]]
             : n.bank ? [["Enter", "feed the pig"], ["↑ ↓", "pick"], ["Del", "take out"], ["← →", "week"], ["Ctrl B", "sums"]]
             : n.trade ? [["1 2 3", "amount"], ["a b c", "currency"], ["↑ ↓", "swap"], ["Enter", "copy"], ["Ctrl U", "sums"]]
             : [["1 2 3", "math"], ["Enter", "="], ["↑ ↓", "older"], ["Ctrl C", "copy"], ["Ctrl U", "money & units"], ["Tab", "next"]]
        extra: n.trade && n.kind === "currency" && n.ratesAt ? "rates from " + Qt.formatDate(new Date(n.ratesAt), "d MMM") : ""
    }

    back: [
        Canvas {                    // shop: striped wall and an awning
            readonly property bool lit: Cute.isLight; onLitChanged: requestPaint(); readonly property color tinted: Cute.base; onTintedChanged: requestPaint()      // repaint on light/dark switch
            anchors.fill: parent; renderStrategy: Canvas.Immediate
            onPaint: {
                let g = getContext("2d"), W = width, H = height, D = 53 + 400, wall = Cute.isLight ? Cute.milk : Qt.tint(Cute.k("#9a6fb0"), Qt.alpha(Cute.shade, 0.6)); g.clearRect(0, 0, W, H);
                g.fillStyle = String(wall); g.fillRect(0, 0, W, D); g.fillStyle = String(Qt.lighter(wall, 1.1)); for (let x = 0; x < W; x += 48) g.fillRect(x, 0, 24, D);
                for (let x = 0, i = 0; x < W; x += 40, i++) { let c = i % 2 ? Qt.tint("#fff6fa", Qt.alpha(Cute.shade, 0.2)) : Qt.tint(Cute.accent, Qt.alpha(Cute.shade, 0.15)); g.fillStyle = String(c); g.fillRect(x, 0, 40, 34); g.fillRect(x + 4, 34, 32, 4); g.fillRect(x + 8, 38, 24, 4); }
                g.fillStyle = String(Cute.isLight ? Cute.floorLight : Qt.tint(Cute.oak, Qt.alpha(Cute.shade, 0.62))); g.fillRect(0, D + 50, W, H - D - 50);
                for (let j = 0; j < 6; j++) { let k = Math.round(6 - Math.sqrt(36 - (5.5 - j) * (5.5 - j))) * 4; for (let y of [j * 4, H - 4 - j * 4]) { g.clearRect(0, y, k, 4); g.clearRect(W - k, y, k, 4); } }
            }
        }
    ]
}
