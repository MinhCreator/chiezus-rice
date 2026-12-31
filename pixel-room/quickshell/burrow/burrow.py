#!/usr/bin/env python3
"""Burrow's worker: the real file jobs behind my pixel file manager.

Every command prints JSON lines. Long jobs print {"p": 0..1, "f": "name"} while working, and every command ends
with one line {"ok": true, ...} or {"ok": false, "err": "..."}.

  copy DEST SRC...          move DEST SRC...        link DEST SRC...        dup SRC...
  clash DEST SRC...         (which names are taken there)      place copy|move DEST HOWS SRC...   (HOWS: a letter per SRC, r replace / s skip / . keep both)
  pairs FROM TO...          (move each one; used for undo/redo and renames)
  trash SRC...              restore TRASHNAME...    untrash ORIGPATH...     delete SRC...      empty      trashlist
  mkdir PATH                touch PATH              template TEMPLATE DESTDIR
  compress OUT SRC...       (OUT ends in .zip, .tar.gz, .tar.xz, .tar.zst or .7z)
  extract ARCHIVE DESTDIR [pw]   (DESTDIR "-" = a new folder next to the archive; pw = its password is on stdin. A locked one without it answers needpw)
  size PATH...              sum PATH               info PATH               chmod PATH OCTAL
  search ROOT QUERY HIDDEN(0/1) CONTENT(0/1)      jump WORDS...       look PATH       lived DIR HIDDEN SINCE
  pic small|half|left|right|jpg|png|webp SRC...   join OUT.pdf SRC...             twins DIR HIDDEN          dusty DIR HIDDEN
  apps PATH                 setdefault PATH DESKTOPID
  drives                    mount DEV               unmount DEV             eject DEV        unlock DEV (password on stdin)
  tidyplan DIR              usage DIR
  netlist                   netmount JSON (password on stdin)            netumount MOUNTPOINT
  recent                    tags PATH...            settags TAGS(comma) PATH...
  stat PATH...              thumb PATH [SIZE]         (makes a freedesktop thumbnail for videos and PDFs, prints its path)
"""
import errno, hashlib, json, os, re, shutil, signal, stat, subprocess, sys, tempfile, time, urllib.parse, pwd, grp
from datetime import datetime

HOME = os.path.expanduser("~")
TRASH = os.environ.get("BURROW_TRASH") or os.path.join(os.environ.get("XDG_DATA_HOME", HOME + "/.local/share"), "Trash")
last = [0.0]


def out(**k):
    print(json.dumps(k), flush=True)


def prog(p, f="", force=False):
    t = time.monotonic()
    if force or t - last[0] > 0.08:
        last[0] = t
        out(p=round(max(0.0, min(1.0, p)), 4), f=f)


def unique(d, name):
    """name, or "name (2).ext", "name (3).ext"... so nothing is ever overwritten."""
    if not os.path.lexists(os.path.join(d, name)):
        return os.path.join(d, name)
    base, ext = name, ""
    if not name.startswith(".") and "." in name:
        base, ext = name.rsplit(".", 1)
        ext = "." + ext
        if base.endswith(".tar"):
            base, ext = base[:-4], ".tar" + ext
    i = 2
    while os.path.lexists(os.path.join(d, f"{base} ({i}){ext}")):
        i += 1
    return os.path.join(d, f"{base} ({i}){ext}")


def total_size(paths):
    n = 0
    for p in paths:
        if os.path.islink(p) or not os.path.isdir(p):
            try:
                n += os.lstat(p).st_size
            except OSError:
                pass
            continue
        for r, ds, fs in os.walk(p):
            for f in fs:
                try:
                    n += os.lstat(os.path.join(r, f)).st_size
                except OSError:
                    pass
    return n


class Copier:
    def __init__(self, srcs):
        self.total = max(1, total_size(srcs))
        self.done = 0

    def file(self, a, b):
        if os.path.islink(a):
            os.symlink(os.readlink(a), b)
            return
        with open(a, "rb") as i, open(b, "wb") as o:
            while True:
                buf = i.read(1 << 20)
                if not buf:
                    break
                o.write(buf)
                self.done += len(buf)
                prog(self.done / self.total, os.path.basename(a))
        try:
            shutil.copystat(a, b)
        except OSError:
            pass

    def tree(self, a, b):
        if os.path.isdir(a) and not os.path.islink(a):
            os.makedirs(b)
            for e in sorted(os.listdir(a)):
                self.tree(os.path.join(a, e), os.path.join(b, e))
            try:
                shutil.copystat(a, b)
            except OSError:
                pass
        else:
            self.file(a, b)


def inside(child, parent):
    c, p = os.path.realpath(child), os.path.realpath(parent)
    return c == p or c.startswith(p.rstrip("/") + "/")


def cmd_copy(dest, srcs, move=False):
    made, frm = [], []
    if not os.path.isdir(dest):
        return out(ok=False, err="that place isn't a folder")
    for s in srcs:
        if os.path.isdir(s) and inside(dest, s):
            return out(ok=False, err=f"can't put “{os.path.basename(s)}” inside itself")
    cp = Copier([] if move else srcs)
    moving_total = max(1, len(srcs))
    for k, s in enumerate(srcs):
        s = s.rstrip("/") or "/"
        if not os.path.lexists(s):
            continue
        if move and os.path.dirname(s) == os.path.realpath(dest):
            continue                                   # already there
        t = unique(dest, os.path.basename(s))
        if move:
            try:
                os.rename(s, t)
            except OSError:                            # another drive: copy, then remove
                c2 = Copier([s])
                c2.tree(s, t)
                if os.path.isdir(s) and not os.path.islink(s):
                    shutil.rmtree(s)
                else:
                    os.remove(s)
            prog((k + 1) / moving_total, os.path.basename(s))
        else:
            cp.tree(s, t)
        made.append(t)
        frm.append(s)
    prog(1, "", True)
    out(ok=True, made=made, frm=frm)


def cmd_link(dest, srcs):
    made = []
    for s in srcs:
        t = unique(dest, os.path.basename(s.rstrip("/")))
        os.symlink(s, t)
        made.append(t)
    out(ok=True, made=made)


def cmd_dup(srcs):
    made = []
    cp = Copier(srcs)
    for s in srcs:
        d, n = os.path.split(s.rstrip("/"))
        base, ext = (n.rsplit(".", 1) + [""])[:2] if ("." in n and not n.startswith(".")) else (n, "")
        t = unique(d, f"{base} copy" + ("." + ext if ext else ""))
        cp.tree(s, t)
        made.append(t)
    out(ok=True, made=made)


def cmd_pairs(r):
    """FROM TO FROM TO... or one JSON list of [from, to]"""
    done = []
    for a, b in json.loads(r[0]) if len(r) == 1 else zip(r[::2], r[1::2]):
        if not os.path.lexists(a):
            continue
        if os.path.lexists(b) and os.path.realpath(a) != os.path.realpath(b):
            if a.lower() != b.lower():
                return out(ok=False, err=f"“{os.path.basename(b)}” already exists there", done=done)
        os.makedirs(os.path.dirname(b), exist_ok=True)
        try:
            os.rename(a, b)
        except OSError:
            shutil.move(a, b)
        done.append([a, b])
    out(ok=True, done=done)


# ---------- trash (freedesktop spec, home trash)
def into_trash(s):
    """one thing into the Trash; gives back its name there. From another drive it's carried over, so it can always be put back"""
    os.makedirs(TRASH + "/files", exist_ok=True)
    os.makedirs(TRASH + "/info", exist_ok=True)
    s = os.path.abspath(s)
    t = unique(TRASH + "/files", os.path.basename(s))
    info = TRASH + "/info/" + os.path.basename(t) + ".trashinfo"
    with open(info, "w") as f:
        f.write("[Trash Info]\nPath=%s\nDeletionDate=%s\n" % (urllib.parse.quote(s), datetime.now().strftime("%Y-%m-%dT%H:%M:%S")))
    try:
        try:
            os.rename(s, t)
        except OSError as e:
            if e.errno != errno.EXDEV:
                raise
            if total_size([s]) > shutil.disk_usage(TRASH).free * 0.8:
                raise RuntimeError("the old “%s” doesn't fit in the Trash" % os.path.basename(s))
            Copier([s]).tree(s, t)
    except BaseException:
        rm(t)                                          # s is still whole here
        os.remove(info)
        raise
    if os.path.lexists(s):
        rm(s)
    try:
        os.remove(TRASH + "/directorysizes")
    except OSError:
        pass
    return os.path.basename(t)


