#!/usr/bin/env python3
"""Masks for the blue night room ("cat girl blue.mp4": pixel art, 10 video px per art pixel, 400x225).

mask.png  (400x225, sample NEAREST)
    R = sky (255)        G = outside: city, hills, sea (255)
    B = lights: 255 = shines by itself (screens, LEDs, the hexagon lamps, the wall clock, lit city windows and signs).
        Outside, these go dark by day; inside they always keep their own colour.
light.png (400x225, sample LINEAR)
    R = daylight coming in from the big window   G = glow of the screens and the hexagon lamps   B = city light bloom
The art itself is the night look; the shader (dn-blue.frag) makes the day from it.
"""
import os, io, subprocess, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

D = os.path.dirname(os.path.abspath(__file__))
VIDEO = sys.argv[1] if len(sys.argv) > 1 else os.path.expanduser("~/Pictures/Wallpapers/cat girl blue.mp4")
H, W = 225, 400

# a still of the room: the middle of every art pixel, median over the whole loop (blinking lights count as on if they are on half the time)
frames = []
for t in range(0, 12, 2):
    png = subprocess.run(["ffmpeg", "-v", "error", "-ss", str(t), "-i", VIDEO, "-frames:v", "1", "-f", "image2pipe", "-vcodec", "png", "-"],
                         capture_output=True, check=True).stdout
    a = np.asarray(Image.open(io.BytesIO(png)).convert("RGB")).astype(float)
    frames.append(np.median(a[:H * 10, :W * 10].reshape(H, 10, W, 10, 3)[:, 3:7, :, 3:7], axis=(1, 3)))
A = np.stack(frames)
n = np.median(A, 0).round().astype(int)
moving = (A.max(0) - A.min(0)).max(2) > 40
Image.fromarray(n.astype(np.uint8)).save(D + "/still.png")
r, g, b = n[..., 0], n[..., 1], n[..., 2]
lum = (r * 3 + g * 6 + b) / 10
YY, XX = np.mgrid[0:H, 0:W]

def poly(p):
    m = Image.new("L", (W, H), 0); ImageDraw.Draw(m).polygon(p, fill=255); return np.asarray(m) > 0
def box(x0, y0, x1, y1):
    return (XX >= x0) & (XX <= x1) & (YY >= y0) & (YY <= y1)
def dil(m, k):
    o = m.copy()
    for dy in range(-k, k + 1):
        for dx in range(-k, k + 1):
            o |= np.roll(np.roll(m, dy, 0), dx, 1)
    return o
def comps(m):
    seen = np.zeros_like(m); out = []
    for y0, x0 in zip(*np.nonzero(m)):
        if seen[y0, x0]: continue
        c = [(y0, x0)]; seen[y0, x0] = 1; i = 0
        while i < len(c):
            y, x = c[i]; i += 1
            for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                yy, xx = y + dy, x + dx
                if 0 <= yy < H and 0 <= xx < W and m[yy, xx] and not seen[yy, xx]:
                    seen[yy, xx] = 1; c.append((yy, xx))
        out.append(c)
    return out
def near(pal, t):
    m = np.zeros((H, W), bool)
    for p in pal:
        m |= (abs(r - p[0]) + abs(g - p[1]) + abs(b - p[2])) < t
    return m

# ---- the big window: its frame is one exact dark colour ----
frame = near([(0x0d, 0x17, 0x28), (0x0a, 0x19, 0x22), (0x0c, 0x17, 0x2a)], 6)
glassArea = poly([(13, 17), (212, 39), (212, 178), (13, 186)])
frame &= glassArea
# the glass ends at the bottom frame bar (behind the bed and the little tree the line just carries on)
bottom = np.full(W, 0)
for x in range(13, 213):
    ys = [y for y in range(150, 190) if frame[y, x]]
    bottom[x] = max(ys) if ys else 0
known = [x for x in range(13, 213) if bottom[x]]
for x in range(13, 213):
    if not bottom[x]: bottom[x] = int(np.interp(x, known, [bottom[k] for k in known]))
glass = glassArea & (YY < bottom[None, :]) & ~frame
tree = dil((g > b - 10) & (g > r + 12) & box(10, 130, 34, 190), 1) | box(14, 170, 32, 190)       # the little tree and its pot
bed = (YY > 168) & (XX < 150) & (lum > 60) & (b - r < 70)
glass &= ~tree & ~bed

