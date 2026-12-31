#!/usr/bin/env python3
"""notepic.py NOTES_FILE [NOTE_ID]: hangs the picture on the clipboard on the fridge (Fridge.qml), on that note or a new one.
Prints the note's id. notepic.py --easel DIR [FILE]: a picture to draw on (Studio.qml), kept as DIR/bg_TIME.png. Stops with 3 when there is no picture. The picture is kept in drawings/ next to the notes file."""
import io, json, os, re, subprocess, sys, tempfile, time, urllib.parse
from PIL import Image, ImageOps
def clip(*a): return subprocess.run(["wl-paste", *a], capture_output=True, timeout=8).stdout
def picture():
    if os.environ.get("NOTEPIC_FROM"): return open(os.environ["NOTEPIC_FROM"], "rb").read()          # for testing
    kinds = clip("--list-types").decode(errors="replace").split()
    k = next((k for k in ("image/png", "image/jpeg", "image/webp", "image/gif", "image/bmp") if k in kinds), None)
    if k: return clip("--no-newline", "--type", k)
    if "text/uri-list" in kinds:                    # a file copied in Burrow
        for l in clip("--type", "text/uri-list").decode(errors="replace").split():
            f = urllib.parse.unquote(l[7:]) if l.startswith("file://") else ""
            if re.search(r"\.(png|jpe?g|webp|gif|bmp)$", f, re.I) and os.path.isfile(f): return open(f, "rb").read()
    sys.exit(3)
def put(f, b):
    fd, t = tempfile.mkstemp(dir=os.path.dirname(f), prefix=".pic")
    with os.fdopen(fd, "wb") as o: o.write(b)
    os.chmod(t, os.stat(f).st_mode & 0o777 if os.path.exists(f) else 0o644); os.replace(t, f)
easel = sys.argv[1] == "--easel"
if easel and len(sys.argv) > 3: os.environ["NOTEPIC_FROM"] = sys.argv[3]
f, me = sys.argv[1], sys.argv[2] if len(sys.argv) > 2 else ""
try: im = ImageOps.exif_transpose(Image.open(io.BytesIO(picture()))).convert("RGBA")
except (OSError, ValueError): sys.exit(3)
paper = Image.new("RGBA", im.size, "#fff6fa"); paper.alpha_composite(im); im = paper.convert("RGB")
if easel:
    box, name = sys.argv[2], f"bg_{int(time.time() * 1000)}.png"; os.makedirs(box, exist_ok=True)
    im = ImageOps.contain(im, (1280, 880), Image.LANCZOS); b = Image.new("RGB", (1280, 880), "#fff6fa"); b.paste(im, ((1280 - im.width) // 2, (880 - im.height) // 2))
    o = io.BytesIO(); b.save(o, "PNG"); put(os.path.join(box, name), o.getvalue()); print(name); sys.exit()
im.thumbnail((1600, 1200))
raw = open(f, encoding="utf8").read().strip() if os.path.exists(f) else ""
try: notes = json.loads(raw) if raw else []; assert isinstance(notes, list)
except (ValueError, AssertionError): sys.exit("notes file looks damaged, left it alone: " + f)
now = int(time.time() * 1000); old = next((n for n in notes if n.get("id") == me and re.fullmatch(r"note_\d+", me)), None)
if not old: old = {"id": f"note_{now}", "title": "picture", "content": "", "pinned": False, "createdAt": now}; notes.insert(0, old)
old.update(picture=True, updatedAt=now)
box = os.path.join(os.path.dirname(f), "drawings"); os.makedirs(box, exist_ok=True)
b = io.BytesIO(); im.save(b, "PNG"); put(os.path.join(box, old["id"] + ".png"), b.getvalue())
put(f, json.dumps(notes, ensure_ascii=False, separators=(",", ":")).encode()); print(old["id"])
