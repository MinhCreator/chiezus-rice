#!/usr/bin/env python3
# Hears the kicks in whatever is playing, right as they start: prints a line for each one (Sys.qml runs it while music plays).
# cava needs a long bit of sound to tell the low notes apart, so beats taken from it come late; this only follows how loud
# the bass is, 5 ms at a time.   Testing: beat.py times   prints the time of each kick
# beat.py tempo   also says how fast the song is, every 2 seconds:  tempo SECONDS-A-BEAT SECONDS-SINCE-THE-LAST-ONE  (tempo.py)
import array, math, os, select, signal, subprocess, sys, time

RATE, HOP = 6000, 30
STAMP = "times" in sys.argv
TEMPO = "tempo" in sys.argv
K = 1 - math.exp(-2 * math.pi * 220 / RATE)         # keeps the low end
signal.signal(signal.SIGTERM, lambda *_: sys.exit(0))


def listen():
    """Follow the speakers until they go quiet or change (then it's opened again)."""
    # (parec hands the sound over every 10 ms; pw-record does it in big late lumps)
    rec = subprocess.Popen(["parec", "-d", "@DEFAULT_MONITOR@", "--rate=%d" % RATE, "--channels=1", "--format=s16le",
                            "--latency-msec=10", "--client-name=cute-beat", "--raw"], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
    fd, buf = rec.stdout.fileno(), b""
    a = b = peak = now = quiet = 0.0
    if TEMPO:
        from tempo import Tempo
        song, low, high, half = Tempo(), 0.0, 0.0, False
    last, armed, hist = -1.0, True, [0.0] * 24      # the last 120 ms, in dB
    try:
        while quiet < 3:
            if not select.select([fd], [], [], 3)[0]:
                return
            got = os.read(fd, 4096)
            if not got:
                return
            buf += got
            while len(buf) >= HOP * 2:
                raw, buf = array.array("h", buf[:HOP * 2]), buf[HOP * 2:]
                e = 0.0
                for v in raw:
                    a += K * (v - a)
                    b += K * (a - b)
                    e += b * b
                now += HOP / RATE
                if TEMPO:                                       # two of these make one slice for the tempo
                    low, high, half = low + e, high + sum(v * v for v in raw), not half
                    if not half:
                        song.feed(low / HOP / 2, high / HOP / 2)
                        low = high = 0.0
                        if song.n % 200 == 0 and (t := song.look()):
                            print("tempo %.4f %.4f" % t, flush=True)
                quiet = quiet + HOP / RATE if e < 1 else 0.0
                db = 10 * math.log10(e / HOP + 1)
                peak = max(db, peak - 4 * HOP / RATE)           # how loud the kicks have been lately
                rise = db - sum(hist[:20]) / 20                 # against just before now
                hist = hist[1:] + [db]
                if rise < 3:
                    armed = True
                if armed and rise > 5 and db > 36 and db > peak - 6 and now - last > 0.2:
                    last, armed = now, False
                    print("beat", time.time() if STAMP else "", flush=True)
    finally:
        rec.kill()
        rec.wait()


try:
    while True:
        began = time.time()
        listen()
        if time.time() - began < 1:
            time.sleep(1)
except (KeyboardInterrupt, BrokenPipeError):
    pass
except FileNotFoundError:                            # no parec here: the widgets go on with cava's beats
    sys.exit(1)