def cmd_trash(srcs):
    os.makedirs(TRASH + "/files", exist_ok=True)
    os.makedirs(TRASH + "/info", exist_ok=True)
    got = []
    for k, s in enumerate(srcs):
        s = os.path.abspath(s.rstrip("/"))
        if not os.path.lexists(s):
            continue
        n = os.path.basename(s)
        t = unique(TRASH + "/files", n)
        tn = os.path.basename(t)
        with open(TRASH + "/info/" + tn + ".trashinfo", "w") as f:
            f.write("[Trash Info]\nPath=%s\nDeletionDate=%s\n" % (urllib.parse.quote(s), datetime.now().strftime("%Y-%m-%dT%H:%M:%S")))
        try:
            os.rename(s, t)
        except OSError:
            r = subprocess.run(["gio", "trash", s], capture_output=True, text=True)
            os.remove(TRASH + "/info/" + tn + ".trashinfo")
            if r.returncode:
                return out(ok=False, err=r.stderr.strip() or "couldn't move to Trash", got=got)
            continue
        got.append([s, tn])
        prog((k + 1) / len(srcs), n)
    try:
        os.remove(TRASH + "/directorysizes")
    except OSError:
        pass
    out(ok=True, got=got)


def trashinfo(tn):
    p = TRASH + "/info/" + tn + ".trashinfo"
    orig, when = "", ""
    try:
        for l in open(p):
            if l.startswith("Path="):
                orig = urllib.parse.unquote(l[5:].strip())
            elif l.startswith("DeletionDate="):
                when = l[13:].strip()
    except OSError:
        pass
    return orig, when


def cmd_trashlist():
    items = []
    d = TRASH + "/files"
    for n in sorted(os.listdir(d)) if os.path.isdir(d) else []:
        o, w = trashinfo(n)
        items.append({"name": n, "orig": o, "when": w})
    out(ok=True, items=items)


def cmd_restore(names):
    back = []
    for n in names:
        o, _ = trashinfo(n)
        if not o:
            continue
        os.makedirs(os.path.dirname(o), exist_ok=True)
        t = unique(os.path.dirname(o), os.path.basename(o))
        try:
            os.rename(TRASH + "/files/" + n, t)
        except OSError as e:
            if e.errno != errno.EXDEV:
                raise
            try:                                       # it came from another drive: carry it back there
                Copier([TRASH + "/files/" + n]).tree(TRASH + "/files/" + n, t)
            except BaseException:
                rm(t)
                raise
            rm(TRASH + "/files/" + n)
        try:
            os.remove(TRASH + "/info/" + n + ".trashinfo")
        except OSError:
            pass
        back.append(t)
    out(ok=True, back=back)


def cmd_untrash(origs):
    want = set(os.path.abspath(o) for o in origs)
    best = {}
    d = TRASH + "/files"
    for n in os.listdir(d) if os.path.isdir(d) else []:
        o, w = trashinfo(n)
        if o in want and (o not in best or w > best[o][1]):
            best[o] = (n, w)
    cmd_restore([v[0] for v in best.values()])


def rm(p):
    if os.path.isdir(p) and not os.path.islink(p):
        shutil.rmtree(p)
    elif os.path.lexists(p):
        os.remove(p)


def cmd_delete(srcs):
    for k, s in enumerate(srcs):
        rm(s)
        if s.startswith(TRASH + "/files/"):
            try:
                os.remove(TRASH + "/info/" + os.path.basename(s) + ".trashinfo")
            except OSError:
                pass
        prog((k + 1) / len(srcs), os.path.basename(s))
    out(ok=True)


def cmd_empty():
    for sub in ("files", "info"):
        d = TRASH + "/" + sub
        for n in os.listdir(d) if os.path.isdir(d) else []:
            rm(os.path.join(d, n))
    try:
        os.remove(TRASH + "/directorysizes")
    except OSError:
        pass
    out(ok=True)


# ---------- make things
def cmd_mkdir(p):
    t = unique(os.path.dirname(p), os.path.basename(p))
    os.makedirs(t)
    out(ok=True, made=[t])


def cmd_touch(p):
    t = unique(os.path.dirname(p), os.path.basename(p))
    open(t, "x").close()
    out(ok=True, made=[t])


def cmd_words(dest, text):                # words dropped on a folder (a note from the clipboard board, a line from a page)
    n = re.sub(r'[\x00-\x1f/\\:*?"<>|]+', " ", text.strip().split("\n")[0]).strip(" .")[:40].strip() or "words"
    t = unique(dest, n + ".txt")
    with open(t, "x", encoding="utf-8") as f: f.write(text)
    out(ok=True, made=[t])


def cmd_template(tpl, dest):
    t = unique(dest, os.path.basename(tpl))
    Copier([tpl]).tree(tpl, t)
    out(ok=True, made=[t])


def run(cmd, cwd=None):
    # no stdin: a tool that wants to ask something must fail, not wait forever (that would hold up every job behind it)
    r = subprocess.run(cmd, stdin=subprocess.DEVNULL, capture_output=True, text=True, cwd=cwd)
    if r.returncode:
        raise RuntimeError((r.stderr or r.stdout).strip().splitlines()[-1] if (r.stderr or r.stdout).strip() else "it didn't work")


def cmd_compress(dest, srcs):
    d = os.path.dirname(srcs[0])
    names = [os.path.relpath(s, d) for s in srcs]
    t = unique(os.path.dirname(dest), os.path.basename(dest))
    prog(0.05, os.path.basename(t), True)
    if t.endswith(".zip"):
        run(["bsdtar", "-a", "-cf", t, "--", *names], d)
    elif t.endswith(".7z"):
        run(["7z", "a", "-y", t, "--", *names], d)
    else:
        run(["tar", "-caf", t, "--", *names], d)
    out(ok=True, made=[t])


def locked(arc):
    """does this zip / 7z / rar need a password?"""
    r = subprocess.run(["7z", "l", "-slt", "-p", "--", arc], stdin=subprocess.DEVNULL, capture_output=True, text=True, errors="replace")
    return "\nEncrypted = +" in r.stdout or "encrypted archive" in r.stdout + r.stderr


def un7z(what, arc, pw):
    """7z with the password on stdin, so it never shows in the process list; True = it worked, False = wrong password"""
    r = subprocess.run(["7z", *what, "-y", "--", arc], input=pw + "\n", capture_output=True, text=True, errors="replace")
    if r.returncode == 0:
        return True
    t = r.stdout + r.stderr
    if "Wrong password" in t:
        return False
    raise RuntimeError(next((x for x in t.splitlines() if x.startswith("ERROR")), "it didn't work"))


def cmd_extract(arc, dest, ask=""):
    pw = sys.stdin.readline().rstrip("\n") if ask == "pw" else None
    if pw is None and arc.lower().endswith((".zip", ".7z", ".rar")) and locked(arc):
        return out(ok=False, needpw=True, err="“%s” needs a password" % os.path.basename(arc))
    n = os.path.basename(arc)
    stem = n
    for e in (".tar.gz", ".tar.xz", ".tar.zst", ".tar.bz2", ".tgz", ".zip", ".7z", ".rar", ".tar", ".gz", ".xz", ".zst", ".bz2"):
        if n.lower().endswith(e):
            stem = n[: -len(e)]
            break
    if dest == "-":
        dest = unique(os.path.dirname(arc), stem)
    fresh = not os.path.lexists(dest)
    os.makedirs(dest, exist_ok=True)
    prog(0.05, n, True)
    good = False
    try:
        if pw is not None:
            # a wrong password writes empty files: try it out first when the folder already has things in it
            good = (fresh or un7z(["t"], arc, pw)) and un7z(["x", "-o" + dest], arc, pw)
        else:
            if n.lower().endswith((".7z", ".rar")):
                run(["7z", "x", "-y", "-o" + dest, arc])
            else:
                run(["bsdtar", "-xf", arc, "-C", dest])
            good = True
    finally:
        if fresh and not good:
            shutil.rmtree(dest, ignore_errors=True)         # don't leave a half-made folder behind
    if not good:
        return out(ok=False, needpw=True, wrong=True, err="that password didn't open “%s”" % n)
    out(ok=True, made=[dest])


