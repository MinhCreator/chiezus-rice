#!/usr/bin/env python3
"""Finds files for the launcher (Launcher.qml, Super+D). Only runs while the launcher is open and prints JSON lines.
  finder.py names VIEW WORDS...    files and folders by name: any word order, the ones you use come first
  finder.py inside WORDS...        files with these words in them (notes, code, PDF, Word), one line per find
  finder.py latest                 the files you opened or changed last, for the files galaxy
  finder.py look PATH              a picture, or the first lines, of one file
  finder.py apps PATH              the apps that can open it
VIEW: all | folders | photos | papers. Words such as "pdf", "photo" or "today" pick a kind by themselves.
What you opened: ~/.local/state/cute-launcher.json (written by Launcher.qml)."""
import hashlib, json, math, os, re, stat, subprocess, sys, time, unicodedata, urllib.parse, zipfile
from concurrent.futures import ThreadPoolExecutor

HOME = os.path.expanduser("~")
CACHE = os.path.join(os.environ.get("XDG_CACHE_HOME") or HOME + "/.cache", "cute", "find-text")
STATE = os.path.join(os.environ.get("XDG_STATE_HOME") or HOME + "/.local/state", "cute-launcher.json")
TAG = os.environ.get("FINDER_TAG", "")           # comes back with every line, so late answers to an old question are told apart
BURROW = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "burrow", "burrow.py")
SKIP = ["node_modules", "drive_c", "/go", "venv", "__pycache__", "site-packages"]
PHOTO = "png jpg jpeg webp gif svg bmp avif heic tif tiff cr2 cr3 nef arw dng psd".split()
FILM = "mp4 mkv webm mov avi m4v".split()
SONG = "mp3 wav flac ogg m4a opus".split()
PAPER = "pdf doc docx odt rtf txt md ppt pptx odp xls xlsx ods csv epub".split()
TEXT = "txt md csv tex org rst log ini conf cfg toml yaml yml json html css js ts py qml lua sh c h cpp rs go java".split()
KINDS = {}
for words, ext in (("pdf pdfs", ["pdf"]), ("photo photos picture pictures image images pic pics foto gambar", PHOTO), ("video videos movie film", FILM),
                   ("song songs audio lagu", SONG), ("doc docs word document documents dokumen", "doc docx odt rtf".split()), ("slides slide ppt powerpoint presentation presentasi", "ppt pptx odp".split()),
                   ("sheet sheets excel spreadsheet", "xls xlsx ods csv".split()), ("zip archive", "zip 7z rar tar gz xz zst".split()), ("notes markdown", ["md", "txt"]), ("folder folders directory", ["/"])):
    for w in words.split():
        KINDS[w] = ext
DAYS = {"today": 0, "yesterday": 1, "kemarin": 1, "recent": 6, "week": 6}


def out(o):
    if TAG:
        o = dict(o, t=TAG)
    print(json.dumps(o), flush=True)


def fold(s):
    return "".join(c for c in unicodedata.normalize("NFKD", s.lower()) if not unicodedata.combining(c))


def ext(p):
    return "/" if p.endswith("/") else os.path.splitext(p)[1][1:].lower()


def used():
    """path -> how much you use it (fades by half in two weeks)"""
    try:
        d = json.load(open(STATE))
    except (OSError, ValueError):
        return {}
    now = time.time() / 86400
    return {k: v[0] * 0.5 ** ((now - v[1]) / 14) for k, v in d.items() if k.startswith("/") and isinstance(v, list) and len(v) == 2}


def everything(*more):
    a = ["fd", "--color", "never"]
    for s in SKIP:
        a += ["-E", s]
    r = subprocess.run(a + list(more) + [".", HOME], capture_output=True)
    return r.stdout.decode("utf-8", "surrogateescape").split("\n")[:-1]


