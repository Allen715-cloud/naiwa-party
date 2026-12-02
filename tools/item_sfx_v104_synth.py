"""V104: the synthetic alternative to tools/item_sfx_v104.py, from the user's notes: a heavier hammer (no whoosh at all),
crisper popsicle and 大果 crunches, tea gulps with no bubbles. Arg 1: the folder to write dk_hit_heavy, dk_gulp, dk_eat,
dk_chew .wav into. (Same methods as tools/item_sfx_v103.py.)"""
import math, random, struct, sys, wave
from pathlib import Path

RATE = 32000
OUT = Path(sys.argv[1])
rng = random.Random(104)


def write(name, s, peak_to=.9):
    peak = max(1e-6, max(abs(x) for x in s))
    with wave.open(str(OUT / (name + '.wav')), 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(RATE)
        w.writeframes(b''.join(struct.pack('<h', int(x / peak * peak_to * 32000)) for x in s))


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
    t = 0.0
    while t < length:
        fade = (1 - t / length) ** 1.5
        t += rng.expovariate(per_second * (.25 + fade))
        size = rng.random() ** 2.4 * fade * amp
        f = math.exp(rng.uniform(math.log(f_lo), math.log(f_hi))); decay = rng.uniform(.0005, .0016)
        for i in range(int(RATE * decay * 6)):
            j = int((t0 + t) * RATE) + i
            if j >= len(s):
                break
            u = i / RATE
            s[j] += math.exp(-u / decay) * math.sin(2 * math.pi * f * u) * size


# Hammer: longer, lower, more body.
s = [0.0] * int(RATE * 1.2)
chirp(s, 0, 58, 30, .7, .002, .34, .9)
chirp(s, 0, 125, 70, .22, .001, .10, 1.5)
chirp(s, 0, 205, 110, .12, .001, .045, .8)
burst(s, 0, 260, .4, .001, .11, 3.6)
burst(s, 0, 800, .03, .0005, .005, .7)
burst(s, .04, 110, 1.1, .04, .42, 3.4)
write('dk_hit_heavy', s)
# Tea: gulps and swallows only.
s = [0.0] * int(RATE * 1.15)
for k, t0 in enumerate((.10, .43, .76)):
    v = 1.0 - .1 * k
    chirp(s, t0, 170, 340, .11, .014, .055, .95 * v)
    chirp(s, t0, 340, 680, .11, .014, .045, .34 * v)
    chirp(s, t0 + .13, 118, 84, .08, .004, .036, .95 * v)
    burst(s, t0 + .13, 420, .07, .003, .022, 1.5 * v)
write('dk_gulp', lowpass(s, 2600))
# Popsicle: a sharper snap, crisp chews, higher and shorter cracks.
s = [0.0] * int(RATE * 1.1)
crackle(s, 0, .06, 2400, 1800, 8500, 1.9)
chirp(s, 0, 300, 180, .03, .001, .012, .35)
for t0, a in ((.30, 1.0), (.56, .85), (.82, .65)):
    crackle(s, t0, .12, 1100, 1500, 7500, 1.5 * a)
    chirp(s, t0, 150, 105, .05, .005, .018, .16 * a)
write('dk_eat', lowpass(s, 9000))
# 大果: the same, a touch lower, quicker.
s = [0.0] * int(RATE * 1.0)
for t0, a in ((0, 1.0), (.24, .92), (.48, .84), (.72, .7)):
    crackle(s, t0, .11, 1000, 1300, 6200, 1.5 * a)
    chirp(s, t0, 135, 95, .05, .005, .02, .14 * a)
write('dk_chew', lowpass(s, 8000))
print('SYNTH_DONE')