# ---------- look at things
def cmd_size(paths):
    b = f = d = 0
    for p in paths:
        if os.path.isdir(p) and not os.path.islink(p):
            for r, ds, fs in os.walk(p):
                d += len(ds)
                for x in fs:
                    f += 1
                    try:
                        b += os.lstat(os.path.join(r, x)).st_size
                    except OSError:
                        pass
        else:
            f += 1
            try:
                b += os.lstat(p).st_size
            except OSError:
                pass
    out(ok=True, bytes=b, files=f, dirs=d)


def cmd_sum(p):
    h = [hashlib.md5(), hashlib.sha1(), hashlib.sha256()]
    size = max(1, os.path.getsize(p))
    n = 0
    with open(p, "rb") as f:
        while True:
            buf = f.read(1 << 20)
            if not buf:
                break
            for x in h:
                x.update(buf)
            n += len(buf)
            prog(n / size, os.path.basename(p))
    out(ok=True, md5=h[0].hexdigest(), sha1=h[1].hexdigest(), sha256=h[2].hexdigest())


def mime(p):
    try:
        import gi
        gi.require_version("Gio", "2.0")
        from gi.repository import Gio
        i = Gio.File.new_for_path(p).query_info("standard::content-type,standard::description", 0, None)
        return i.get_content_type(), i.get_attribute_string("standard::description") or ""
    except Exception:
        r = subprocess.run(["file", "-b", "--mime-type", p], capture_output=True, text=True)
        return r.stdout.strip(), ""


def cmd_info(p):
    st = os.lstat(p)
    m, desc = mime(p)
    try:
        owner = pwd.getpwuid(st.st_uid).pw_name
    except KeyError:
        owner = str(st.st_uid)
    try:
        group = grp.getgrgid(st.st_gid).gr_name
    except KeyError:
        group = str(st.st_gid)
    birth = getattr(st, "st_birthtime", 0)
    if not birth:
        try:
            r = subprocess.run(["stat", "-c", "%W", p], capture_output=True, text=True)
            birth = int(r.stdout.strip() or 0)
        except Exception:
            birth = 0
    out(ok=True, mime=m, desc=desc, mode=stat.S_IMODE(st.st_mode), owner=owner, group=group, mine=st.st_uid == os.getuid(),
        link=os.readlink(p) if os.path.islink(p) else "", size=st.st_size, mtime=st.st_mtime, atime=st.st_atime, birth=birth,
        writable=os.access(os.path.dirname(p) or "/", os.W_OK))


def cmd_chmod(p, mode):
    os.chmod(p, int(mode, 8))
    out(ok=True)


def entry(p):
    try:
        st = os.stat(p)
        return {"p": p, "d": stat.S_ISDIR(st.st_mode), "s": st.st_size, "m": st.st_mtime * 1000}
    except OSError:
        return None


def cmd_ls(d, hidden):
    """one folder's contents (Burrow uses this where Qt's folder loader can't go: paths with '#')"""
    l = []
    try:
        with os.scandir(d) as it:
            for x in it:
                if hidden != "1" and x.name.startswith("."):
                    continue
                try:
                    st = x.stat()
                except OSError:
                    try:
                        st = x.stat(follow_symlinks=False)
                    except OSError:
                        continue
                l.append({"n": x.name, "d": stat.S_ISDIR(st.st_mode), "s": st.st_size, "m": st.st_mtime * 1000})
    except OSError as e:
        return out(ok=False, err=e.strerror or "can't look inside")
    out(ok=True, items=l)


def cmd_stat(paths):
    out(ok=True, items=[e for e in map(entry, paths) if e])


def search_plain(root, q, hidden, content):
    n = 0
    if content == "1":
        cmd = (["rg", "-l", "-i", "--max-count", "1", "-F", q, "."] + (["--hidden"] if hidden == "1" else [])) if shutil.which("rg") else \
              ["grep", "-rIlis", "-F", "--exclude-dir=.[!.]*" if hidden != "1" else "--exclude-dir=.git", "--", q, "."]
    else:
        cmd = ["fd", "-i", "-F", "--color", "never", "--absolute-path", q, root] + (["-H"] if hidden == "1" else [])
    p = subprocess.Popen(cmd, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True, cwd=root)
    batch = []
    for line in p.stdout:
        e = entry(os.path.normpath(os.path.join(root, line.rstrip("\n").rstrip("/"))))
        if not e:
            continue
        batch.append(e)
        n += 1
        if len(batch) >= 50:
            out(found=batch)
            batch = []
        if n >= 3000:
            p.kill()
            break
    if batch:
        out(found=batch)
    out(ok=True, n=n, more=n >= 3000)


def cmd_apps(p):
    import gi
    gi.require_version("Gio", "2.0")
    from gi.repository import Gio
    m, desc = mime(p)
    d = Gio.AppInfo.get_default_for_type(m, False)
    seen, l = set(), []
    for a in ([d] if d else []) + list(Gio.AppInfo.get_recommended_for_type(m)) + list(Gio.AppInfo.get_all_for_type(m)):
        if a is None or a.get_id() in seen:
            continue
        seen.add(a.get_id())
        fn = a.get_filename() if hasattr(a, "get_filename") else ""
        l.append({"id": a.get_id(), "name": a.get_display_name(), "file": fn or "", "default": bool(d and a.get_id() == d.get_id())})
    others = []
    for a in Gio.AppInfo.get_all():
        if a.get_id() in seen or not a.should_show():
            continue
        others.append({"id": a.get_id(), "name": a.get_display_name(), "file": a.get_filename() or "", "default": False})
    others.sort(key=lambda x: x["name"].lower())
    out(ok=True, mime=m, desc=desc, apps=l, others=others)


def cmd_setdefault(p, app):
    m, _ = mime(p)
    run(["xdg-mime", "default", app, m])
    out(ok=True, mime=m)


# ---------- drives
def lsblk():
    r = subprocess.run(["lsblk", "-J", "-b", "-o", "NAME,PATH,LABEL,SIZE,FSTYPE,MOUNTPOINT,TYPE,RM,HOTPLUG,UUID"], capture_output=True, text=True)
    return json.loads(r.stdout).get("blockdevices", [])


def cmd_drives():
    l = []

    def walk(devs, removable=False):
        for d in devs:
            rem = removable or d.get("rm") or d.get("hotplug")
            fs = d.get("fstype") or ""
            mp = d.get("mountpoint") or ""
            if d.get("type") in ("part", "crypt", "disk") and fs and fs not in ("swap",) and not mp.startswith("[") and mp not in ("/",):
                size = int(d.get("size") or 0)
                if mp or rem or fs == "crypto_LUKS" or size >= (1 << 30 if d.get("label") else 4 << 30):
                    free = 0
                    if mp:
                        try:
                            s = os.statvfs(mp)
                            free = s.f_bavail * s.f_frsize
                        except OSError:
                            pass
                    if not (fs == "crypto_LUKS" and d.get("children")):
                        l.append({"dev": d["path"], "label": d.get("label") or (os.path.basename(mp) if mp else "") or f"{size / 1e9:.0f} GB drive",
                                  "fs": fs, "mp": mp, "size": size, "free": free, "removable": bool(rem), "locked": fs == "crypto_LUKS"})
            walk(d.get("children") or [], rem)

    walk(lsblk())
    out(ok=True, drives=l)


HELPER = "/usr/local/bin/burrow-drive"      # root helper for REMOVABLE drives, no password (system/49-burrow-drives.rules)


def removable(dev):
    res = []

    def walk(ds, rem):
        for d in ds:
            r = rem or bool(d.get("rm")) or bool(d.get("hotplug"))
            if d["path"] == dev:
                res.append(r)
            walk(d.get("children") or [], r)

    walk(lsblk(), False)
    return bool(res and res[0])


def helped(what, dev):
    """run the no-password helper if it is installed and the drive is removable; None = not for the helper"""
    if not (os.access(HELPER, os.X_OK) and removable(dev)):
        return None
    return subprocess.run(["pkexec", HELPER, what, dev], capture_output=True, text=True)


def find_dev(dev):
    res = {}

    def walk(ds, parent=None):
        for d in ds:
            if d["path"] == dev:
                res["d"], res["parent"] = d, parent
            walk(d.get("children") or [], d)

    walk(lsblk())
    return res.get("d"), res.get("parent")