def row(p, note=None):
    try:
        st = os.stat(p)
    except OSError:
        return None
    d = stat.S_ISDIR(st.st_mode)
    p = p.rstrip("/")
    try:
        p.encode()
    except UnicodeEncodeError:              # a broken name can't travel as JSON
        return None
    r = {"p": p, "d": d, "s": 0 if d else st.st_size, "m": int(st.st_mtime * 1000)}
    if note is not None:
        r["note"] = note
    return r


def midnight(days):
    t = time.localtime()
    return time.mktime((t.tm_year, t.tm_mon, t.tm_mday - days, 0, 0, 0, 0, 0, -1))


def in_view(view, e):
    return view == "all" or (view == "folders" and e == "/") or (view == "photos" and (e in PHOTO or e in FILM)) or (view == "papers" and e in PAPER)


def score(words, name, where):
    """how well a name fits; every word must be somewhere, at least one of them in the name itself. 0 = no"""
    n, stem, total, hits = fold(name), None, 0, 0
    bits = re.split(r"[\s\-_.()\[\],]+", n)
    for w in words:
        if w in bits:
            total += 40
        elif any(b.startswith(w) for b in bits):
            total += 30
        elif w in n:
            total += 16
        elif w in where:
            total += 4
            continue
        else:
            return 0
        hits += 1
    if not hits:
        return 0
    q = " ".join(words)
    stem = os.path.splitext(n)[0]
    total = total / len(words)
    if stem == q or n == q:
        total += 60
    elif n.startswith(q):
        total += 25
    elif q in n:
        total += 12
    return total - min(12, len(n) / 12)


def names(view, words):
    words = [fold(w) for w in words]
    kinds = [w for w in words if w in KINDS]
    days = [w for w in words if w in DAYS]
    left = [w for w in words if w not in KINDS and w not in DAYS and not (days and w == "this")]
    ways = [(words, None, None)]                                    # the words as they are...
    if kinds or days:                                               # ...and "pdf invoice" as: a PDF called invoice
        ways.append((left, sum((KINDS[w] for w in kinds), []) or None, days[0] if days else None))
    mine, l = used(), []
    for p in everything():
        e, bare = ext(p), p.rstrip("/")
        if not in_view(view, e):
            continue
        name, where, best = os.path.basename(bare), None, 0
        for i, (ws, only, day) in enumerate(ways):
            if only and e not in only:
                continue
            if day and e == "/":
                continue
            if ws:
                if where is None:
                    where = fold(os.path.dirname(bare)[len(HOME):])
                s = score(ws, name, where)
                if not s:
                    continue
            else:
                s = 10
            if day:
                try:
                    m = os.stat(p).st_mtime
                except OSError:
                    continue
                if m < midnight(DAYS[day]) or (DAYS[day] == 1 and m >= midnight(0)):
                    continue
            best = max(best, s + 25 * i)
        if best:
            u = mine.get(bare, 0)
            l.append((best + (min(60, 24 + 18 * math.log(1 + u)) if u > 0.05 else 0) - bare.count("/") * 1.2, p))
    l.sort(key=lambda x: -x[0])
    top = []
    now = time.time() * 1000
    for s, p in l[:400] if left or not (kinds or days) else l:      # newer ones win between equals
        r = row(p)
        if r:
            top.append((s + 14 * 0.5 ** ((now - r["m"]) / 86400000 / 21), r))
    top.sort(key=lambda x: (-x[0], -x[1]["m"]))
    out({"items": [r for _, r in top[:40]]})


