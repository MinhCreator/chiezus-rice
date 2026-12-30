# Spots for the desktop's room pieces in the pink room ("cat girl pink.mp4"): the aircon display, the desk plant, the PC's LEDs.
# Same format as ../blue/spots.json (made by ../blue/build.py). Run: python3 build-spots.py
import json, os, subprocess, tempfile
import numpy as np
from PIL import Image
D = os.path.dirname(os.path.abspath(__file__))
V = os.path.expanduser("~/Pictures/Wallpapers/cat girl pink.mp4")
frames = []
with tempfile.TemporaryDirectory() as t:
    for i, ss in enumerate((0.5, 2, 4, 6, 8)):
        p = f"{t}/{i}.png"
        subprocess.run(["ffmpeg", "-nostdin", "-y", "-v", "error", "-ss", str(ss), "-i", V, "-frames:v", "1", "-vf", "scale=400:225:flags=neighbor", p], check=True)
        frames.append(np.asarray(Image.open(p).convert("RGB")).astype(int))
n = np.median(np.stack(frames), 0).round().astype(int)
H, W, _ = n.shape
r, g, b = n[..., 0], n[..., 1], n[..., 2]
YY, XX = np.mgrid[0:H, 0:W]
box = lambda x0, y0, x1, y1: (XX >= x0) & (XX <= x1) & (YY >= y0) & (YY <= y1)
col = lambda x, y: "#%02x%02x%02x" % tuple(int(v) for v in n[y, x])
pts = lambda m: [[int(x), int(y)] for y, x in zip(*np.nonzero(m))]
# the aircon's little display (top left): its digits, and the display without them
st = np.stack(frames)
digit = box(88, 3, 106, 11) & ((st[..., 2] > st[..., 0] + 15) & (st[..., 2] > 70)).any(0)          # blue in any frame: the digits shimmer a little
d0 = digit.copy()
for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)): digit |= np.roll(np.roll(d0, dy, 0), dx, 1)      # and one pixel round them
digit &= box(88, 3, 106, 11)
plain = {}
for x, y in pts(digit):
    k = 1
    while x - k >= 0 and digit[y, x - k]: k += 1
    plain["%d,%d" % (x, y)] = col(x - k, y)
# the little plant on the desk
leaf = box(262, 120, 286, 142) & (g > r + 10) & (g > 60)
tips = sorted([[int(x), int(y)] for y, x in zip(*np.nonzero(leaf)) if not leaf[y - 1, x] and not leaf[y - 1, x - 1] and not leaf[y - 1, x + 1]], key=lambda p: p[1])
pick = []
for p in tips:
    if all(abs(p[0] - q[0]) + abs(p[1] - q[1]) > 4 for q in pick): pick.append(p)
# the PC under the desk: its two little lights
led = box(215, 183, 228, 188) & (r + g + b > 100)
shown = pts(leaf) + pts(led)
json.dump({"airDigits": pts(digit), "airPlain": plain, "airBox": [86, 2, 22, 11], "airText": [90, 4], "airStep": 1, "airGap": 4, "airUnit": "C", "airTall": True, "airInk": ["#3f74c4", "#335fa0"],
           "plant": pts(leaf), "plantTips": pick[:6], "plantBox": [260, 116, 28, 36],
           "deskled": pts(led), "underled": [], "pcblue": [], "grille": {}, "deskBox": [212, 180, 20, 10],
           "colours": {"%d,%d" % (x, y): col(x, y) for x, y in shown}}, open(D + "/spots.json", "w"))
print("air", int(digit.sum()), "plant", int(leaf.sum()), "tips", pick[:6], "led", int(led.sum()))