def cmd_mount(dev):
    d, _ = find_dev(dev)
    if not d:
        return out(ok=False, err="that drive is gone")
    h = helped("mount", dev)
    if h is not None:
        if h.returncode:
            return out(ok=False, err=(h.stderr.strip().splitlines() or ["couldn't open the drive"])[-1])
        return out(ok=True, mp=h.stdout.strip())
    elif len(sys.argv) > 3 and sys.argv[3] == "auto":
        return out(ok=False, err="not removable")       # automount never asks for a password
    user = pwd.getpwuid(os.getuid()).pw_name
    label = (d.get("label") or d.get("uuid") or os.path.basename(dev)).replace("/", "_")
    mp = f"/run/media/{user}/{label}"
    fs = d.get("fstype") or ""
    opts = "rw,nosuid,nodev,relatime"
    if fs in ("vfat", "exfat", "ntfs", "ntfs3"):
        opts += f",uid={os.getuid()},gid={os.getgid()}"
        if fs == "ntfs":
            fs = "ntfs3"
    r = subprocess.run(["pkexec", "sh", "-c", 'mkdir -p "$1" && mount -t "$2" -o "$3" "$4" "$1"', "sh", mp, fs, opts, dev], capture_output=True, text=True)
    if r.returncode:
        return out(ok=False, err=(r.stderr.strip().splitlines() or ["couldn't open the drive"])[-1])
    out(ok=True, mp=mp)


def cmd_unmount(dev):
    d, parent = find_dev(dev)
    mp = d.get("mountpoint") if d else ""
    r = helped("unmount", dev)
    if r is None:
        r = subprocess.run(["pkexec", "sh", "-c", 'umount "$1" && { [ -z "$2" ] || rmdir "$2" 2>/dev/null; true; }', "sh", dev, mp or ""], capture_output=True, text=True)
    if r.returncode:
        return out(ok=False, err=(r.stderr.strip().splitlines() or ["something is still using it"])[-1])
    if d and d.get("type") == "crypt":
        subprocess.run(["pkexec", "cryptsetup", "close", d["name"]], capture_output=True)
    out(ok=True)


def cmd_eject(dev):
    d, parent = find_dev(dev)
    disk = dev
    for x in lsblk():
        def has(n):
            return n["path"] == dev or any(has(c) for c in n.get("children") or [])
        if has(x):
            disk = x["path"]
    r = helped("eject", dev)
    if r is None:
        r = subprocess.run(["pkexec", "sh", "-c", 'for m in $(lsblk -nr -o MOUNTPOINT "$1" | grep -v "^$"); do umount "$m" || exit 1; done; eject "$1" 2>/dev/null || true', "sh", disk], capture_output=True, text=True)
    if r.returncode:
        return out(ok=False, err=(r.stderr.strip().splitlines() or ["something is still using it"])[-1])
    out(ok=True)


def cmd_unlock(dev):
    pw = sys.stdin.readline().rstrip("\n")
    d, _ = find_dev(dev)
    name = "luks-" + ((d or {}).get("uuid") or os.path.basename(dev))
    r = subprocess.run(["pkexec", "cryptsetup", "open", dev, name, "--key-file", "-"], input=pw, capture_output=True, text=True)
    if r.returncode:
        return out(ok=False, err="wrong password, or it couldn't unlock")
    time.sleep(0.6)
    cmd_mount("/dev/mapper/" + name)


# ---------- network drives (rclone mounts them as folders in ~/.cache/burrow/net)
NET = os.path.join(os.environ.get("XDG_CACHE_HOME", HOME + "/.cache"), "burrow", "net")


def netmounts():
    l = []
    try:
        for line in open("/proc/self/mounts"):
            dev, mp, fs = line.split()[:3]
            mp = mp.replace("\\040", " ")
            if fs.startswith("fuse") and mp.startswith(NET + "/"):
                l.append(mp)
    except OSError:
        pass
    return l


def cmd_netlist():
    out(ok=True, mounts=netmounts(), rclone=bool(shutil.which("rclone")))


def cmd_netmount(spec):
    """spec: {name, type: sftp|smb|ftp|webdav, host, user, port, path}; the password (if any) comes on stdin"""
    if not shutil.which("rclone"):
        return out(ok=False, err="rclone isn't installed")
    s = json.loads(spec)
    pw = sys.stdin.readline().rstrip("\n") if not sys.stdin.isatty() else ""
    t = s.get("type", "sftp")

    def q(v):
        v = str(v)
        return '"' + v.replace('"', '""') + '"' if any(c in v for c in ',:"=') else v
    opts = []
    if t == "webdav":
        url = s["host"] if "://" in s["host"] else "https://" + s["host"]
        opts.append("url=" + q(url))
        opts.append("vendor=other")
    else:
        opts.append("host=" + q(s["host"]))
    if s.get("user"):
        opts.append("user=" + q(s["user"]))
    if s.get("port"):
        opts.append("port=" + q(s["port"]))
    if pw:
        ob = subprocess.run(["rclone", "obscure", "-"], input=pw, capture_output=True, text=True).stdout.strip()
        opts.append("pass=" + q(ob))
    elif t == "sftp":
        for k in ("id_ed25519", "id_rsa", "id_ecdsa"):
            if os.path.exists(HOME + "/.ssh/" + k):
                opts.append("key_file=" + q(HOME + "/.ssh/" + k))
                break
    remote = ":" + t + "," + ",".join(opts) + ":" + s.get("path", "").lstrip("/" if t == "smb" else "")
    name = (s.get("name") or s["host"]).replace("/", "_")
    mp = os.path.join(NET, name)
    if mp in netmounts():
        return out(ok=True, mp=mp)
    os.makedirs(mp, exist_ok=True)
    r = subprocess.run(["rclone", "mount", remote, mp, "--daemon", "--daemon-wait", "20s", "--vfs-cache-mode", "writes",
                        "--dir-cache-time", "20s", "--volname", name, "--contimeout", "12s", "--timeout", "30s", "--low-level-retries", "2"],
                       capture_output=True, text=True)
    if r.returncode or mp not in netmounts():
        err = (r.stderr or "").strip().splitlines()
        err = [e for e in err if "ERROR" in e or "Fatal" in e or "failed" in e.lower()] or err or ["couldn't connect"]
        try:
            os.rmdir(mp)
        except OSError:
            pass
        msg = err[-1].split(": ", 2)[-1][:160]
        return out(ok=False, err=msg)
    # rclone only talks to the server when something looks inside: look now, so a wrong password shows up here
    r = subprocess.run(["timeout", "20", "ls", "-A", mp], capture_output=True, text=True)
    if r.returncode:
        subprocess.run(["fusermount3", "-uz", mp], capture_output=True)
        try:
            os.rmdir(mp)
        except OSError:
            pass
        low = r.stderr.lower()
        why = ("the server said no: check the user name and password" if pw or "permission" in low or "401" in low or "403" in low
               else "the server didn't answer" if r.returncode == 124 else "couldn't look inside: " + r.stderr.strip()[-120:])
        return out(ok=False, err=why)
    out(ok=True, mp=mp)


def cmd_netumount(mp):
    r = subprocess.run(["fusermount3", "-u", mp], capture_output=True, text=True)
    if r.returncode:
        r = subprocess.run(["fusermount3", "-uz", mp], capture_output=True, text=True)
    if r.returncode:
        return out(ok=False, err=(r.stderr.strip() or "something is still using it")[-160:])
    try:
        os.rmdir(mp)
    except OSError:
        pass
    out(ok=True)


# ---------- tidy a folder: plan where each loose file should go (Burrow shows it, then moves with "pairs")
KINDS = {
    "pictures": "png jpg jpeg gif webp bmp svg avif heic ico tif tiff psd kra xcf ai",
    "documents": "pdf doc docx odt rtf txt md csv xls xlsx ods ppt pptx odp epub",
    "music": "mp3 flac ogg opus wav m4a aac wma",
    "videos": "mp4 mkv mov webm avi m4v",
    "archives": "zip tar gz xz zst bz2 7z rar tgz",
    "installers": "appimage deb rpm exe msi iso dmg apk",
}


def kind_of(name):
    low = name.lower()
    if low.endswith((".pkg.tar.zst", ".pkg.tar.xz")):
        return "installers"
    e = low.rsplit(".", 1)[-1] if "." in low else ""
    for k, v in KINDS.items():
        if e in v.split():
            return k
    return None