# ---- sky: smooth blue areas joined to the top of the panes, down to the horizon (the bay below it is outside) ----
nb = np.zeros((H, W))
for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
    nb = np.maximum(nb, np.abs(n - np.roll(np.roll(n, dy, 0), dx, 1)).sum(2))
smooth = (nb < 40) & (b - r > 45) & (lum > 50)
horizon = 107
cand = glass & (YY < horizon) & smooth
sky = np.zeros((H, W), bool)
for c in comps(cand):
    if len(c) >= 40 and min(p[0] for p in c) < 80:
        for p in c: sky[p] = True
# the light sky near the horizon has cloud bands with edges: big light-blue areas count too (lit windows are small specks)
for c in comps(glass & (YY < horizon) & (b - r > 55) & (lum > 85) & ~sky):
    if len(c) >= 60:
        for p in c: sky[p] = True
# fill the little holes (cloud edges) that are surrounded by sky
for _ in range(2):
    k = sum(np.roll(np.roll(sky, dy, 0), dx, 1).astype(int) for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)))
    sky |= glass & (k >= 3) & (YY < horizon) & (b - r > 40)
outside = glass & ~sky

# ---- lights ----
lights = np.zeros((H, W), bool)
# outside: lit windows, signs and beacons stand out from the dark buildings (and the blinking ones move)
bright = (lum > 95) | ((np.maximum(r, np.maximum(g, b)) - np.minimum(r, np.minimum(g, b)) > 90) & (lum > 55))
lo = outside & bright
for c in comps(lo):
    if len(c) > 24:                                           # a big bright patch is water or haze, not a lamp
        for p in c: lo[p] = False
lights |= lo | (outside & moving)
# inside: the things that shine
lamps = {
    "aircon": (box(266, 39, 280, 46), 90),
    "tv": (box(283, 71, 324, 91), 110),
    "monitor": (box(280, 114, 311, 134), 120),
    "laptop": (box(286, 137, 304, 145), 120),
    "hex": (box(288, 104, 335, 139), 165),
    "clock": (box(328, 131, 350, 145), 130),
    "pc": (box(318, 150, 342, 208), 45),
    "deskled": (box(279, 151, 320, 157), 55),
    "under": (box(292, 168, 304, 180), 45),
}
for name, (m, t) in lamps.items():
    sat = np.maximum(r, np.maximum(g, b)) - np.minimum(r, np.minimum(g, b))
    lights |= m & ((lum > t) | ((sat > 110) & (lum > t * 0.7)))
lights |= moving & box(279, 113, 312, 146)                     # whatever the screens show

M = np.zeros((H, W, 3), np.uint8)
M[..., 0] = sky * 255
M[..., 1] = outside * 255
M[..., 2] = lights * 255
Image.fromarray(M).save(D + "/mask.png")

