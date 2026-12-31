#!/usr/bin/env python3
"""Tiny sounds for my panels: one soft, round game-boy-like note each, short and quiet. Rerun to rebuild."""
import math, os, struct, wave
HERE = os.path.dirname(os.path.abspath(__file__)); SR = 48000
def note(f, ms, vol=1.0):
    """triangle wave with the edge filtered off, quick fade in, smooth fade out"""
    n = int(SR * ms / 1000); out = []; lp = 0.0; a = math.exp(-2 * math.pi * 1500 / SR)
    for i in range(n):
        p = (f * i / SR) % 1; v = 4 * abs(p - 0.5) - 1
        lp = (1 - a) * v + a * lp
        out.append(lp * vol * min(1, i / (SR * 0.004)) * (1 - i / n) ** 2.2)
    return out
def seq(*notes, gap=55):
    k = int(SR * gap / 1000); buf = [0.0] * (k * (len(notes) - 1) + max(map(len, notes)))
    for j, n in enumerate(notes):
        for i, v in enumerate(n): buf[j * k + i] += v
    return buf
def save(name, s, peak):
    g = 1.4 * peak / max(map(abs, s))
    with wave.open(f"{HERE}/{name}.wav", "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(b"".join(struct.pack("<h", int(v * g * 32767)) for v in s + [0.0] * 960))
C, D, E, G, A, C2 = 523.25, 587.33, 659.26, 783.99, 440.0, 1046.5
save("tap", note(D, 55), 0.20)
save("tick", note(G, 22), 0.07)
save("open", seq(note(A, 60, .7), note(D, 90)), 0.16)
save("on", seq(note(C, 55, .8), note(G, 95)), 0.20)
save("off", seq(note(G, 55, .8), note(C, 95)), 0.18)
save("ok", seq(note(C, 70, .8), note(E, 70, .9), note(G, 150), gap=70), 0.22)
save("bad", seq(note(A, 80), note(349.23, 130), gap=80), 0.20)
import random; random.seed(3)
def click(ms, vol):      # camera shutter: two short soft bits of noise
    out = []; lp = 0.0
    for i in range(int(SR * ms / 1000)): lp += 0.35 * (random.uniform(-1, 1) - lp); out.append(lp * vol * (1 - i / (SR * ms / 1000)) ** 3)
    return out
save("snap", seq(click(45, 1), click(70, .7), gap=85), 0.20)
# the welcome (Welcome.qml): bun talking, hopping, saying hi and cheering
def slide(f0, f1, ms, vol=1.0):
    n = int(SR * ms / 1000); out = []; lp = 0.0; a = math.exp(-2 * math.pi * 1500 / SR); ph = 0.0
    for i in range(n):
        ph = (ph + (f0 + (f1 - f0) * i / n) / SR) % 1; v = 4 * abs(ph - 0.5) - 1
        lp = (1 - a) * v + a * lp
        out.append(lp * vol * min(1, i / (SR * 0.003)) * (1 - i / n) ** 1.6)
    return out
save("blip", note(E * 2, 18), 0.05)
save("hop", slide(C, C2, 90), 0.12)
save("hello", seq(note(G, 70, .8), note(C2, 70, .9), note(E * 2, 70, .9), note(G * 2, 170), gap=85), 0.18)
save("yay", seq(note(C, 70, .7), note(E, 70, .8), note(G, 70, .8), note(C2, 90, .9), note(G, 60, .7), note(C2, 220), gap=90), 0.20)
# the welcome movie: the iris closing/opening between chapters, the title drop
save("iris", slide(C2, A, 170), 0.10)
save("irisup", slide(A, C2, 170), 0.10)
def chord(fs, ms):
    n = max(len(note(f, ms)) for f in fs); out = [0.0] * n
    for f in fs:
        for i, v in enumerate(note(f, ms, 0.5)): out[i] += v
    return out
save("title", seq(note(C, 90, .6), note(G, 90, .7), chord([C2, E * 2, G * 2], 520), gap=110), 0.22)
# the welcome movie's toys: paint splat, a knock, a map pin, the clipboard eating, the piano floor
def noise(ms, vol=1.0, cut=0.35, power=2.0):
    out = []; lp = 0.0; n = int(SR * ms / 1000)
    for i in range(n): lp += cut * (random.uniform(-1, 1) - lp); out.append(lp * vol * (1 - i / n) ** power)
    return out
def thump(f, ms, vol=1.0):
    n = int(SR * ms / 1000); return [math.sin(2 * math.pi * f * (1 - 0.4 * i / n) * i / SR) * vol * (1 - i / n) ** 3 for i in range(n)]
save("splat", seq(noise(140, 1, 0.25, 1.4), slide(G, A / 2, 160, .5), gap=10), 0.20)
save("knock", seq(thump(170, 70), thump(160, 70), gap=150), 0.30)
save("pin", seq(slide(C2 * 1.5, G, 90, .6), thump(220, 60, .8), gap=90), 0.20)
save("claw", seq(noise(24, .5, 0.5, 2.5), slide(C, G, 70, .5), gap=30), 0.10)                    # the claw machine (Super+.): it closes,
save("plop", seq(slide(C2, E, 60, .8), thump(200, 50, .6), gap=45), 0.16)                      # and it drops
save("golden", seq(note(G, 60, .7), note(C2, 60, .8), note(E * 2, 60, .8), note(G * 2, 60, .8), note(C2 * 2, 240), gap=62), 0.16)
save("nom", seq(note(E, 45), note(C, 45), note(E, 45), note(C, 70), gap=75), 0.18)
for i, f in enumerate([C, D, E, G, A * 2, C2, D * 2, E * 2]): save("p%d" % i, note(f, 320), 0.20)
save("static", noise(110, 1, 0.9, 0.6), 0.05)      # between two stations (the tuner in the sound panel)
# the equalizer (EqPage.qml): a cassette goes in, then its own little run, one note for each heart as it lands: the higher the heart, the
# higher the note (the numbers are the presets of ~/.local/bin/cute-eq; flat has no shape, so it gets a small hill). e0-e8 = a heart being dragged, low to high.
STEPS = [f * o for o in (0.5, 1, 2) for f in (C, D, E, G, A * 2)]
def pick(db): return STEPS[max(0, min(14, 7 + round(db * 0.8)))]
EQ = {"flat": "-3 -2 -1 0 1 2 1 0 -1 0", "bass": "5 7 5 2 1 0 0 0 1 2", "treble": "-2 -1 0 1 2 3 4 5 6 6", "vocal": "-2 -1 1 3 5 5 4 2 1 0", "pop": "2 4 2 0 1 2 4 2 1 2",
      "rock": "5 4 2 -1 -2 -1 2 4 5 6", "jazz": "3 3 1 1 1 1 2 1 2 3", "classic": "0 1 2 2 2 2 1 2 3 4", "custom": "-4 -3 -2 -1 0 1 2 3 4 5"}
for name, line in EQ.items():
    l = [int(x) for x in line.split()]
    save("eq-" + name, [0.0] * int(SR * 0.07) + seq(*[note(pick(v), 230 if i == 9 else 95, 1 if i == 9 else 0.55 + 0.03 * i) for i, v in enumerate(l)], gap=38), 0.13)
save("tape", seq(noise(26, .5, 0.5, 2.5), thump(150, 80, 1), noise(20, .25, 0.6, 2.5), gap=45), 0.24)
for i in range(9): save("e%d" % i, note(pick(-8 + i * 2), 60), 0.10)
# the power keys (SystemPanel.qml): hold-* runs along for the second you hold a key (restart climbs, turn off sinks as the ghost empties,
# log out wobbles down the stairs), bye-* when it goes through, letgo when you let go too early
def ladder(l, gap): return seq(*[note(STEPS[k], 210, 0.45 + 0.055 * i) for i, k in enumerate(l)], gap=gap)
save("hold-reboot", ladder([3, 4, 5, 6, 7, 8, 9, 10, 11, 12], 100), 0.15)
save("hold-poweroff", ladder([12, 11, 10, 9, 8, 7, 6, 5, 4, 3], 100), 0.15)
save("hold-exit", ladder([9, 10, 8, 9, 7, 8, 6, 7, 5, 6], 100), 0.15)
save("bye-reboot", seq(note(G, 70, .7), note(C2, 70, .85), note(E * 2, 90, .9), note(G * 2, 260), gap=75), 0.18)
save("bye-poweroff", seq(note(E, 160, .9), note(C, 160, .8), chord([A / 2, C, E], 480), gap=130), 0.20)
save("bye-exit", seq(note(G, 90, .9), note(E, 90, .8), note(C, 260, .9), gap=95), 0.18)
save("letgo", slide(E, A / 1.5, 120), 0.12)