def cmd_tidyplan(root):
    root = os.path.abspath(root)
    downloads = os.path.basename(root).lower() == "downloads"
    home_dirs = {"pictures": "Pictures", "documents": "Documents", "music": "Music", "videos": "Videos"}
    plan, taken, now = [], set(), time.time()
    for n in sorted(os.listdir(root)):
        p = os.path.join(root, n)
        if n.startswith(".") or not os.path.isfile(p) or os.path.islink(p):
            continue
        if n.endswith((".part", ".crdownload", ".download", ".tmp")) or now - os.path.getmtime(p) < 120:
            continue                                   # still downloading
        k = kind_of(n)
        if not k:
            continue
        if downloads and k in home_dirs:
            d = os.path.join(HOME, home_dirs[k], "From Downloads")
        else:
            d = os.path.join(root, k.capitalize())
        b = os.path.join(d, n)
        stem, ext = os.path.splitext(n)
        i = 2
        while os.path.lexists(b) or b in taken:
            b = os.path.join(d, f"{stem} ({i}){ext}")
            i += 1
        taken.add(b)
        plan.append([p, b, k])
    out(ok=True, plan=plan)


def cmd_rmempty(dirs):
    """take away folders that are empty (used when undoing a tidy-up); anything with something inside stays"""
    gone = []
    for d in dirs:
        try:
            os.rmdir(d)
            gone.append(d)
        except OSError:
            pass
    out(ok=True, gone=gone)


# ---------- what's taking up space: the size of everything in a folder, biggest first (streams as it goes)
def cmd_usage(root):
    root = os.path.abspath(root)
    try:
        names = os.listdir(root)
    except OSError as e:
        return out(ok=False, err=str(e))
    dev = os.lstat(root).st_dev
    res = []
    for k, n in enumerate(names):
        p = os.path.join(root, n)
        try:
            st = os.lstat(p)
        except OSError:
            continue
        if stat.S_ISDIR(st.st_mode):
            if st.st_dev != dev:
                continue
            r = subprocess.run(["timeout", "60", "du", "-sbx", p], capture_output=True, text=True)
            try:
                size = int(r.stdout.split()[0])
            except (IndexError, ValueError):
                size = 0
            res.append({"p": p, "s": size, "d": True})
        else:
            res.append({"p": p, "s": st.st_size, "d": False})
        print(json.dumps({"p": round(100 * (k + 1) / max(1, len(names))), "f": n}), flush=True)
    res.sort(key=lambda x: -x["s"])
    out(ok=True, items=res, total=sum(x["s"] for x in res))


# ---------- recent and tags
def cmd_recent():
    import xml.etree.ElementTree as ET
    p = os.path.join(os.environ.get("XDG_DATA_HOME", HOME + "/.local/share"), "recently-used.xbel")
    items = []
    try:
        for b in ET.parse(p).getroot().iter("bookmark"):
            u = b.get("href", "")
            if not u.startswith("file://"):
                continue
            f = urllib.parse.unquote(u[7:])
            if os.path.exists(f):
                items.append((b.get("visited") or b.get("modified") or "", f))
    except Exception:
        pass
    items.sort(reverse=True)
    seen, l = set(), []
    for w, f in items:
        if f not in seen:
            seen.add(f)
            l.append(f)
    out(ok=True, items=[e for e in map(entry, l[:200]) if e])


def gettags(p):
    try:
        return [t for t in os.getxattr(p, "user.xdg.tags", follow_symlinks=False).decode().split(",") if t]
    except OSError:
        return []


def cmd_tags(paths):
    out(ok=True, tags={p: gettags(p) for p in paths})


def cmd_settags(tags, paths):
    t = [x for x in tags.split(",") if x]
    for p in paths:
        try:
            if t:
                os.setxattr(p, "user.xdg.tags", ",".join(t).encode(), follow_symlinks=False)
            else:
                os.removexattr(p, "user.xdg.tags", follow_symlinks=False)
        except OSError:
            pass
    out(ok=True)


# ---------- thumbnails for videos and PDFs (images load by themselves)
def cmd_thumb(p, size="256"):
    size = int(size)
    uri = "file://" + urllib.parse.quote(os.path.abspath(p))
    cache = os.environ.get("XDG_CACHE_HOME", HOME + "/.cache")
    d = os.path.join(cache, "thumbnails", "large") if size <= 256 else os.path.join(cache, "burrow", "peek")
    t = os.path.join(d, hashlib.md5((uri + ("" if size <= 256 else "@%d" % size)).encode()).hexdigest() + ".png")
    try:
        if os.path.exists(t) and os.path.getmtime(t) >= os.path.getmtime(p):
            return out(ok=True, thumb=t)
    except OSError:
        pass
    os.makedirs(d, exist_ok=True)
    tmp = t + ".%d.png" % os.getpid()
    low = p.lower()
    if low.endswith(".pdf"):
        r = subprocess.run(["pdftoppm", "-png", "-singlefile", "-scale-to", str(size), "-f", "1", "-l", "1", p, tmp[:-4]], capture_output=True)
    else:
        r = subprocess.run(["ffmpeg", "-v", "quiet", "-y", "-ss", "3", "-i", p, "-frames:v", "1", "-vf", "thumbnail,scale=%d:-1" % size, tmp], capture_output=True, timeout=30)
        if r.returncode or not os.path.exists(tmp):
            r = subprocess.run(["ffmpeg", "-v", "quiet", "-y", "-i", p, "-frames:v", "1", "-vf", "scale=%d:-1" % size, tmp], capture_output=True, timeout=30)
    if not os.path.exists(tmp):
        return out(ok=False, err="no picture")
    os.replace(tmp, t)
    out(ok=True, thumb=t)

# ---------- copy or move with a say in what happens when a name is taken
def tell(p):
    """what the "that name is taken" card shows about one thing"""
    st = os.lstat(p)
    d = os.path.isdir(p)
    n = 0
    if d:
        try:
            n = len(os.listdir(p))
        except OSError:
            pass
    return {"p": p, "d": d, "s": st.st_size, "m": st.st_mtime * 1000, "n": n}


def same_bytes(a, b):
    """True / False, or None when it's too much to read just for a hint"""
    if os.path.isdir(a) or os.path.isdir(b):
        return None
    try:
        if os.path.getsize(a) != os.path.getsize(b):
            return False
        if os.path.getsize(a) > 64 << 20:
            return None
        with open(a, "rb") as f, open(b, "rb") as g:
            while True:
                x, y = f.read(1 << 20), g.read(1 << 20)
                if x != y:
                    return False
                if not x:
                    return True
    except OSError:
        return None


def cmd_clash(dest, srcs):
    l = []
    for s in srcs:
        s = s.rstrip("/") or "/"
        t = os.path.join(dest, os.path.basename(s))
        if not os.path.lexists(s) or not os.path.lexists(t) or os.path.dirname(os.path.abspath(s)) == os.path.abspath(dest):
            continue
        if os.path.exists(t) and os.path.exists(s) and os.path.samefile(s, t):
            continue
        # the thing in the way holds the one being carried: it can't be replaced
        l.append({"new": tell(s), "old": tell(t), "same": same_bytes(s, t), "holds": os.path.isdir(t) and inside(s, t)})
    out(ok=True, clash=l)


def stop_softly(*_):
    raise SystemExit(1)                                # so "finally" can take half-made copies away


