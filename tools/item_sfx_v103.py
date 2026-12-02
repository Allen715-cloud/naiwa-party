"""V103: the sledgehammer's and the food's sounds, remade (pure Python).
dk_hit_heavy  a deep, dull impact: a falling sub thump, a body punch and a short dark knock, nothing that rings
dk_swing_heavy  the low whoosh of the hammer coming down, peaking where the blow lands (.32 s)
dk_gulp  drinking: three gulps, each a rising glug, a bubble and the throat's swallow
dk_eat   biting a crisp chocolate shell: a snap, then crunchy chews
dk_chew  chewing something crisp and a little fibrous
Crunch is made of many tiny cracks (short damped resonances at random pitches), not filtered noise: that is what
reads as something brittle breaking. Everything is kept under ~5 kHz: inside a mouth, and not shrill.
Writes assets/audio/*.wav."""
import math, random, struct, wave
from pathlib import Path

RATE = 32000
OUT = Path(__file__).resolve().parents[1] / 'assets/audio'
rng = random.Random(103)


def write(name, s, peak_to=.9):
    peak = max(1e-6, max(abs(x) for x in s))
    with wave.open(str(OUT / (name + '.wav')), 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(RATE)
        w.writeframes(b''.join(struct.pack('<h', int(x / peak * peak_to * 32000)) for x in s))
    print('SFX', name, round(len(s) / RATE, 2), 's')


def noise_lp(n, cutoff):
    a = math.exp(-2 * math.pi * cutoff / RATE); y = 0.0; out = []
    for _ in range(n):
        y = a * y + (1 - a) * rng.uniform(-1, 1); out.append(y)
    return out


def lowpass(s, cutoff):
    a = math.exp(-2 * math.pi * cutoff / RATE); y = 0.0; out = []
    for x in s:
        y = a * y + (1 - a) * x; out.append(y)
    return out


def chirp(s, t0, f0, f1, length, attack, decay, amp):
    """A sine sweeping f0 -> f1 over length, starting at t0."""
    ph = 0.0
    for i in range(int(RATE * length)):
        j = int(t0 * RATE) + i
        if j >= len(s):
            break
        t = i / RATE; f = f0 + (f1 - f0) * min(1.0, t / length); ph += 2 * math.pi * f / RATE
        s[j] += min(1.0, t / attack) * math.exp(-t / decay) * math.sin(ph) * amp


def burst(s, t0, cutoff, length, attack, decay, amp):
    for i, x in enumerate(noise_lp(int(RATE * length), cutoff)):
        j = int(t0 * RATE) + i
        if j >= len(s):
            break
        t = i / RATE
        s[j] += min(1.0, t / attack) * math.exp(-t / decay) * x * amp


def crackle(s, t0, length, per_second, f_lo, f_hi, amp):
    """Brittle fracture: a shower of tiny cracks, thick at first, thinning out."""
    t = 0.0
    while t < length:
        fade = (1 - t / length) ** 1.5
        t += rng.expovariate(per_second * (.25 + fade))
        size = rng.random() ** 3 * fade * amp   # mostly small, now and then a big one
        f = math.exp(rng.uniform(math.log(f_lo), math.log(f_hi))); decay = rng.uniform(.0008, .0028)
        for i in range(int(RATE * decay * 6)):
            j = int((t0 + t) * RATE) + i
            if j >= len(s):
                break
            u = i / RATE
            s[j] += math.exp(-u / decay) * math.sin(2 * math.pi * f * u) * size


# ---- the sledgehammer's blow
s = [0.0] * int(RATE * 1.0)
chirp(s, 0, 66, 34, .55, .002, .26, .75)      # the weight landing
chirp(s, 0, 150, 84, .16, .001, .07, 1.35)    # the body of the blow (what small speakers can carry)
chirp(s, 0, 230, 130, .09, .001, .035, .7)
burst(s, 0, 300, .30, .001, .08, 3.2)         # dull thud
burst(s, 0, 1000, .03, .0005, .006, .9)       # the contact: short, dark, no ring
burst(s, .03, 130, .9, .03, .32, 3.0)         # rumble
write('dk_hit_heavy', s)

# ---- the hammer coming down: rushes up to the moment of the blow (.32 s), then away
n = int(RATE * .62); lo = noise_lp(n, 620); lower = noise_lp(n, 150); s = []
for i in range(n):
    t = i / RATE
    bell = math.exp(-((t - .30) / .085) ** 2) + .25 * math.exp(-((t - .12) / .09) ** 2)
    s.append((lo[i] - lower[i]) * bell * 3.0 + math.sin(2 * math.pi * (70 + 60 * bell) * t) * bell * .12)
write('dk_swing_heavy', s, .8)

# ---- drinking: gulp, gulp, gulp
s = [0.0] * int(RATE * 1.15)
for k, t0 in enumerate((.10, .43, .76)):
    v = 1.0 - .1 * k
    chirp(s, t0, 165, 370, .10, .012, .05, .9 * v)            # the mouthful going back
    chirp(s, t0, 330, 740, .10, .012, .04, .42 * v)           # (its overtone)
    chirp(s, t0 + .055, 620, 980, .03, .002, .016, .55 * v)   # a bubble
    chirp(s, t0 + .085, 840, 1240, .025, .002, .012, .38 * v)
    chirp(s, t0 + .13, 118, 84, .08, .004, .036, .95 * v)     # the swallow
    burst(s, t0 + .13, 420, .07, .003, .022, 1.5 * v)
    burst(s, t0 - .05, 1300, .30, .05, .09, .22 * v)          # liquid moving
write('dk_gulp', lowpass(s, 4000))

# ---- a crisp chocolate shell: a bite that snaps, then chewing
s = [0.0] * int(RATE * 1.1)
crackle(s, 0, .07, 1600, 900, 4600, 1.5)                        # the shell breaks
chirp(s, 0, 240, 140, .05, .001, .018, .7)
burst(s, 0, 2000, .02, .0005, .005, 1.0)
for t0, a in ((.30, 1.0), (.56, .8), (.82, .6)):
    crackle(s, t0, .13, 620, 800, 4200, 1.05 * a)              # teeth through it
    chirp(s, t0, 135, 92, .06, .006, .024, .42 * a)            # the jaw closing
    crackle(s, t0 + .13, .05, 180, 500, 2000, .35 * a)         # and easing off
write('dk_eat', lowpass(s, 5200))

# ---- chewing something crisp, a little fibrous: quicker, even chews, a touch lower
s = [0.0] * int(RATE * 1.0)
for t0, a in ((0, 1.0), (.24, .92), (.48, .84), (.72, .7)):
    crackle(s, t0, .12, 620, 620, 3400, 1.25 * a)
    chirp(s, t0, 120, 84, .06, .006, .028, .22 * a)
    burst(s, t0 + .02, 700, .10, .01, .03, .3 * a)             # a moist mouthful under the crunch
    crackle(s, t0 + .12, .05, 150, 400, 1600, .3 * a)
write('dk_chew', lowpass(s, 4600))
print('ITEM_SFX_DONE')
