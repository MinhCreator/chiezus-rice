/* Pinxie Quiz: practise the vault's flashcards (question::answer lines in notes tagged #flashcards/...)
   by typing the answer or picking one of four. Has a kitty buddy, points, combos, hints and tiny 8-bit sounds. */
const { Plugin, Modal, MarkdownRenderer, Notice, Component } = require("obsidian");

/* ---------- reading the cards ---------- */
function deckOf(cache) {
  const tags = [];
  const fm = cache && cache.frontmatter;
  if (fm && fm.tags) (Array.isArray(fm.tags) ? fm.tags : String(fm.tags).split(/[ ,]+/)).forEach(t => tags.push(String(t).replace(/^#/, "")));
  (cache && cache.tags || []).forEach(t => tags.push(t.tag.replace(/^#/, "")));
  const t = tags.find(x => x.startsWith("flashcards"));
  return t || null;
}
function stripMd(s) {
  return s.replace(/<!--.*?-->/g, "").replace(/\*\*|__|`|\*|~~/g, "").replace(/\[\[([^\]|]*\|)?([^\]]*)\]\]/g, "$2").trim();
}
function keysOf(answer) {
  const a = answer.replace(/<!--.*?-->/g, "");
  let k = [...a.matchAll(/\*\*(.+?)\*\*/g)].map(m => m[1]);
  if (!k.length) k = [...a.matchAll(/`([^`]+)`/g)].map(m => m[1]);
  if (!k.length) k = [a];
  return k.map(stripMd).filter(Boolean);
}
function norm(s) {
  return stripMd(s).toLowerCase()
    .replace(/[’'"“”]/g, "").replace(/\s*\+\s*/g, "+").replace(/[.,!?;:()]/g, " ")
    .replace(/\s+/g, " ").trim();
}
function lev(a, b) {
  const m = a.length, n = b.length; if (!m) return n; if (!n) return m;
  let p = Array.from({ length: n + 1 }, (_, i) => i);
  for (let i = 1; i <= m; i++) {
    const c = [i];
    for (let j = 1; j <= n; j++) c[j] = Math.min(p[j] + 1, c[j - 1] + 1, p[j - 1] + (a[i - 1] === b[j - 1] ? 0 : 1));
    p = c;
  }
  return p[n];
}
/* "short" answers can be typed; long sentence answers always become pick-one */
function typeable(card) { return card.keys.every(k => k.length <= 40) && card.keys.length <= 3; }
function shapeOf(card) {
  const a = card.a;
  if (/^\s*\*\*[^*]+\*\*\s*(\(No\.|$)/.test(a)) return "name";
  if (/`/.test(a)) return "code";
  if (/\*\*/.test(a)) return "bold";
  return a.length > 50 ? "long" : "plain";
}
function checkTyped(typed, card) {
  const t = norm(typed); if (!t) return { ok: false };
  const keys = card.keys.map(norm);
  const whole = norm(card.keys.join(" "));
  const close = (x, k) => x === k || lev(x, k) <= Math.max(1, Math.floor(k.length * 0.15));
  if (close(t, whole)) return { ok: true, typo: t !== whole };
  if (keys.length === 1) return close(t, keys[0]) ? { ok: true, typo: t !== keys[0] } : { ok: false };
  // several keys (like two shortcuts): every key must be in what was typed
  const all = keys.every(k => t.includes(k) || t.split(/ and | or |,|&/).some(part => close(part.trim(), k)));
  return { ok: all, typo: false };
}
const NICE = { arch: "🏔 Arch", linux: "🐧 Linux", neovim: "🌿 Neovim", lessons: "📜 Command lessons", pokemon: "⚡ Pokémon" };
const shuffle = a => { for (let i = a.length - 1; i > 0; i--) { const j = Math.floor(Math.random() * (i + 1)); [a[i], a[j]] = [a[j], a[i]]; } return a; };

/* ---------- tiny 8-bit sounds ---------- */
let AC = null;
function beep(notes, on) {
  if (!on) return;
  try {
    AC = AC || new (window.AudioContext || window.webkitAudioContext)();
    let t = AC.currentTime;
    for (const [f, d, type] of notes) {
      const o = AC.createOscillator(), g = AC.createGain();
      o.type = type || "square"; o.frequency.value = f; g.gain.setValueAtTime(0.045, t); g.gain.exponentialRampToValueAtTime(0.0001, t + d);
      o.connect(g); g.connect(AC.destination); o.start(t); o.stop(t + d); t += d * 0.85;
    }
  } catch (e) {}
}
const SND = {
  ok: [[784, .09], [1047, .14]], combo: [[784, .07], [988, .07], [1319, .16]], miss: [[220, .12, "triangle"], [175, .2, "triangle"]],
  click: [[660, .04]], hint: [[523, .06], [440, .08]], end: [[523, .1], [659, .1], [784, .1], [1047, .25]],
};
const RANKS = [[.95, "superstar ✦"], [.8, "clever kitty ♡"], [.6, "rising star"], [.4, "brave learner"], [0, "tiny sprout 🌱"]];
const CHEER = {
  ok: ["yay, correct! ♡", "nailed it ✦", "you got it!", "perfect ✿", "so smart!!"],
  typo: ["close enough! tiny typo ♡", "yes! (watch the spelling)"],
  miss: ["not quite, here it is:", "almost! the answer is:", "oops, it's this one:", "it's okay! the answer:"],
  think: ["hmm, what is it...", "you know this one!", "take your time ♡", "think think...", "ooh, a good one"],
  start: ["let's play! ♡", "ready when you are!", "pick your cards ✿"],
};
const pick = a => a[Math.floor(Math.random() * a.length)];

/* ---------- the quiz window ---------- */
class QuizModal extends Modal {
  constructor(app, plugin) { super(app); this.plugin = plugin; this.comp = new Component(); }
  async onOpen() {
    this.modalEl.addClass("pxq");
    this.modalEl.addEventListener("keydown", ev => { if (this.keyHandler && !(ev.target instanceof HTMLInputElement)) this.keyHandler(ev); });
    this.comp.load();
    this.cards = await this.plugin.loadCards();
    if (!this.cards.length) { this.contentEl.setText("No flashcards found. Write question::answer lines in a note tagged #flashcards/..."); return; }
    this.showStart();
  }
  onClose() { this.comp.unload(); this.contentEl.empty(); }
  md(el, text) { return MarkdownRenderer.render(this.app, text, el, "", this.comp); }
  snd(k) { beep(SND[k], this.plugin.settings.sound); }
  bar(title) {
    const c = this.contentEl; c.empty();
    if (this.onEnter) { c.removeEventListener("keydown", this.onEnter, true); this.onEnter = null; }
    clearTimeout(this.enterTimer);
    const top = c.createDiv("pxq-top");
    top.createDiv({ cls: "pxq-title", text: title });
    top.createDiv("pxq-spacer");
    const s = this.plugin.settings;
    const mute = top.createEl("button", { cls: "pxq-x pxq-mute", attr: { "aria-label": "Sound on/off" }, text: s.sound ? "♪" : "×♪" });
    mute.onclick = () => { s.sound = !s.sound; this.plugin.saveData(s); mute.setText(s.sound ? "♪" : "×♪"); this.snd("click"); };
    const x = top.createEl("button", { cls: "pxq-x", attr: { "aria-label": "Close" } }); x.setText("✕"); x.onclick = () => this.close();
    return c.createDiv("pxq-body");
  }
  /* the kitty buddy + speech bubble */
  buddy(parent, mood, say) {
    const w = parent.createDiv("pxq-buddy");
    this.kitty = w.createDiv("pxq-kitty is-" + mood);
    this.bubble = w.createDiv({ cls: "pxq-bubble", text: say });
    return w;
  }
  react(mood, say) {
    if (!this.kitty) return;
    this.kitty.className = "pxq-kitty is-" + mood;
    void this.kitty.offsetWidth; this.kitty.addClass("is-bump");
    if (say) { this.bubble.setText(say); this.bubble.removeClass("is-pop"); void this.bubble.offsetWidth; this.bubble.addClass("is-pop"); }
  }
  burst(anchor, n, kinds) {
    const r = anchor.getBoundingClientRect(), box = this.modalEl.getBoundingClientRect();
    for (let i = 0; i < n; i++) {
      const p = this.modalEl.createDiv("pxq-bit is-" + pick(kinds));
      p.style.left = (r.left - box.left + r.width / 2) + "px"; p.style.top = (r.top - box.top + r.height / 2) + "px";
      const a = Math.random() * Math.PI * 2, d = 60 + Math.random() * 110;
      p.style.setProperty("--dx", Math.round(Math.cos(a) * d) + "px"); p.style.setProperty("--dy", Math.round(Math.sin(a) * d - 40) + "px");
      p.style.animationDelay = (Math.random() * 80) + "ms";
      setTimeout(() => p.remove(), 1100);
    }
  }

  /* ---- start screen: tiles ---- */
  showStart() {
    const b = this.bar("✿ Quiz time");
    const s = this.plugin.settings;
    this.buddy(b, "idle", pick(CHEER.start));
    const tops = {}, groups = {};
    this.cards.forEach(c => { const p = c.deck.split("/"); const t = p[1] || "flashcards"; tops[t] = (tops[t] || 0) + 1; if (p[2]) { const g = p.slice(0, 3).join("/"); groups[g] = (groups[g] || 0) + 1; } });
    let deck = s.deck || "flashcards", topic = s.topic || "", mode = s.mode || "mix", n = s.count ?? 10;
    const inDeck = d => this.cards.filter(c => c.deck === d || c.deck.startsWith(d + "/"));
    b.createDiv({ cls: "pxq-label", text: "① which cards?" });
    const grid = b.createDiv("pxq-tiles");
    const subRow = b.createDiv("pxq-chips pxq-sub");
    const topicLabel = b.createDiv({ cls: "pxq-label", text: "② which topic?" });
    const topicRow = b.createDiv("pxq-chips");
    const ICON = { flashcards: "✿", arch: "🏔", linux: "🐧", neovim: "🌿", lessons: "📜", pokemon: "⚡" };
    const NAME = { flashcards: "everything", arch: "Arch", linux: "Linux", neovim: "Neovim", lessons: "Lessons", pokemon: "Pokemon" };
    const tileOf = {};
    const render = () => {
      const top = deck === "flashcards" ? "flashcards" : deck.split("/")[1];
      Object.values(tileOf).forEach(e => e.removeClass("is-on")); tileOf[top] && tileOf[top].addClass("is-on");
      subRow.empty();
      const subs = Object.keys(groups).filter(g => g.split("/")[1] === top).sort();
      if (subs.length) {
        const all = subRow.createEl("button", { cls: "pxq-chip" + (deck === "flashcards/" + top ? " is-on" : ""), text: "all" });
        all.onclick = () => { deck = "flashcards/" + top; topic = ""; this.snd("click"); render(); };
        subs.forEach(g => { const e = subRow.createEl("button", { cls: "pxq-chip" + (deck === g ? " is-on" : ""), text: g.split("/")[2].replace(/^\d+-nr-(\d+)-(\d+)$/, "#$1–$2") });
          e.onclick = () => { deck = g; topic = ""; this.snd("click"); render(); }; });
      }
      topicRow.empty();
      const t = {}; inDeck(deck).forEach(c => { if (c.topic && !/ cards$/i.test(c.topic) && !/^Pok.mon \d+ to \d+/.test(c.topic)) t[c.topic] = (t[c.topic] || 0) + 1; });
      const keys = Object.keys(t); topicLabel.toggle(keys.length > 0); topicRow.toggle(keys.length > 0);
      if (!t[topic]) topic = "";
      const every = topicRow.createEl("button", { cls: "pxq-chip" + (!topic ? " is-on" : ""), text: `every topic · ${inDeck(deck).length}` });
      every.onclick = () => { topic = ""; this.snd("click"); render(); };
      keys.forEach(k => { const e = topicRow.createEl("button", { cls: "pxq-chip" + (topic === k ? " is-on" : ""), text: `${k} · ${t[k]}` });
        e.onclick = () => { topic = k; this.snd("click"); render(); }; });
    };
    ["flashcards", ...Object.keys(tops).sort()].forEach(k => {
      const e = grid.createEl("button", { cls: "pxq-tile" });
      e.createDiv({ cls: "pxq-tile-i", text: ICON[k] || "✦" });
      e.createDiv({ cls: "pxq-tile-n", text: NAME[k] || k });
      e.createDiv({ cls: "pxq-tile-c", text: `${k === "flashcards" ? this.cards.length : tops[k]} cards` });
      e.onclick = () => { deck = k === "flashcards" ? k : "flashcards/" + k; topic = ""; this.snd("click"); this.react("wow", `${NAME[k] || k}! good choice ✦`); render(); };
      tileOf[k] = e;
    });
    render();
    b.createDiv({ cls: "pxq-label", text: "③ how do i answer?" });
    const modes = b.createDiv("pxq-modes");
    const M = [["type", "⌨", "type it", "write the answer"], ["pick", "◉", "pick one", "choose from 4"], ["mix", "✦", "mix", "a bit of both"]];
    const mb = M.map(([k, i, t, d]) => {
      const e = modes.createEl("button", { cls: "pxq-mode" + (k === mode ? " is-on" : "") });
      e.createDiv({ cls: "pxq-mode-i", text: i }); const tx = e.createDiv(); tx.createDiv({ cls: "pxq-mode-t", text: t }); tx.createDiv({ cls: "pxq-mode-d", text: d });
      e.onclick = () => { mode = k; this.snd("click"); mb.forEach(x => x.toggleClass("is-on", x === e)); };
      return e;
    });
    const foot = b.createDiv("pxq-foot");
    const cnt = foot.createDiv("pxq-chips"); cnt.createSpan({ cls: "pxq-label pxq-inline", text: "④ how many?" });
    const cb = [5, 10, 20, 0].map(v => { const e = cnt.createEl("button", { cls: "pxq-chip" + (v === n ? " is-on" : ""), text: v ? String(v) : "all" });
      e.onclick = () => { n = v; this.snd("click"); cb.forEach(x => x.toggleClass("is-on", x === e)); }; return e; });
    const go = foot.createEl("button", { cls: "pxq-go pxq-start", text: "start ▶" });
    go.onclick = () => {
      Object.assign(s, { deck, topic, mode, count: n }); this.plugin.saveData(s);
      let pool = this.cards.filter(c => (c.deck === deck || c.deck.startsWith(deck + "/")) && (!topic || c.topic === topic));
      if (!pool.length) { this.react("sad", "no cards there yet..."); return; }
      pool = shuffle(pool.slice()); if (n) pool = pool.slice(0, n);
      this.snd("ok"); this.run(pool, mode, deck);
    };
  }

  /* ---- playing ---- */
  run(list, mode, deck) {
    this.q = { list, mode, deck, i: 0, right: 0, points: 0, streak: 0, best: 0, missed: [], results: [] };
    this.ask();
  }
  hud(b) {
    const Q = this.q;
    const h = b.createDiv("pxq-hud");
    this.buddy(h, "think", pick(CHEER.think));
    const mid = h.createDiv("pxq-hud-mid");
    const prog = mid.createDiv("pxq-prog");
    Q.list.forEach((_, j) => prog.createSpan({ cls: "pxq-seg " + (j < Q.i ? (Q.results[j] ? "is-ok" : "is-miss") : j === Q.i ? "is-now" : "") }));
    const stats = mid.createDiv("pxq-stats");
    stats.createSpan({ cls: "pxq-stat", text: `card ${Q.i + 1}/${Q.list.length}` });
    this.ptsEl = stats.createSpan({ cls: "pxq-stat pxq-pts", text: `★ ${Q.points}` });
    this.comboEl = stats.createSpan({ cls: "pxq-stat pxq-combo" + (Q.streak >= 2 ? " is-on" : ""), text: `combo ×${Q.streak}` });
  }
  ask() {
    const Q = this.q, card = Q.list[Q.i];
    const b = this.bar("✿ Quiz time");
    this.hud(b);
    const qbox = b.createDiv("pxq-q");
    if (card.topic && !/ cards$/i.test(card.topic)) qbox.createDiv({ cls: "pxq-q-topic", text: card.topic });
    const qt = qbox.createDiv(); this.md(qt, card.q);
    let how = Q.mode === "mix" ? (Math.random() < .5 ? "type" : "pick") : Q.mode;
    if (how === "type" && !typeable(card)) how = "pick";
    const area = b.createDiv("pxq-answer"); this.keyHandler = null;
    this.hints = 0;
    const done = (ok, typo, opt) => {
      area.addClass("is-done");
      Q.results[Q.i] = ok;
      if (ok) {
        Q.right++; Q.streak++; Q.best = Math.max(Q.best, Q.streak);
        const gain = Math.max(2, (typo ? 8 : 10) - this.hints * 3) + Math.min(10, (Q.streak - 1) * 2);
        Q.points += gain;
        this.float(opt || qbox, `+${gain}`);
        this.burst(opt || qbox, Q.streak >= 3 ? 18 : 10, Q.streak >= 3 ? ["heart", "spark", "star"] : ["heart", "spark"]);
        this.snd(Q.streak >= 3 ? "combo" : "ok");
        this.react(Q.streak >= 3 ? "wow" : "yay", Q.streak >= 3 ? `${Q.streak} in a row!! ✦` : pick(typo ? CHEER.typo : CHEER.ok));
      } else {
        Q.streak = 0; Q.missed.push(card); this.snd("miss"); this.react("sad", pick(["aw, next one!", "that's okay ♡", "we learn it now!"]));
        qbox.addClass("is-shake");
      }
      this.ptsEl.setText(`★ ${Q.points}`); this.comboEl.setText(`combo ×${Q.streak}`); this.comboEl.toggleClass("is-on", Q.streak >= 2);
      if (Q.streak >= 2) { this.comboEl.removeClass("is-pop"); void this.comboEl.offsetWidth; this.comboEl.addClass("is-pop"); }
      this.feedback(b, card, ok, typo);
    };
    if (how === "type") {
      area.createDiv({ cls: "pxq-hint", text: "type your answer, then press Enter" });
      const wrap = area.createDiv("pxq-inwrap");
      const inp = wrap.createEl("input", { type: "text", cls: "pxq-input", attr: { spellcheck: "false", autocomplete: "off", placeholder: "✎ ..." } });
      const peek = area.createDiv("pxq-peek");
      const row = area.createDiv("pxq-row");
      const key = card.keys.join(" & ");
      const hint = row.createEl("button", { cls: "pxq-small", text: "💡 hint" });
      hint.onclick = () => {
        if (area.hasClass("is-done")) return;
        this.hints++; this.snd("hint");
        const show = Math.min(key.length, Math.ceil(key.length * this.hints / 4));
        peek.setText(key.split("").map((ch, i) => i < show || ch === " " ? ch : "_").join(""));
        peek.addClass("is-on");
        this.react("think", this.hints >= 3 ? "that's a big hint! ♡" : "here's a little peek ✦");
        if (show >= key.length) hint.disabled = true;
        inp.focus();
      };
      const skip = row.createEl("button", { cls: "pxq-small", text: "i don't know" });
      const ok = row.createEl("button", { cls: "pxq-go", text: "check ✓" });
      const submit = () => { if (area.hasClass("is-done")) return; if (!inp.value.trim()) { inp.addClass("is-shake"); setTimeout(() => inp.removeClass("is-shake"), 350); return; }
        const r = checkTyped(inp.value, card); inp.addClass(r.ok ? "is-right" : "is-wrong"); inp.disabled = true; done(r.ok, r.typo, wrap); };
      ok.onclick = submit; skip.onclick = () => { if (!area.hasClass("is-done")) { inp.disabled = true; done(false, false, wrap); } };
      let lastLen = 0;
      inp.addEventListener("input", () => { if (inp.value.length > lastLen && Math.random() < .25) this.react("think"); lastLen = inp.value.length; });
      inp.addEventListener("keydown", e => { if (e.key === "Enter") { e.preventDefault(); submit(); } });
      setTimeout(() => inp.focus(), 30);
    } else {
      const same = this.cards.filter(c => c !== card && c.deck.split("/")[1] === card.deck.split("/")[1] && norm(c.a) !== norm(card.a));
      const sh = shapeOf(card);
      let pool = same.filter(c => shapeOf(c) === sh && (!card.topic || c.topic === card.topic));
      if (pool.length < 3) pool = same.filter(c => shapeOf(c) === sh);
      if (pool.length < 3) pool = same;
      pool = shuffle(pool.slice()).sort((x, y) => Math.abs(x.a.length - card.a.length) - Math.abs(y.a.length - card.a.length));
      const picks = []; const seen = new Set([norm(card.a)]);
      for (const c of pool.slice(0, 12)) { if (picks.length >= 3) break; if (!seen.has(norm(c.a))) { seen.add(norm(c.a)); picks.push(c.a); } }
      const opts = shuffle([card.a, ...picks]);
      area.createDiv({ cls: "pxq-hint", text: "pick one (or press 1–4)" });
      const grid = area.createDiv("pxq-opts");
      const els = opts.map((o, j) => {
        const e = grid.createEl("button", { cls: "pxq-opt" });
        e.style.animationDelay = (j * 70) + "ms";
        e.createSpan({ cls: "pxq-key", text: String(j + 1) });
        const t = e.createSpan("pxq-opt-t"); this.md(t, o);
        e.onclick = () => {
          if (area.hasClass("is-done")) return;
          const ok = o === card.a;
          els.forEach((x, k) => { if (opts[k] === card.a) x.addClass("is-right"); });
          if (!ok) e.addClass("is-wrong");
          done(ok, false, e);
        };
        return e;
      });
      this.keyHandler = ev => { const k = parseInt(ev.key); if (k >= 1 && k <= els.length && !area.hasClass("is-done")) { ev.preventDefault(); els[k - 1].click(); return true; } return false; };
    }
  }
  float(anchor, text) {
    const r = anchor.getBoundingClientRect(), box = this.modalEl.getBoundingClientRect();
    const f = this.modalEl.createDiv({ cls: "pxq-float", text });
    f.style.left = (r.left - box.left + r.width / 2) + "px"; f.style.top = (r.top - box.top) + "px";
    setTimeout(() => f.remove(), 1000);
  }
  feedback(b, card, ok, typo) {
    const f = b.createDiv("pxq-fb " + (ok ? "is-ok" : "is-miss"));
    f.createDiv({ cls: "pxq-fb-t", text: ok ? (typo ? "almost perfect, the exact answer:" : "the answer:") : pick(CHEER.miss) });
    const ans = f.createDiv("pxq-fb-a"); this.md(ans, card.a);
    const row = b.createDiv("pxq-row");
    const open = row.createEl("button", { cls: "pxq-small", text: "open card's note" });
    open.onclick = () => { this.app.workspace.openLinkText(card.file, "", true); };
    const last = this.q.i + 1 >= this.q.list.length;
    const next = row.createEl("button", { cls: "pxq-go", text: last ? "see score ✿" : "next ▶" });
    next.onclick = () => { this.snd("click"); this.q.i++; this.q.i < this.q.list.length ? this.ask() : this.end(); };
    setTimeout(() => next.focus(), 30);
    this.enterTimer = setTimeout(() => {
      this.onEnter = e => { if (e.key === "Enter") { e.preventDefault(); e.stopPropagation(); next.click(); } };
      this.contentEl.addEventListener("keydown", this.onEnter, true);
    }, 60);
  }
  end() {
    const Q = this.q, n = Q.list.length, pct = n ? Q.right / n : 0;
    const b = this.bar("✿ all done!");
    const sc = b.createDiv("pxq-score");
    const k = sc.createDiv("pxq-kitty pxq-kitty-big is-" + (pct >= .8 ? "wow" : pct >= .4 ? "yay" : "sad"));
    this.kitty = null;
    const right = sc.createDiv("pxq-score-r");
    right.createDiv({ cls: "pxq-score-rank", text: RANKS.find(r => pct >= r[0])[1] });
    const stars = right.createDiv("pxq-stars");
    const got = pct >= .9 ? 3 : pct >= .6 ? 2 : pct >= .3 ? 1 : 0;
    [0, 1, 2].forEach(i => { const st = stars.createSpan({ cls: "pxq-star" + (i < got ? " is-got" : "") }); st.style.animationDelay = (300 + i * 260) + "ms"; });
    const nums = right.createDiv("pxq-nums");
    [[`${Q.right}/${n}`, "right"], [`★ ${Q.points}`, "points"], [`×${Q.best}`, "best combo"]].forEach(([v, l]) => { const d = nums.createDiv("pxq-num"); d.createDiv({ cls: "pxq-num-v", text: v }); d.createDiv({ cls: "pxq-num-l", text: l }); });
    this.snd("end");
    if (got >= 2) setTimeout(() => this.burst(stars, 24, ["heart", "spark", "star", "note"]), 900);
    if (Q.missed.length) {
      b.createDiv({ cls: "pxq-label", text: `cards to practise (${Q.missed.length})` });
      const list = b.createDiv("pxq-missed");
      Q.missed.forEach(c => { const r = list.createDiv("pxq-miss"); const q = r.createDiv("pxq-miss-q"); this.md(q, c.q); const a = r.createDiv("pxq-miss-a"); this.md(a, c.a); });
    }
    const row = b.createDiv("pxq-row");
    if (Q.missed.length) { const again = row.createEl("button", { cls: "pxq-small", text: "practise missed ones" }); again.onclick = () => { this.snd("click"); this.run(shuffle(Q.missed.slice()), Q.mode, Q.deck); }; }
    const menu = row.createEl("button", { cls: "pxq-small", text: "new quiz" }); menu.onclick = () => { this.snd("click"); this.showStart(); };
    const close = row.createEl("button", { cls: "pxq-go", text: "close" }); close.onclick = () => this.close();
  }
}

module.exports = class PinxieQuiz extends Plugin {
  async onload() {
    this.settings = Object.assign({ deck: "flashcards", topic: "", mode: "mix", count: 10, sound: true }, await this.loadData());
    this.addCommand({ id: "start-quiz", name: "Start a flashcard quiz", callback: () => new QuizModal(this.app, this).open() });
    this.addRibbonIcon("help-circle", "Flashcard quiz", () => new QuizModal(this.app, this).open());
    this.registerObsidianProtocolHandler("pinxie-quiz", () => new QuizModal(this.app, this).open());
  }
  async loadCards() {
    const out = [];
    for (const f of this.app.vault.getMarkdownFiles()) {
      const deck = deckOf(this.app.metadataCache.getFileCache(f));
      if (!deck) continue;
      const text = await this.app.vault.cachedRead(f);
      let inCode = false, topic = "";
      for (const line of text.split("\n")) {
        if (/^\s*```/.test(line)) { inCode = !inCode; continue; }
        const h = !inCode && line.match(/^#{2,3}\s+(.*)/); if (h) { topic = h[1].trim(); continue; }
        if (inCode || !line.includes("::") || line.includes(":::")) continue;
        const i = line.indexOf("::"); const q = line.slice(0, i).trim(), a = line.slice(i + 2).replace(/<!--SR:.*?-->/, "").trim();
        if (!q || !a) continue;
        const card = { q, a, deck, topic, file: f.path };
        card.keys = keysOf(a);
        out.push(card);
      }
    }
    return out;
  }
};