def cmd_place(mode, dest, hows, srcs):
    """HOWS has a letter for each SRC: "r" replace (the old one goes to the Trash), "s" skip, anything else keeps both"""
    signal.signal(signal.SIGTERM, stop_softly)
    move = mode == "move"
    if not os.path.isdir(dest):
        return out(ok=False, err="that place isn't a folder")
    for s in srcs:
        if os.path.isdir(s) and not os.path.islink(s) and inside(dest, s):
            return out(ok=False, err=f"can't put “{os.path.basename(s)}” inside itself")
    made, frm, gone, skipped = [], [], [], 0
    todo = []
    for k, s in enumerate(srcs):
        s = s.rstrip("/") or "/"
        if not os.path.lexists(s):
            continue
        if move and os.path.realpath(os.path.dirname(s)) == os.path.realpath(dest):
            continue                                   # already there
        how = hows[k] if k < len(hows) else "."
        if how == "s":
            skipped += 1
            continue
        todo.append((s, how))
    far = [s for s, _ in todo if not move or os.lstat(s).st_dev != os.stat(dest).st_dev]
    cp = Copier(far) if far else None
    for k, (s, how) in enumerate(todo):
        n = os.path.basename(s)
        t = os.path.join(dest, n)
        swap = how == "r" and os.path.lexists(t) and not (os.path.exists(t) and os.path.exists(s) and os.path.samefile(s, t)) and not inside(s, t)
        # a replacement is built under a hidden name first, so the old one only leaves when the new one is whole
        to = unique(dest, ".burrow-part-" + n) if swap else unique(dest, n)
        copied, whole = False, False
        try:
            if move:
                try:
                    os.rename(s, to)
                except OSError as e:
                    if e.errno == errno.EACCES:
                        raise
                    copied = True                      # another drive: copy, then remove
                    (cp or Copier([s])).tree(s, to)
            else:
                copied = True
                cp.tree(s, to)
            whole = True
        finally:
            if copied and not whole:
                rm(to)
        if swap:
            try:
                tn = into_trash(t)
            except BaseException:
                if copied:
                    rm(to)
                else:
                    os.rename(to, s)                   # nothing happened
                raise
            gone.append(tn)
            os.rename(to, t)
            to = t
        if move and copied:
            rm(s)
        made.append(to)
        frm.append(s)
        if not copied:
            prog((k + 1) / len(todo), n)
    prog(1, "", True)
    out(ok=True, made=made, frm=frm, gone=gone, skipped=skipped)


# ---------- looking for things: any word order, "pdf invoice", "today", and words inside PDFs and Word files
def finder():
    """the launcher's finder knows how to match and how to read papers"""
    import importlib.util
    p = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "overview", "finder.py")
    s = importlib.util.spec_from_file_location("finder", p)
    m = importlib.util.module_from_spec(s)
    s.loader.exec_module(m)
    return m


