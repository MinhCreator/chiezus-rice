# Paints out the wall posters that the desktop notes hang over, so the notes don't look stacked on top of them.
# Output: clean.png (400x225), see-through except where a poster was; the meter skins draw it under their paper.
import numpy as np
from PIL import Image
D = __import__("os").path.dirname(__file__) or "."
a = np.asarray(Image.open(D + "/still.png").convert("RGB")).astype(float)
H, W, _ = a.shape
posters = {"rezearc": (331, 39, 368, 90), "icchrze": (335, 89, 363, 128), "figure": (256, 58, 279, 90)}   # x0, y0, x1, y1 (inclusive-exclusive)
out = np.zeros((H, W, 4), np.uint8)
inside = np.zeros((H, W), bool)
for x0, y0, x1, y1 in posters.values(): inside[y0:y1, x0:x1] = True
for name, (x0, y0, x1, y1) in posters.items():
    ring = np.concatenate([a[y0 - 2:y1 + 2, x0 - 2], a[y0 - 2:y1 + 2, x1 + 1], a[y0 - 2, x0 - 2:x1 + 2], a[y1 + 1, x0 - 2:x1 + 2]])
    med = np.median(ring, 0)
    ok = lambda p: np.abs(p - med).sum() < 70                       # looks like plain wall, not another poster
    pal = np.unique(np.round(ring[[ok(p) for p in ring]]).astype(int), axis=0)
    for y in range(y0, y1):
        for x in range(x0, x1):
            got, wt = np.zeros(3), 0.0
            dirs = ((-1, 0), (1, 0), (0, -1), (0, 1)) if name == "figure" else ((-1, 0), (1, 0), (0, 1))     # signs hang above the right ones
            for dx, dy in dirs:          # nearest plain wall each way, nearer counts more
                i, j = x, y
                while 0 <= i < W and 0 <= j < H and inside[j, i]: i += dx; j += dy
                for _ in range(3):
                    if not (0 <= i < W and 0 <= j < H): break
                    if ok(a[j, i]):
                        d = abs(i - x) + abs(j - y); got += a[j, i] / d; wt += 1 / d; break
                    i += dx; j += dy
            c = got / wt if wt else med
            c = pal[np.argmin(((pal - c) ** 2).sum(1))] if len(pal) else c   # keep to the wall's own paints
            out[y, x] = [*np.round(c).astype(int), 255]
Image.fromarray(out).save(D + "/clean.png")
print("ok")
