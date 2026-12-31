#!/usr/bin/env python3
"""My stickers for the claw machine (EmojiPicker.qml): little pictures in ~/Pictures/Stickers (or $CUTE_STICKERS).
  stickers.py list           JSON, newest first: [{"path", "name", "gif"}]
  stickers.py add [FILE..]   take these in (no files: the picture on the clipboard); prints the last one's path. 3 = there was no picture
  stickers.py name FILE NEW  give it another name;  stickers.py bin FILE  into the trash"""
import io, json, os, re, subprocess, sys, time, urllib.parse
BOX = os.environ.get("CUTE_STICKERS") or os.path.expanduser("~/Pictures/Stickers")
KIND = re.compile(r"\.(png|jpe?g|webp|gif|bmp|avif)$", re.I)
def clip(*a): return subprocess.run(["wl-paste", *a], capture_output=True, timeout=8).stdout
def clipboard():
    kinds = clip("--list-types").decode(errors="replace").split()
    if "text/uri-list" in kinds:                    # files copied in Burrow, or a gif
        l = [urllib.parse.unquote(u[7:]) for u in clip("--type", "text/uri-list").decode(errors="replace").split() if u.startswith("file://")]
        l = [f for f in l if KIND.search(f) and os.path.isfile(f)]
        if l: return [(open(f, "rb").read(), os.path.basename(f)) for f in l]
    k = next((k for k in ("image/gif", "image/png", "image/webp", "image/jpeg", "image/bmp") if k in kinds), None)
    return [(clip("--no-newline", "--type", k), time.strftime("sticker %H.%M.%S"))] if k else []
def tidy(n): return re.sub(r'[\x00-\x1f/\\:*?"<>|]+', " ", n).strip(" .")[:60] or "sticker"
def free(n, e):
    f, i = f"{BOX}/{n}.{e}", 1
    while os.path.exists(f): i += 1; f = f"{BOX}/{n} {i}.{e}"
    return f
def mine(f):                                        # only ever touch what is in the box
    f = os.path.abspath(f)
    if os.path.dirname(f) != os.path.abspath(BOX) or not os.path.isfile(f): sys.exit("not one of the stickers")
    return f
def add(d, name):
    from PIL import Image, ImageOps
    try: im = Image.open(io.BytesIO(d)); im.load()
    except Exception: return None
    name = tidy(KIND.sub("", name)); os.makedirs(BOX, exist_ok=True)
    if im.format == "GIF" and getattr(im, "is_animated", False): b, e = d, "gif"            # as it is, so it keeps moving
    else:
        im = ImageOps.exif_transpose(im).convert("RGBA"); im.thumbnail((512, 512), Image.LANCZOS if max(im.size) > 256 else Image.NEAREST)
        o = io.BytesIO(); im.save(o, "PNG"); b, e = o.getvalue(), "png"
    f = free(name, e); open(f + ".part", "wb").write(b); os.replace(f + ".part", f); return f
def main(a):
    c = a[0] if a else ""
    if c == "list":
        try: l = [e for e in os.scandir(BOX) if e.is_file() and KIND.search(e.name) and not e.name.startswith(".")]
        except OSError: l = []
        print(json.dumps([{"path": e.path, "name": KIND.sub("", e.name), "gif": e.name.lower().endswith(".gif")} for e in sorted(l, key=lambda e: -e.stat().st_mtime)], ensure_ascii=False))
    elif c == "add":
        got = [f for f in (add(d, n) for d, n in ([(open(f, "rb").read(), os.path.basename(f)) for f in a[1:]] or clipboard())) if f]
        if not got: sys.exit(3)
        print(got[-1])
    elif c == "name" and len(a) == 3: f = mine(a[1]); t = free(tidy(a[2]), f.rsplit(".", 1)[1]); os.rename(f, t); print(t)
    elif c == "bin" and len(a) == 2: sys.exit(subprocess.run(["gio", "trash", mine(a[1])]).returncode)
    else: sys.exit(__doc__)
main(sys.argv[1:])