def cmd_search(root, q, hidden, content):
    try:
        F = finder()
    except (OSError, ImportError, SyntaxError, AttributeError):
        return search_plain(root, q, hidden, content)
    words = [F.fold(w) for w in q.split()]
    if not words:
        return out(ok=True, n=0, more=False)
    kinds = [w for w in words if w in F.KINDS]
    days = [w for w in words if w in F.DAYS]
    left = [w for w in words if w not in F.KINDS and w not in F.DAYS and not (days and w == "this")]
    ways = [(words, None, None)]
    if kinds or days:
        ways.append((left, sum((F.KINDS[w] for w in kinds), []) or None, days[0] if days else None))
    if content == "1":
        return search_inside(F, root, words, ways, hidden)
    p = subprocess.Popen(["fd", "--color", "never"] + (["-H"] if hidden == "1" else []) + [".", root], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
    got, n, t0, seen = [], 0, time.monotonic(), len(root.rstrip("/"))

    def flush():
        nonlocal got, n
        got.sort(key=lambda x: (-x[0], x[1].count("/"), x[1].lower()))
        l = [e for e in (entry(p.rstrip("/")) for _, p in got[:3000 - n]) if e]
        n += len(l)
        for i in range(0, len(l), 200):
            out(found=l[i:i + 200])
        got = []
    for b in p.stdout:
        f = b.decode("utf-8", "surrogateescape").rstrip("\n")
        bare, best = f.rstrip("/"), 0
        e, name, where = F.ext(f), os.path.basename(bare), F.fold(os.path.dirname(bare)[seen:])
        for i, (ws, only, day) in enumerate(ways):
            if only and e not in only or day and e == "/":
                continue
            s = F.score(ws, name, where) if ws else 10
            if not s:
                continue
            if day:
                try:
                    m = os.stat(f).st_mtime
                except OSError:
                    continue
                if m < F.midnight(F.DAYS[day]) or (F.DAYS[day] == 1 and m >= F.midnight(0)):
                    continue
            best = max(best, s + 25 * i)
        if best:
            try:
                f.encode()
            except UnicodeEncodeError:
                continue
            got.append((best, f))
        if got and time.monotonic() - t0 > 0.7:            # a huge place: show what's there so far, keep digging
            flush()
            t0 = time.monotonic()
            if n >= 3000:
                p.kill()
                break
    flush()
    out(ok=True, n=n, more=n >= 3000)


# "cafe" finds "café" too
MARKED = {k: "[" + k + v + "]" for k, v in {"a": "áàâäãå", "e": "éèêë", "i": "íìîï", "o": "óòôöõ", "u": "úùûü", "n": "ñ", "c": "ç"}.items()}


def search_inside(F, root, words, ways, hidden):
    os.makedirs(F.CACHE, mode=0o700, exist_ok=True)
    long = max((ways[-1][0] or words), key=len)
    if len("".join(words)) < 2:
        return out(ok=True, n=0, more=False)
    dots = [] if hidden == "1" else ["--exclude-dir=.[!.]*", "--exclude=.*"]
    r = subprocess.run(["grep", "-rIlisZ", "-E", "--exclude-dir=.git", "--exclude-dir=node_modules", *dots, "--", "".join(MARKED.get(c, re.escape(c)) for c in long), "."], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, cwd=root)
    papers = "pdf docx pptx xlsx odt odp ods".split()
    d = subprocess.run(["fd", "--color", "never", "-t", "f"] + (["-H"] if hidden == "1" else []) + sum((["-e", e] for e in papers), []) + [".", root], capture_output=True)
    files = [os.path.normpath(os.path.join(root, b.decode("utf-8", "surrogateescape"))) for b in r.stdout.split(b"\0") if b]
    files = d.stdout.decode("utf-8", "surrogateescape").split("\n")[:-1] + files

    def check(f):
        e = F.ext(f)
        if e in papers:
            s = F.words_of(f)
        else:
            try:
                s = open(f, encoding="utf-8", errors="replace").read(8_000_000)
            except OSError:
                return None
        low = None
        for ws, only, day in ways:
            if not ws or only and e not in only:
                continue
            m = re.search(r"\s+".join(map(re.escape, ws)), s, re.I)
            if m:
                at, k = m.start(), m.end() - m.start()
            else:
                low = low if low is not None else F.fold(s)
                if not all(w in low for w in ws):
                    continue
                m = re.search(re.escape(ws[0]), s, re.I)
                at, k = (m.start(), len(ws[0])) if m else (0, 0)
            if day:
                try:
                    if os.stat(f).st_mtime < F.midnight(F.DAYS[day]):
                        continue
                except OSError:
                    continue
            return f, F.bit(s, at, k)
        return None
    from concurrent.futures import ThreadPoolExecutor
    n = 0
    with ThreadPoolExecutor(4) as pool:
        for x in pool.map(check, files):
            if not x:
                continue
            try:
                x[0].encode()
            except UnicodeEncodeError:
                continue
            e = entry(x[0])
            if e:
                e["bit"] = x[1]
                out(found=[e])
                n += 1
            if n >= 3000:
                pool.shutdown(wait=False, cancel_futures=True)
                break
    out(ok=True, n=n, more=n >= 3000)


BULKY = {"node_modules", "drive_c", "venv", "__pycache__", "site-packages", ".git"}


def cmd_jump(words):
    """folders under home whose name fits, best first"""
    try:
        F = finder()
    except (OSError, ImportError, SyntaxError, AttributeError):
        return out(ok=True, items=[])
    ws = [F.fold(w) for w in words]
    r = subprocess.run(["fd", "--color", "never", "-t", "d"] + sum((["-E", x] for x in BULKY), []) + [".", HOME], capture_output=True)
    l = []
    for p in r.stdout.decode("utf-8", "replace").split("\n")[:-1]:
        p = p.rstrip("/")
        s = F.score(ws, os.path.basename(p), F.fold(os.path.dirname(p)[len(HOME):]))
        if s:
            l.append((s - 1.5 * p.count("/"), p))
    l.sort(key=lambda x: -x[0])
    out(ok=True, items=[p for _, p in l[:14]])


# ---------- the peek on the side: a picture, the first words, and a few facts
def cmd_look(p):
    st = os.stat(p)
    r = {"text": "", "facts": [], "size": st.st_size}
    if stat.S_ISDIR(st.st_mode):
        n = d = 0
        names = []
        with os.scandir(p) as it:
            for x in it:
                if x.name.startswith("."):
                    continue
                n += 1
                isd = x.is_dir()
                d += isd
                names.append((not isd, x.name.lower(), x.name))
        r["facts"] = [["inside", "nothing yet" if not n else "1 thing" if n == 1 else f"{n} things"]] + ([["tunnels", str(d)]] if d else [])
        r["names"] = [[x[2], not x[0]] for x in sorted(names)[:6]]
        return out(ok=True, **r)
    e = p.rsplit(".", 1)[-1].lower() if "." in os.path.basename(p) else ""
    pics = "png jpg jpeg gif webp bmp tif tiff ico svg avif heic".split()

    def ask(*a, t=6):
        try:
            return subprocess.run(a, stdin=subprocess.DEVNULL, capture_output=True, text=True, errors="replace", timeout=t).stdout.strip()
        except (OSError, subprocess.TimeoutExpired):
            return ""
    if e in pics and e != "svg":
        s = ask("magick", "identify", "-ping", "-format", "%w × %h\n", os.path.abspath(p) + "[0]").split("\n")[0]
        if s:
            r["facts"].append(["dots", s])
    elif e == "pdf":
        s = ask("pdfinfo", p)
        m = re.search(r"^Pages:\s+(\d+)", s, re.M)
        if m:
            r["facts"].append(["pages", m[1]])
    elif e in "mp4 mkv mov webm avi m4v mp3 flac ogg opus wav m4a aac wma".split():
        try:
            j = json.loads(ask("ffprobe", "-v", "quiet", "-of", "json", "-show_format", "-show_streams", p) or "{}")
        except ValueError:
            j = {}
        f = j.get("format", {})
        tags = {k.lower(): v for k, v in (f.get("tags") or {}).items()}
        if tags.get("artist"):
            r["facts"].append(["by", tags["artist"][:60]])
        try:
            t = int(float(f["duration"]))
            r["facts"].append(["plays for", f"{t // 3600}:{t // 60 % 60:02}:{t % 60:02}" if t >= 3600 else f"{t // 60}:{t % 60:02}"])
        except (KeyError, ValueError):
            pass
        v = next((x for x in j.get("streams", []) if x.get("codec_type") == "video" and x.get("width") and not (x.get("disposition") or {}).get("attached_pic")), None)
        if v:
            r["facts"].append(["dots", f"{v['width']} × {v['height']}"])
    elif e in ("docx", "pptx", "xlsx", "odt", "odp", "ods"):
        try:
            F = finder()
            os.makedirs(F.CACHE, mode=0o700, exist_ok=True)
            r["text"] = F.words_of(p)[:4000]
        except (OSError, ImportError, SyntaxError, AttributeError):
            pass
    else:
        with open(p, "rb") as f:
            b = f.read(4000)
        if b"\0" not in b:
            r["text"] = b.decode("utf-8", "replace")
            if e == "md":
                r["text"] = re.sub(r"\A---\n.*?\n---\n", "", r["text"], flags=re.S)
    r["text"] = "\n".join([x.rstrip()[:160] for x in r["text"].split("\n") if x.strip()][:14])
    out(ok=True, **r)


# ---------- how lived-in a folder is: how much is in each folder, and which things are new here
def cmd_lived(d, hidden, since):
    since = float(since)
    end = time.monotonic() + 1.5                       # a slow network drive must not hang on this
    full, young = {}, []
    with os.scandir(d) as it:
        for x in it:
            if x.name.startswith(".") and hidden != "1":
                continue
            try:
                st = x.stat(follow_symlinks=False)
                if max(st.st_ctime, st.st_mtime) > since and not x.is_symlink():
                    young.append(x.name)
                if x.is_dir() and time.monotonic() < end:
                    n = 0
                    with os.scandir(x.path) as i2:
                        for y in i2:
                            n += not y.name.startswith(".")
                            if n >= 200:
                                break
                    full[x.name] = n
            except OSError:
                pass
    fresh = []
    if young:
        used = {}
        try:
            import calendar, xml.etree.ElementTree as ET
            for b in ET.parse(os.path.join(os.environ.get("XDG_DATA_HOME", HOME + "/.local/share"), "recently-used.xbel")).getroot().iter("bookmark"):
                u, t = b.get("href", ""), b.get("visited") or b.get("modified") or ""
                if u.startswith("file:///") and t:
                    used[urllib.parse.unquote(u[7:])] = calendar.timegm(time.strptime(t[:19], "%Y-%m-%dT%H:%M:%S"))
        except (OSError, ValueError, SyntaxError):
            pass
        for i in range(0, len(young), 500):
            part = young[i:i + 500]
            r = subprocess.run(["stat", "--printf", "%W\\0", "--"] + part, cwd=d, capture_output=True, text=True)
            got = r.stdout.split("\0")[:-1]
            if len(got) != len(part):
                continue                               # one vanished meanwhile: the next look gets it right
            for n, w in zip(part, got):
                b = int(w) if w.lstrip("-").isdigit() else 0
                p = os.path.join(d, n)
                if b > since and used.get(p, 0) <= b:
                    fresh.append([n, b])
    out(ok=True, full=full, fresh=fresh)


# ---------- photos and PDFs: always a new file, or the old one goes to the Trash
def convert(p, ext, *ops):
    """run magick under safe names (it reads things like [0], %d and a: in file names) and give back the finished temp file"""
    tmp = tempfile.mkdtemp(prefix="burrow-pic-")
    try:
        e = p.rsplit(".", 1)[-1].lower()
        os.symlink(os.path.abspath(p), f"{tmp}/in.{e}")
        moving = e == "gif" and ext == "gif"
        r = subprocess.run(["magick", f"{tmp}/in.{e}" + ("" if moving else "[0]"), *(["-coalesce"] if moving else []), "-auto-orient", *ops, *(["-layers", "optimize"] if moving else []), f"{tmp}/out.{ext}"],
                           stdin=subprocess.DEVNULL, capture_output=True, text=True, timeout=180)
        if r.returncode or not os.path.exists(f"{tmp}/out.{ext}"):
            raise RuntimeError("I couldn't read “%s”" % os.path.basename(p))
        return f"{tmp}/out.{ext}", tmp
    except BaseException:
        shutil.rmtree(tmp, ignore_errors=True)
        raise


def cmd_pic(op, srcs):
    """op: small | half | left | right | jpg | png | webp"""
    made, gone, todo = [], [], srcs
    for k, p in enumerate(todo):
        prog(k / len(todo), os.path.basename(p), True)
        d, n = os.path.split(p)
        stem, e = os.path.splitext(n)
        e = e[1:].lower()
        out_e = {"heic": "jpg", "avif": "jpg", "svg": "png", "ico": "png"}.get(e, e)
        if op in ("left", "right"):
            if out_e != e:
                raise RuntimeError("I can't turn a ." + e + ". change it to a JPG first")
            f, tmp = convert(p, e, "-rotate", "-90" if op == "left" else "90", "-quality", "95")
            try:
                part = unique(d, ".burrow-part-" + n)
                shutil.move(f, part)
                try:
                    shutil.copymode(p, part)
                    gone.append(into_trash(p))
                except BaseException:
                    rm(part)
                    raise
                os.rename(part, p)
            finally:
                shutil.rmtree(tmp, ignore_errors=True)
            made.append(p)
            continue
        if op in ("small", "half"):
            f, tmp = convert(p, out_e, "-resize", "1600x1600>" if op == "small" else "50%", "-quality", "85")
            t = unique(d, stem + " small." + (n.rsplit(".", 1)[-1] if out_e == e else out_e))
        else:
            f, tmp = convert(p, op, *(["-background", "white", "-flatten"] if op == "jpg" else []), "-quality", "92")
            t = unique(d, stem + "." + op)
        try:
            shutil.move(f, t)
        finally:
            shutil.rmtree(tmp, ignore_errors=True)
        made.append(t)
    prog(1, "", True)
    out(ok=True, made=made, gone=gone)


def cmd_join(dest, srcs):
    """photos and PDFs, in this order, as one PDF (a photo becomes one A4 page)"""
    tmp = tempfile.mkdtemp(prefix="burrow-join-")
    try:
        parts = []
        for k, p in enumerate(srcs):
            prog(0.9 * k / len(srcs), os.path.basename(p), True)
            part = f"{tmp}/{k:04}.pdf"
            if p.lower().endswith(".pdf"):
                os.symlink(os.path.abspath(p), part)
                r = subprocess.run(["pdfinfo", part], stdin=subprocess.DEVNULL, capture_output=True, text=True, errors="replace")
                if r.returncode:
                    raise RuntimeError("“%s” is locked or broken" % os.path.basename(p))
            else:
                f, t2 = convert(p, "jpg", "-background", "white", "-flatten", "-quality", "95")
                try:
                    r = subprocess.run(["magick", "identify", "-ping", "-format", "%w %h", f], capture_output=True, text=True)
                    w, h = map(int, r.stdout.split()[:2])
                    page = "2339x1654" if w > h else "1654x2339"
                    r = subprocess.run(["magick", f, "-resize", page + ">", "-background", "white", "-gravity", "center", "-extent", page, "-units", "PixelsPerInch", "-density", "200", "-quality", "88", part], capture_output=True, text=True)
                    if r.returncode or not os.path.exists(part):
                        raise RuntimeError("I couldn't make a page of “%s”" % os.path.basename(p))
                finally:
                    shutil.rmtree(t2, ignore_errors=True)
            parts.append(part)
        prog(0.92, "", True)
        if len(parts) > 1:
            run(["pdfunite", *parts, f"{tmp}/all.pdf"])
        else:
            shutil.copy(parts[0], f"{tmp}/all.pdf")
        t = unique(os.path.dirname(dest), os.path.basename(dest))
        shutil.move(f"{tmp}/all.pdf", t)
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    out(ok=True, made=[t])


# ---------- twins and dusty things
def walk_files(root, hidden):
    root = os.path.abspath(root)
    dev = os.lstat(root).st_dev
    for r, ds, fs in os.walk(root):
        keep = []
        for x in ds:
            p = os.path.join(r, x)
            if x in BULKY or (x.startswith(".") and hidden != "1") or p == TRASH:
                continue
            try:
                if os.lstat(p).st_dev == dev:          # not into other drives
                    keep.append(x)
            except OSError:
                pass
        ds[:] = keep
        for f in fs:
            if f.startswith(".") and hidden != "1":
                continue
            p = os.path.join(r, f)
            try:
                p.encode()
                st = os.lstat(p)
            except (OSError, UnicodeEncodeError):
                continue
            if stat.S_ISREG(st.st_mode):
                yield p, st


def quiet_open(p):
    """reading a file here doesn't count as using it (spring cleaning looks at when it was last read)"""
    try:
        return os.fdopen(os.open(p, os.O_RDONLY | os.O_NOATIME), "rb")
    except PermissionError:
        return open(p, "rb")


def digest(p, whole):
    h = hashlib.blake2b()
    with quiet_open(p) as f:
        if not whole:
            h.update(f.read(1 << 16))
        else:
            while True:
                b = f.read(1 << 20)
                if not b:
                    break
                h.update(b)
                yield len(b)
    yield h.digest()


def cmd_twins(root, hidden="0"):
    """files of 4 KB or more that are exactly the same, the most room to get back first"""
    sizes = {}
    seen = set()
    prog(0, "looking around", True)
    for p, st in walk_files(root, hidden):
        if st.st_size < 4096 or (st.st_dev, st.st_ino) in seen:     # two names for one file take no extra room
            continue
        seen.add((st.st_dev, st.st_ino))
        sizes.setdefault(st.st_size, []).append((p, st.st_mtime))
    some = []
    for s, l in sizes.items():
        if len(l) < 2:
            continue
        heads = {}
        for p, m in l:
            try:
                heads.setdefault(list(digest(p, False))[-1], []).append((p, m))
            except OSError:
                pass
        some += [(s, x) for x in heads.values() if len(x) > 1]
    total, done, res = max(1, sum(s * len(x) for s, x in some)), 0, []
    for s, l in some:
        same = {}
        for p, m in l:
            try:
                for x in digest(p, True):
                    if isinstance(x, int):
                        done += x
                        prog(done / total, os.path.basename(p))
                    else:
                        same.setdefault(x, []).append({"p": p, "m": m * 1000})
            except OSError:
                pass
        for x in same.values():
            if len(x) > 1:
                x.sort(key=lambda y: (y["m"], len(y["p"])))
                res.append({"s": s, "files": x})
    res.sort(key=lambda x: -x["s"] * (len(x["files"]) - 1))
    out(ok=True, groups=res[:200], more=max(0, len(res) - 200), room=sum(x["s"] * (len(x["files"]) - 1) for x in res))


def cmd_dusty(root, hidden="0"):
    """files of a megabyte or more that nobody changed or opened for three months, biggest first"""
    l, k, now = [], 0, time.time()
    for p, st in walk_files(root, hidden):
        k += 1
        if k % 500 == 0:
            out(p=0, f="%d looked at" % k)
        t = max(st.st_mtime, st.st_atime, st.st_ctime)
        if st.st_size >= 1 << 20 and now - t > 90 * 86400:
            l.append({"p": p, "s": st.st_size, "m": t * 1000})
    l.sort(key=lambda x: -x["s"])
    out(ok=True, items=l[:600], more=max(0, len(l) - 600))


def main():
    a = sys.argv[1:]
    if not a:
        print(__doc__)
        return
    c, r = a[0], a[1:]
    try:
        {
            "copy": lambda: cmd_copy(r[0], r[1:]),
            "move": lambda: cmd_copy(r[0], r[1:], True),
            "link": lambda: cmd_link(r[0], r[1:]),
            "dup": lambda: cmd_dup(r),
            "pairs": lambda: cmd_pairs(r),
            "clash": lambda: cmd_clash(r[0], r[1:]),
            "place": lambda: cmd_place(r[0], r[1], r[2], r[3:]),
            "jump": lambda: cmd_jump(r),
            "look": lambda: cmd_look(r[0]),
            "lived": lambda: cmd_lived(*r[:3]),
            "pic": lambda: cmd_pic(r[0], r[1:]),
            "join": lambda: cmd_join(r[0], r[1:]),
            "twins": lambda: cmd_twins(*r[:2]),
            "dusty": lambda: cmd_dusty(*r[:2]),
            "trash": lambda: cmd_trash(r),
            "trashlist": cmd_trashlist,
            "restore": lambda: cmd_restore(r),
            "untrash": lambda: cmd_untrash(r),
            "delete": lambda: cmd_delete(r),
            "empty": cmd_empty,
            "mkdir": lambda: cmd_mkdir(r[0]),
            "touch": lambda: cmd_touch(r[0]),
            "words": lambda: cmd_words(r[0], r[1]),
            "template": lambda: cmd_template(r[0], r[1]),
            "compress": lambda: cmd_compress(r[0], r[1:]),
            "extract": lambda: cmd_extract(*r[:3]),
            "size": lambda: cmd_size(r),
            "sum": lambda: cmd_sum(r[0]),
            "info": lambda: cmd_info(r[0]),
            "chmod": lambda: cmd_chmod(r[0], r[1]),
            "search": lambda: cmd_search(*r[:4]),
            "ls": lambda: cmd_ls(r[0], r[1] if len(r) > 1 else "0"),
            "apps": lambda: cmd_apps(r[0]),
            "setdefault": lambda: cmd_setdefault(r[0], r[1]),
            "drives": cmd_drives,
            "mount": lambda: cmd_mount(r[0]),
            "unmount": lambda: cmd_unmount(r[0]),
            "eject": lambda: cmd_eject(r[0]),
            "unlock": lambda: cmd_unlock(r[0]),
            "recent": cmd_recent,
            "netlist": cmd_netlist,
            "tidyplan": lambda: cmd_tidyplan(r[0]),
            "rmempty": lambda: cmd_rmempty(r),
            "usage": lambda: cmd_usage(r[0]),
            "netmount": lambda: cmd_netmount(r[0]),
            "netumount": lambda: cmd_netumount(r[0]),
            "tags": lambda: cmd_tags(r),
            "settags": lambda: cmd_settags(r[0], r[1:]),
            "thumb": lambda: cmd_thumb(*r[:2]),
            "stat": lambda: cmd_stat(r),
        }[c]()
    except KeyError:
        out(ok=False, err="unknown job " + c)
    except PermissionError as e:
        out(ok=False, err="not allowed here (%s)" % os.path.basename(getattr(e, "filename", "") or ""))
    except FileExistsError as e:
        out(ok=False, err="“%s” already exists" % os.path.basename(getattr(e, "filename", "") or ""))
    except Exception as e:
        out(ok=False, err=str(e) or e.__class__.__name__)


if __name__ == "__main__":
    main()
