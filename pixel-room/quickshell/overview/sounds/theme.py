#!/usr/bin/env python3
"""The welcome movie's little theme (Welcome.qml plays it on a loop). 12 bars, C Am F G, soft chiptune. Rerun to rebuild."""
import math, os, random, struct, wave
HERE = os.path.dirname(os.path.abspath(__file__)); SR = 24000; BPM = 96
E8 = 60 / BPM / 2; BAR = E8 * 8; BARS = 12; LEN = BAR * BARS
buf = [0.0] * int(SR * (LEN + 2))
def hz(m): return 440 * 2 ** ((m - 69) / 12)
def add(t, m, dur, vol, kind="tri", vib=0.0):
    f = hz(m); n = int(SR * dur); s0 = int(SR * t); lp = 0.0; a = math.exp(-2 * math.pi * 2200 / SR); ph = 0.0
    for i in range(n):
        ph = (ph + f * (1 + vib * math.sin(2 * math.pi * 5.5 * i / SR) * min(1, i / (SR * 0.15))) / SR) % 1
        v = 4 * abs(ph - 0.5) - 1 if kind == "tri" else (0.6 if ph < 0.25 else -0.2)
        lp = (1 - a) * v + a * lp
        env = min(1, i / (SR * 0.006)) * (1 - i / n) ** 1.3
        buf[s0 + i] += lp * vol * env
chords = [[48, 52, 55], [45, 48, 52], [41, 45, 48], [43, 47, 50]]          # C Am F G
mel = [[76, None, 79, None, 84, None, 83, 81], [79, None, 76, None, 72, None, 74, 76], [77, None, 81, None, 79, 77, 76, None], [74, None, 71, None, 74, None, 79, None],
       [72, 76, 79, 84, 83, 79, 76, 79], [81, None, 79, 76, 72, None, 76, None], [77, 81, 84, 81, 79, 77, 76, 74], [79, None, None, None, 74, 76, 79, None],
       [76, None, 79, None, 84, None, 83, 81], [79, None, 76, None, 72, None, 74, 76], [77, None, 81, None, 79, 77, 76, None], [74, None, 79, None, 77, 76, 74, None]]
random.seed(7)
for b in range(BARS):
    ch = chords[b % 4]; t0 = b * BAR
    add(t0, ch[0] - 12, E8 * 3.6, 0.32); add(t0 + E8 * 4, ch[0] - 12, E8 * 3.6, 0.28)              # bass
    for j in range(8): add(t0 + j * E8, ch[[0, 1, 2, 1, 0, 1, 2, 1][j]] + 12, E8 * 0.8, 0.07, "sq")  # arpeggio
    row = mel[b]
    for j, m in enumerate(row):
        if m is None: continue
        k = j + 1
        while k < 8 and row[k] is None: k += 1
        add(t0 + j * E8, m, E8 * (k - j) * 0.92, 0.2, "tri", 0.004)
    for j in range(8):                                                                               # soft hat on the off beats
        if j % 2:
            s0 = int(SR * (t0 + j * E8)); lp = 0.0
            for i in range(int(SR * 0.03)): lp += 0.6 * (random.uniform(-1, 1) - lp); buf[s0 + i] += lp * 0.025 * (1 - i / (SR * 0.03)) ** 2
n = int(SR * LEN)
for i in range(len(buf) - n): buf[i] += buf[n + i]          # the tail wraps round, so the loop is seamless
out = buf[:n]; g = 0.55 / max(map(abs, out))
with wave.open(f"{HERE}/theme.wav", "wb") as w:
    w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(b"".join(struct.pack("<h", int(v * g * 32767)) for v in out))
