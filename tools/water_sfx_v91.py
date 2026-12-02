"""V91: softer pool sounds (the user found the V68 splash and the V69 wading steps shrill).
water_splash.wav - jumping / falling into a pool: a round low plop and a muffled wash of water, a few low bubbles.
paw_water_0..3.wav - a step while wading: a slow, soft swish of water round the leg.
Kept in the mid range (roughly 150 Hz - 2 kHz) so it still carries on laptop speakers, with nothing hissy above it
and no sharp attack. fountain_loop.wav is left as it was. Pure Python."""
import math, random, struct, wave
from pathlib import Path

RATE = 32000
DIR = Path(__file__).resolve().parents[1] / 'assets/audio'


def write(name, samples, peak=.7):
    top = max(1e-6, max(abs(s) for s in samples))
    with wave.open(str(DIR / name), 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(RATE)
        w.writeframes(b''.join(struct.pack('<h', int(s / top * peak * 32000)) for s in samples))
    print('wrote', name, round(len(samples) / RATE, 2), 's')


class Band:
    """Two one-pole filters: a gentle band-pass for shaping noise."""
    def __init__(self, lo, hi):
        self.a_hi = 1 - math.exp(-2 * math.pi * hi / RATE); self.a_lo = 1 - math.exp(-2 * math.pi * lo / RATE)
        self.l1 = self.l2 = 0.0

    def __call__(self, x):
        self.l1 += (x - self.l1) * self.a_hi
        self.l2 += (self.l1 - self.l2) * self.a_lo
        return self.l1 - self.l2


class Low:
    """A two-pole low-pass (two one-poles in a row) to take the edge off the whole mix."""
    def __init__(self, hz):
        self.a = 1 - math.exp(-2 * math.pi * hz / RATE); self.y1 = self.y2 = 0.0

    def __call__(self, x):
        self.y1 += (x - self.y1) * self.a; self.y2 += (self.y1 - self.y2) * self.a
        return self.y2


def bubble(t, f0, dur, rise=.5):
    if t < 0 or t > dur:
        return 0.0
    return math.sin(2 * math.pi * f0 * (1 + rise * t / dur) * t) * math.sin(math.pi * t / dur) * math.exp(-3 * t / dur)


def splash():
    rng = random.Random(91); n = int(RATE * 1.2); out = []
    wash, body, soft = Band(140, 1100), Band(90, 450), Low(2000)
    bubbles = [(rng.uniform(.15, .8), rng.uniform(260, 620), rng.uniform(.05, .11), rng.uniform(.05, .12)) for _ in range(12)]
    for i in range(n):
        t = i / RATE
        f = 120 * math.exp(-t * 5) + 48                       # the plop, low and round
        s = .8 * math.sin(2 * math.pi * f * t) * min(1.0, t / .012) * math.exp(-t * 9)
        x = rng.uniform(-1, 1)
        s += 1.1 * wash(x) * min(1.0, t / .035) * math.exp(-t * 4.2)   # the water closing in, a soft attack
        s += .9 * body(x) * min(1.0, t / .05) * math.exp(-t * 3.0)
        for start, f0, dur, g in bubbles:
            s += g * bubble(t - start, f0, dur)
        out.append(soft(s) * min(1.0, (1.2 - t) / .15))
    return out


def water_step(seed):
    rng = random.Random(seed); n = int(RATE * .5); out = []
    swish, low, soft = Band(220, 1300), Band(100, 420), Low(1800)
    t0 = rng.uniform(0, .02)
    bubbles = [(rng.uniform(.12, .34), rng.uniform(300, 700), rng.uniform(.04, .08), rng.uniform(.04, .09)) for _ in range(3)]
    for i in range(n):
        t = i / RATE; u = max(0.0, t - t0)
        x = rng.uniform(-1, 1)
        rise = min(1.0, u / .045)                                     # eases in: a swish, not a slap
        s = 1.0 * swish(x) * rise * math.exp(-u * 7.5) + .8 * low(x) * min(1.0, u / .06) * math.exp(-u * 6)
        for start, f0, dur, g in bubbles:
            s += g * bubble(t - start, f0, dur)
        out.append(soft(s) * min(1.0, (.5 - t) / .08))
    return out


write('water_splash.wav', splash(), .62)
for k in range(4):
    write('paw_water_%d.wav' % k, water_step(910 + k), .6)
