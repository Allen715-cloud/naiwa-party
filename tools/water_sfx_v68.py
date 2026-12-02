"""V68: synthesize the pool sounds - water_splash.wav (jumping / walking into a pool: a deep plop, the
splash crown and bubbles rising), paw_water_0..3.wav (V69: footsteps while wading) and fountain_loop.wav (the
奶蛙 fountain's stream pouring into the pool, loops seamlessly). Pure Python."""
import math, random, struct, wave
from pathlib import Path

RATE = 32000
DIR = Path(__file__).resolve().parents[1] / 'assets/audio'


def write(name, samples):
    DIR.mkdir(parents=True, exist_ok=True)
    with wave.open(str(DIR / name), 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(RATE)
        w.writeframes(b''.join(struct.pack('<h', int(max(-1.0, min(1.0, s)) * 32000)) for s in samples))
    print('wrote', name, round(len(samples) / RATE, 2), 's')


class Band:
    """Two one-pole filters: a crude band-pass for shaping noise."""
    def __init__(self, lo, hi):
        self.a_hi = 1 - math.exp(-2 * math.pi * hi / RATE); self.a_lo = 1 - math.exp(-2 * math.pi * lo / RATE)
        self.l1 = self.l2 = 0.0

    def __call__(self, x):
        self.l1 += (x - self.l1) * self.a_hi          # low-pass at hi
        self.l2 += (self.l1 - self.l2) * self.a_lo    # minus a low-pass at lo
        return self.l1 - self.l2


def bubble(t, f0, dur, rise=.9):
    """Minnaert bubble: a sine whose pitch rises as it decays."""
    if t < 0 or t > dur:
        return 0.0
    f = f0 * (1 + rise * t / dur)
    return math.sin(2 * math.pi * f * t) * math.exp(-5.5 * t / dur)


def splash():
    rng = random.Random(68); n = int(RATE * 1.1); out = []
    crown, spray = Band(300, 2600), Band(1800, 7000)
    bubbles = [(rng.uniform(.10, .75), rng.uniform(500, 1400), rng.uniform(.03, .08), rng.uniform(.10, .30)) for _ in range(22)]
    for i in range(n):
        t = i / RATE
        # The plop: a low thump whose pitch drops as the cavity closes.
        f = 190 * math.exp(-t * 7) + 55
        s = .75 * math.sin(2 * math.pi * f * t) * math.exp(-t * 16)
        # Splash crown: bandpassed noise, fast attack, ~.35 s tail; spray hiss on top.
        x = rng.uniform(-1, 1)
        env = min(1.0, t / .008) * math.exp(-t * 6.5)
        s += .9 * crown(x) * env + .35 * spray(x) * min(1.0, t / .02) * math.exp(-t * 9)
        # Droplets falling back and bubbles rising.
        for start, f0, dur, g in bubbles:
            s += g * bubble(t - start, f0, dur)
        out.append(s * min(1.0, (1.1 - t) / .05) * .8)
    return out


def fountain():
    rng = random.Random(70); length = 4.0; n = int(RATE * length); fade = int(RATE * .5)
    pour, hiss = Band(200, 1800), Band(1500, 6000)
    bubbles = []
    t = 0.0
    while t < length + .5:
        bubbles.append((t, rng.uniform(450, 1600), rng.uniform(.02, .06), rng.uniform(.04, .12))); t += rng.uniform(.015, .06)
    raw = []
    for i in range(n + fade):
        t = i / RATE
        x = rng.uniform(-1, 1)
        wob = .8 + .2 * math.sin(2 * math.pi * 1.3 * t) * math.sin(2 * math.pi * .37 * t)
        s = .9 * pour(x) * wob + .35 * hiss(x)
        for start, f0, dur, g in bubbles:
            if start <= t <= start + dur:
                s += g * bubble(t - start, f0, dur, .7)
        raw.append(s * .55)
    # Seamless loop: crossfade the extra tail into the head.
    out = raw[:n]
    for i in range(fade):
        k = i / fade
        out[i] = raw[n + i] * (1 - k) + raw[i] * k
    return out


def water_step(seed):
    """V69: a footstep in waist-deep water - a bright slosh, the water closing round the leg and a few
    drops falling back. Mid/high content so it carries on laptop speakers (the V68 wade was too low)."""
    rng = random.Random(seed); n = int(RATE * .42); out = []
    slosh, body = Band(700, 4200), Band(260, 1200)
    t0 = rng.uniform(0, .015)
    bubbles = [(rng.uniform(.06, .30), rng.uniform(900, 2600), rng.uniform(.02, .05), rng.uniform(.10, .22)) for _ in range(5)]
    for i in range(n):
        t = i / RATE
        x = rng.uniform(-1, 1)
        u = max(0.0, t - t0)
        s = 1.1 * slosh(x) * min(1.0, u / .006) * math.exp(-u * 16) + .9 * body(x) * min(1.0, u / .02) * math.exp(-u * 9)
        s += .25 * math.sin(2 * math.pi * (160 + 90 * math.exp(-u * 30)) * u) * math.exp(-u * 22)
        for start, f0, dur, g in bubbles:
            s += g * bubble(t - start, f0, dur, .8)
        out.append(s * min(1.0, (.42 - t) / .04) * .85)
    return out


write('water_splash.wav', splash())
for k in range(4):
    write('paw_water_%d.wav' % k, water_step(80 + k))
write('fountain_loop.wav', fountain())