def words_of(p):
    """the text of a file, one long string ("" = none)"""
    e = ext(p)
    try:
        st = os.stat(p)
        if e in TEXT:
            return open(p, encoding="utf-8", errors="replace").read(3_000_000) if st.st_size < 20_000_000 else ""
        if st.st_size > 200_000_000:
            return ""
        t = os.path.join(CACHE, hashlib.sha1(("%s|%d|%d" % (p, st.st_mtime_ns, st.st_size)).encode("utf-8", "surrogateescape")).hexdigest())
        if os.path.exists(t):
            os.utime(t)
            return open(t, encoding="utf-8").read()
        if e == "pdf":
            s = subprocess.run(["pdftotext", "-q", "-l", "300", p, "-"], capture_output=True, timeout=20, stdin=subprocess.DEVNULL).stdout.decode("utf-8", "replace")
        else:
            with zipfile.ZipFile(p) as z:
                want = [n for n in z.namelist() if re.match(r"word/document\.xml|ppt/slides/slide\d+\.xml|content\.xml|xl/sharedStrings\.xml", n) and z.getinfo(n).file_size < 60_000_000]
                s = " ".join(re.sub(r"<[^>]+>", "", re.sub(r"</(?:w:p|a:p|text:p|si)>", "\n", z.read(n).decode("utf-8", "replace"))) for n in want)
            s = s.replace("&lt;", "<").replace("&gt;", ">").replace("&quot;", '"').replace("&apos;", "'").replace("&amp;", "&")
        tmp = t + ".%d.%d" % (os.getpid(), hash(p) & 0xffff)
        with open(os.open(tmp, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600), "w", encoding="utf-8") as f:
            f.write(s)
        os.replace(tmp, t)
        return s
    except (OSError, ValueError, KeyError, NotImplementedError, RuntimeError, zipfile.BadZipFile, subprocess.TimeoutExpired):
        return ""


def bit(s, at, n):
    """the words around a find, on one line"""
    a, b = max(0, at - 28), min(len(s), at + n + 60)
    t = re.sub(r"\s+", " ", s[a:b]).strip()
    return ("..." if a else "") + t + ("..." if b < len(s) else "")


def inside(words):
    q = " ".join(words)
    if len(q) < 3:
        return out({"done": 0})
    os.makedirs(CACHE, mode=0o700, exist_ok=True)
    old = time.time() - 60 * 86400                                  # text of files that are gone or changed
    for f in os.scandir(CACHE):
        if f.stat().st_mtime < old:
            os.unlink(f.path)
    exact = re.compile(r"\s+".join(map(re.escape, words)), re.I)
    each = [re.compile(re.escape(w), re.I) for w in words]
    exts = TEXT + ["pdf", "docx", "pptx", "xlsx", "odt", "odp", "ods"]
    files = [p for p in everything("-t", "f", *sum((["-e", e] for e in exts), []))]
    mine = used()

    def rank(p):                                                    # your own papers and notes before code
        e = ext(p)
        return (-min(1, mine.get(p, 0)), 0 if e in PAPER and e != "csv" else 1, p.count("/"))
    files.sort(key=rank)

    def check(p):
        s = words_of(p)
        m = exact.search(s)
        if m:
            return p, bit(s, m.start(), m.end() - m.start())
        if len(words) > 1:
            l = [r.search(s) for r in each]
            if all(l):
                return p, bit(s, l[0].start(), len(words[0]))
        return None
    n = 0
    with ThreadPoolExecutor(4) as pool:
        for f in pool.map(check, files):
            r = f and row(*f)
            if r:
                out(r)
                n += 1
                if n >= 40:
                    pool.shutdown(wait=False, cancel_futures=True)
                    break
    out({"done": n})


