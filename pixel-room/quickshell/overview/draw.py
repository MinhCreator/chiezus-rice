#!/usr/bin/env python3
"""draw.py save|copy|note FILE: turns the drawing of Studio.qml into a picture (4x as big, hard pixels). Prints where it went.
note: hangs it on the fridge (Fridge.qml): drawings/ID.png + ID.json next to notes.json, and a note with "drawing": true."""
import glob, io, json, os, re, struct, subprocess, sys, tempfile, time, zlib
d = json.load(open(sys.argv[2])); W, H, Z = d["w"], d["h"], 4
col = [bytes(int(c[i:i + 2], 16) for i in (1, 3, 5)) for c in d["table"]]
fridge = os.environ.get("QUICK_NOTE_FILE") or os.path.join(os.environ.get("XDG_STATE_HOME") or os.path.expanduser("~/.local/state"), "cute/quickactions/notes.json")
box = os.path.join(os.path.dirname(fridge), "drawings")
def flat(rle): return [c for n, c in zip(rle[::2], rle[1::2]) for _ in range(n)]
pages = [flat(r) for r in [d["rle"]] + (d.get("more") or [])]
bg = os.path.join(box, d["bg"]) if re.fullmatch(r"bg_\d+\.png", d.get("bg") or "") else ""
if not os.path.exists(bg): bg = ""
def part(t, b): return struct.pack(">I", len(b)) + t + b + struct.pack(">I", zlib.crc32(t + b))
def plain(cells):
    rows = b"".join((b"\0" + b"".join(col[c] * Z for c in cells[y * W:(y + 1) * W])) * Z for y in range(H))
    return b"\x89PNG\r\n\x1a\n" + part(b"IHDR", struct.pack(">IIBBBBB", W * Z, H * Z, 8, 2, 0, 0, 0)) + part(b"IDAT", zlib.compress(rows, 9)) + part(b"IEND", b"")
def frame(cells, z):            # with the photo underneath
    from PIL import Image
    im = Image.frombytes("RGB", (W, H), b"".join(col[c] for c in cells)).resize((W * z, H * z), Image.NEAREST)
    if bg: im.paste(Image.open(bg).convert("RGB").resize(im.size), mask=Image.frombytes("L", (W, H), bytes(0 if c else 255 for c in cells)).resize(im.size, Image.NEAREST))
    return im
def bytes_of(im, kind, **k): b = io.BytesIO(); im.save(b, kind, **k); return b.getvalue()
def still(cells): return bytes_of(frame(cells, Z), "PNG") if bg else plain(cells)
def film():
    from PIL import Image
    l = [frame(p, 2).quantize(255, dither=Image.Dither.NONE) for p in pages]
    return bytes_of(l[0], "GIF", save_all=True, append_images=l[1:], duration=max(20, round(1000 / (d.get("pace") or 4))), loop=0, disposal=1)
png = still(pages[min(d.get("page") or 0, len(pages) - 1)] if sys.argv[1] == "copy" else pages[0])
def put(f, b):                  # whole file or nothing
    fd, t = tempfile.mkstemp(dir=os.path.dirname(f), prefix=".draw")
    with os.fdopen(fd, "wb") as o: o.write(b)
    os.chmod(t, os.stat(f).st_mode & 0o777 if os.path.exists(f) else 0o644); os.replace(t, f)
if sys.argv[1] == "note":
    f = fridge
    me = d.get("note") or ""
    if not re.fullmatch(r"note_[0-9]+", me): sys.exit("this drawing has no note yet")
    os.makedirs(box, exist_ok=True)
    put(os.path.join(box, me + ".png"), png); put(os.path.join(box, me + ".json"), json.dumps(d, separators=(",", ":")).encode())
    if len(pages) > 1: put(os.path.join(box, me + ".gif"), film())
    elif os.path.exists(os.path.join(box, me + ".gif")): os.remove(os.path.join(box, me + ".gif"))
    used = {d.get("bg")}                    # photos nobody draws on any more (tried and undone), after a day
    old_ = [b for b in glob.glob(os.path.join(box, "bg_*.png")) if time.time() - os.path.getmtime(b) > 86400]
    if old_:
        for j in glob.glob(os.path.join(box, "note_*.json")):
            try: used.add(json.load(open(j)).get("bg"))
            except ValueError: old_ = []; break
        for b in old_:
            if os.path.basename(b) not in used: os.remove(b)
    raw = open(f, encoding="utf8").read().strip() if os.path.exists(f) else ""
    try:
        notes = json.loads(raw) if raw else []; assert isinstance(notes, list)
    except (ValueError, AssertionError): sys.exit("notes file looks damaged, left it alone: " + f)
    now = int(time.time() * 1000); old = next((n for n in notes if n.get("id") == me), None)
    more = {"pages": len(pages), "bg": d["bg"] if bg else ""}
    if old: old.update(updatedAt=now, drawing=True, **more)
    else: notes.insert(0, {"id": me, "title": "drawing", "content": "", "drawing": True, "pinned": False, "updatedAt": now, "createdAt": now, **more})
    put(f, json.dumps(notes, ensure_ascii=False, separators=(",", ":")).encode()); print("fridge")
elif sys.argv[1] == "copy": subprocess.run(["wl-copy", "--type", "image/png"], input=png, check=True); print("clipboard")
else:
    p = subprocess.run(["xdg-user-dir", "PICTURES"], capture_output=True, text=True).stdout.strip() or os.path.expanduser("~/Pictures")
    p = os.path.join(os.environ.get("CUTE_DRAW_DIR") or p, "Drawings"); os.makedirs(p, exist_ok=True); f = os.path.join(p, time.strftime("drawing %Y-%m-%d %H.%M.%S.") + ("gif" if len(pages) > 1 else "png")); open(f, "wb").write(film() if len(pages) > 1 else png); print(f)
