# Finds the tempo of what is playing, for things that should move steadily with a song (the DJ cat): beat.py feeds it when asked for "tempo".
# It listens to every start of a sound (kicks, claps, hats, notes), looks for the gap that keeps repeating, and then holds on to it.
import math

STEP = 0.01             # seconds a slice
KEEP = 800              # 8 seconds
LO, HI = 34, 86         # a beat is 0.34 .. 0.86 s (70 .. 176 a minute)


class Tempo:
    def __init__(self):
        self.low = []                           # how much starts in each slice, the bass counted twice
        self.pl = self.ph = 0.0
        self.n = 0                              # slices heard so far
        self.home = 0.0                         # the tempo it found, in slices a beat (0 = not known yet)
        self.period = 0.0                       # ... and as it is right now
        self.beat = 0.0                         # when a beat was (slices)
        self.hush = 0
        self.other = 0                          # how often in a row something else fitted better

    def feed(self, low, high):
        """One slice (10 ms) of loudness: the bass, and the rest."""
        l, h = math.log10(low + 100), math.log10(high + 100)
        fl, fh = max(0.0, l - self.pl), max(0.0, h - self.ph)
        self.pl, self.ph = l, h
        if self.n:
            self.low.append(fl * 2 + fh)
            del self.low[:-KEEP]
        self.n += 1
        self.hush = self.hush + 1 if low + high < 50 else 0
        if self.hush == 150:                    # silence: whatever comes next is new
            self.__init__()

    def look(self):
        """-> (seconds between beats, seconds since the last one), or None while it isn't sure."""
        m = len(self.low)
        if m < 350:
            return None
        avg = sum(self.low) / m
        x = [v - avg for v in self.low]
        x = [(x[max(0, i - 1)] + x[i] * 2 + x[min(m - 1, i + 1)]) for i in range(m)]
        zero = sum(v * v for v in x) or 1
        ac = [0.0] * (HI * 4 + 4)
        for lag in range(LO - 2, min(len(ac), m - 100)):
            ac[lag] = sum(map(float.__mul__, x[lag:], x)) / zero * m / (m - lag)
        at = lambda p: ac[int(p)] * (1 - p % 1) + ac[int(p) + 1] * (p % 1)
        fit = lambda p: (at(p) + at(2 * p) + 0.5 * at(3 * p) + at(4 * p)) / 3.5
        like = lambda p: fit(p) * math.exp(-0.5 * (math.log2(p / 48) / 0.9) ** 2)
        best = max((LO + i * 0.25 for i in range((HI - LO) * 4)), key=like)
        moved = False
        if self.home:                           # small steps around the tempo it found, never creeping away from it
            near = max((self.home * (1 + k / 400) for k in range(-6, 7)), key=fit)
            if like(best) > 0.12 and like(near) < 0.7 * like(best):
                self.other += 1
            else:
                self.other = 0
            if self.other >= 4:                 # something else for 4 looks in a row: a new tempo
                self.home, self.other, moved = best, 0, True
            else:
                best = near if fit(near) > 0.08 else self.period
        elif fit(best) < 0.12:
            return None
        else:
            self.home, moved = best, True
        self.period = best
        # where the beats fall: lay the last 5 seconds over each other, one beat long
        span = min(m, 500)
        base = self.n - span
        w = max(12, round(best))
        lay = [0.0] * w
        for i, v in enumerate(self.low[-span:]):
            lay[int(((base + i) % best) / best * w) % w] += v
        lay = [lay[i - 1] + 2 * lay[i] + lay[(i + 1) % w] for i in range(w)]
        spot = max(range(w), key=lay.__getitem__)
        if not moved:                           # stay on the side of the beat it was on, unless the other is clearly it
            old = round((self.beat % best) / best * w)
            mine = max(((old + d) % w for d in range(-4, 5)), key=lay.__getitem__)
            if lay[mine] >= 0.6 * lay[spot]:
                spot = mine
        self.beat = self.n - ((self.n - (spot + 0.5) / w * best) % best)
        return best * STEP, (self.n - self.beat) * STEP