# ---- light map ----
def blur(m, rad):
    return np.asarray(Image.fromarray((np.clip(m, 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(rad))).astype(float) / 255
# daylight: from the glass into the room, strongest near it; a patch falls on the floor and the bed, the right wall gets a soft wash
day = blur(glass.astype(float), 14) * 1.6
day += poly([(30, 186), (215, 175), (300, 225), (0, 225)]) * 0.55          # floor and bed in front of the window
day += poly([(212, 30), (400, 0), (400, 225), (212, 200)]) * 0.18          # the far wall, softly
day = blur(day, 8)
day[glass | sky] = 0
# the screens and the hexagon lamps light up the wall and desk around them
gy, gx = 124, 308
glow = np.clip(1 - np.hypot((XX - gx) / 62, (YY - gy) / 50), 0, 1) ** 1.6
glow += blur(lights & box(260, 30, 360, 210), 6) * 1.2
glow = np.clip(glow, 0, 1)
glow[glass] = 0
bloom = blur(lights & outside, 3) * 1.5
L = np.stack([np.clip(day, 0, 1), glow, np.clip(bloom, 0, 1)], 2)
Image.fromarray((L * 255).astype(np.uint8)).save(D + "/light.png")
print("sky", sky.sum(), "outside", outside.sum(), "lights", lights.sum())

# ---- spots for the desktop widgets: the hexagon lamps (each a list of its pixels), for the music lights ----
import json
hexes = []
hexm = box(268, 107, 340, 146) & (b > 150) & (b - r > 35) & (lum > 95)
hexm &= ~box(278, 114, 309, 135) & ~box(284, 135, 307, 149) & ~box(327, 132, 349, 144)      # not the monitor or the laptop under it, not the clock
for c in comps(hexm):
    if len(c) >= 12:
        hexes.append(sorted([[int(x), int(y)] for y, x in c]))
hexes.sort(key=lambda h: sum(p[0] for p in h) / len(h))
col = lambda x, y: "#%02x%02x%02x" % tuple(int(v) for v in n[y, x])
pts = lambda m: [[int(x), int(y)] for y, x in zip(*np.nonzero(m))]
# the ceiling lamp: the dark row under its long bar (lit up when it's on)
bar = box(258, 4, 342, 28) & (np.abs(n - [0x1c, 0x2a, 0x4f]).sum(2) < 8)
under = []
for x in range(258, 343):
    ys = [y for y in range(4, 29) if bar[y, x]]
    if len(ys) >= 1 and x != 270: under.append([x, max(ys) + 1])
# LEDs: the strip along the desk, the box under the desk, the PC's blue edges
blue = (b > 150) & (b - r > 90)
deskled = pts(box(279, 152, 322, 158) & blue)
underled = pts(box(292, 168, 305, 180) & ((b > 150) | (r > 150)))
pcblue = pts(box(318, 150, 342, 208) & blue & ~box(322, 157, 334, 162))
# the PC's grille: the zig-zag rows inside its front (the fans move them)
grille = {"%d,%d" % (x, y): col(x, y) for x in range(323, 334) for y in range(164, 201) if not blue[y, x]}
# the aircon's little display: its digits, and the display without them
digit = box(266, 38, 282, 46) & (b > 120)
plain = {}
for x in range(264, 283):
    for y in range(37, 47):
        if digit[y, x]:
            k = 1
            while digit[y, x - k] if x - k >= 0 else False: k += 1
            plain["%d,%d" % (x, y)] = col(x - k, y)
# the cat curled on the bed: its dark pixels
cat = []
for t in (34, 38, 42, 46):
    for c in comps(box(56, 186, 92, 208) & (lum < t)):
        if (198, 66) in c: cat = [[int(x), int(y)] for y, x in c]
    print("cat at", t, len(cat))
    if len(cat) > 200: break
# the plant by the window: the tips of its leaves (where flowers open)
leaf = box(20, 136, 40, 192) & (g > r + 12) & (g >= b - 25)
tips = sorted([[int(x), int(y)] for y, x in zip(*np.nonzero(leaf)) if not leaf[y - 1, x] and not leaf[y - 1, x - 1] and not leaf[y - 1, x + 1]], key=lambda p: p[1])
pick = []
for p in tips:
    if p[0] >= 21 and all(abs(p[0] - q[0]) + abs(p[1] - q[1]) > 5 for q in pick): pick.append(p)
print("plant", int(leaf.sum()), "tips", pick[:8])
shown = [p for h in hexes for p in h] + deskled + underled + pcblue + pts(leaf)
json.dump({"hexes": hexes, "colours": {"%d,%d" % (x, y): col(x, y) for x, y in shown}, "plantTips": pick[:6], "plant": pts(leaf),
           "lamp": under, "deskled": deskled, "underled": underled, "pcblue": pcblue, "grille": grille,
           "airDigits": pts(digit), "airPlain": plain, "airBox": [264, 36, 20, 12], "airText": [268, 41], "airStep": -1, "airTall": True, "airInk": ["#3cb2f2", "#3a6fd0"], "plantBox": [20, 136, 20, 56], "deskBox": [279, 150, 64, 59], "cat": cat, "catCol": col(66, 198)}, open(D + "/spots.json", "w"))
print("hexes", [len(h) for h in hexes], "lamp", len(under), "deskled", len(deskled), "underled", len(underled), "pcblue", len(pcblue), "grille", len(grille), "air", int(digit.sum()), "cat", len(cat))