def latest():
    """what you opened from here or in other apps, then what changed last in the usual places"""
    when, skip = {}, tuple(HOME + "/" + s for s in (".cache/", ".local/", ".config/"))
    try:
        for k, v in json.load(open(STATE)).items():
            if k.startswith("/") and isinstance(v, list) and len(v) == 2:
                when[k] = v[1] * 86400
    except (OSError, ValueError):
        pass
    try:
        import xml.etree.ElementTree as ET
        for b in ET.parse(os.path.join(os.environ.get("XDG_DATA_HOME") or HOME + "/.local/share", "recently-used.xbel")).getroot().iter("bookmark"):
            u, t = b.get("href", ""), b.get("visited") or b.get("modified") or ""
            if u.startswith("file:///") and t:
                import calendar
                f = urllib.parse.unquote(u[7:])
                when[f] = max(when.get(f, 0), calendar.timegm(time.strptime(t[:19], "%Y-%m-%dT%H:%M:%S")))
    except (OSError, ValueError, ET.ParseError):
        pass
    places = [d for d in (HOME + "/" + n for n in ("Downloads", "Documents", "Pictures", "Desktop", "Videos", "Music")) if os.path.isdir(d)]
    if places:
        a = ["fd", "--color", "never", "-t", "f", "--changed-within", "30d"]
        for s in SKIP:
            a += ["-E", s]
        for p in subprocess.run(a + [".", *places], capture_output=True).stdout.decode("utf-8", "surrogateescape").split("\n")[:-1]:
            try:
                when[p] = max(when.get(p, 0), os.stat(p).st_mtime)
            except OSError:
                pass
    l, dirs = [], {}
    for p, _ in sorted(when.items(), key=lambda x: -x[1]):
        if p.startswith(skip) or (p.startswith("/tmp/") and not p.startswith(HOME + "/")) or re.search(r"\.(part|crdownload|tmp|lock)$", p) or os.path.isdir(p):
            continue
        d = os.path.dirname(p)
        if dirs.get(d, 0) >= 3:                                     # thirty new photos in one folder shouldn't fill the sky
            continue
        r = row(p)
        if r:
            dirs[d] = dirs.get(d, 0) + 1
            l.append(r)
            if len(l) == 8:
                break
    with ThreadPoolExecutor(4) as pool:
        for r, t in zip(l, pool.map(lambda r: thumb(r["p"], 256), l)):
            r["pic"] = t
    out({"items": l})


def thumb(p, size):
    e = ext(p)
    if e in ("png", "jpg", "jpeg", "webp", "gif", "svg", "bmp"):
        return p
    if e != "pdf" and e not in FILM or not os.path.exists(BURROW):
        return ""
    try:
        r = subprocess.run([sys.executable, BURROW, "thumb", p, str(size)], capture_output=True, text=True, timeout=15, stdin=subprocess.DEVNULL)
        return json.loads(r.stdout.strip().split("\n")[-1]).get("thumb", "")
    except (OSError, ValueError, subprocess.TimeoutExpired):
        return ""


def look(p):
    r = {"p": p, "pic": "", "text": "", "n": -1}
    if os.path.isdir(p):
        try:
            l = sorted((f for f in os.scandir(p) if not f.name.startswith(".")), key=lambda f: (not f.is_dir(), f.name.lower()))
            r["n"], r["text"] = len(l), "\n".join(f.name for f in l[:9])
        except OSError:
            pass
        return out(r)
    r["pic"] = thumb(p, 640)
    e = ext(p)
    if not r["pic"]:
        if e in ("docx", "pptx", "xlsx", "odt", "odp", "ods"):
            os.makedirs(CACHE, mode=0o700, exist_ok=True)
            s = words_of(p)
        else:
            try:
                b = open(p, "rb").read(6000)
                s = "" if b"\0" in b else b.decode("utf-8", "replace")
            except OSError:
                s = ""
        if e == "md":
            s = re.sub(r"\A---\n.*?\n---\n", "", s, flags=re.S)
        r["text"] = "\n".join([x.rstrip()[:120] for x in s.split("\n") if x.strip()][:12])
    out(r)


if __name__ == "__main__":
    a = sys.argv[1:]
    try:
        if a[:1] == ["names"] and len(a) > 2:
            names(a[1], a[2:])
        elif a[:1] == ["inside"] and len(a) > 1:
            inside(a[1:])
        elif a[:1] == ["latest"]:
            latest()
        elif a[:1] == ["apps"] and len(a) == 2:                     # Burrow's worker knows them
            sys.stdout.flush()
            os.execv(sys.executable, [sys.executable, BURROW, "apps", a[1]])
        elif a[:1] == ["look"] and len(a) == 2:
            look(a[1])
        else:
            print(__doc__)
    except BrokenPipeError:
        pass
