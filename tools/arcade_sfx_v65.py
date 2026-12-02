"""V65: synthesize the arcade machine sounds (pure Python): coin_spill, mole_pop, crane_grab, photo_flash."""
import math, random, struct, wave
from pathlib import Path

RATE = 32000
OUT = Path(__file__).resolve().parents[1] / 'assets/audio'
rng = random.Random(65)


def write(name, samples):
    peak = max(1e-6, max(abs(s) for s in samples))
    with wave.open(str(OUT / (name + '.wav')), 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(RATE)
        w.writeframes(b''.join(struct.pack('<h', int(s / peak * .85 * 32000)) for s in samples))
    print('SFX', name, round(len(samples) / RATE, 2), 's')


def env(t, attack, decay):
    return min(1.0, t / attack) * math.exp(-t / decay)


# Coins: a shower of short metallic pings with random pitch.
n = int(RATE * 1.3); s = [0.0] * n
for k in range(26):
    start = rng.uniform(0, .9); f = rng.uniform(2600, 5200); f2 = f * rng.uniform(1.4, 1.6)
    for i in range(int(RATE * .18)):
        j = int(start * RATE) + i
        if j >= n:
            break
        t = i / RATE
        s[j] += env(t, .001, .04) * (math.sin(2 * math.pi * f * t) + .5 * math.sin(2 * math.pi * f2 * t)) * rng.uniform(.5, 1.0)
write('coin_spill', s)

# Mole pop: a rubbery upward "boing" plus a little squeak.
n = int(RATE * .35); s = []
ph = 0.0
for i in range(n):
    t = i / RATE
    f = 180 + 520 * (1 - math.exp(-t / .05)) + 40 * math.sin(2 * math.pi * 18 * t)
    ph += 2 * math.pi * f / RATE
    s.append(env(t, .004, .09) * math.sin(ph) + .25 * env(t, .002, .03) * math.sin(2 * math.pi * 1800 * t))
write('mole_pop', s)

# Crane grab: motor whine dropping in pitch, then the clunk of the claw closing.
n = int(RATE * .9); s = []
ph = 0.0
for i in range(n):
    t = i / RATE
    f = 520 - 260 * t
    ph += 2 * math.pi * f / RATE
    whine = .35 * (1 if math.sin(ph) > 0 else -1) * math.exp(-t / .5) * (.6 + .4 * math.sin(2 * math.pi * 30 * t))
    clunk = 0.0
    if t > .55:
        u = t - .55
        clunk = env(u, .001, .05) * (math.sin(2 * math.pi * 95 * u) + .6 * rng.uniform(-1, 1))
    s.append(whine + clunk)
write('crane_grab', s)

# Photo flash: shutter click, then the flash capacitor whine.
n = int(RATE * .6); s = []
for i in range(n):
    t = i / RATE
    click = env(t, .0005, .008) * rng.uniform(-1, 1) + (env(t - .05, .0005, .01) * rng.uniform(-1, 1) if t > .05 else 0)
    whine = .18 * min(1, max(0, (t - .1) / .3)) * math.sin(2 * math.pi * (3200 + 2400 * t) * t) * math.exp(-max(0, t - .4) / .1)
    s.append(click + whine)
write('photo_flash', s)
