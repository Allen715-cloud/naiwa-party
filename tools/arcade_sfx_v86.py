"""V86: synthesize the arcade start-control sounds (pure Python): arcade_start (a chunky button click, then a quick
rising three-note chime - the machine has started) and arcade_busy (a low double buzz - it is already running)."""
import math, random, struct, wave
from pathlib import Path

RATE = 32000
OUT = Path(__file__).resolve().parents[1] / 'assets/audio'
rng = random.Random(86)


def write(name, samples):
    peak = max(1e-6, max(abs(s) for s in samples))
    with wave.open(str(OUT / (name + '.wav')), 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(RATE)
        w.writeframes(b''.join(struct.pack('<h', int(s / peak * .85 * 32000)) for s in samples))
    print('SFX', name, round(len(samples) / RATE, 2), 's')


def env(t, attack, decay):
    return min(1.0, t / attack) * math.exp(-t / decay)


# Start: a click (noise tick + low thump), then C6 - E6 - G6 blips with a soft square edge and a ringing tail.
n = int(RATE * .62); s = [0.0] * n
for i in range(int(RATE * .05)):
    t = i / RATE
    s[i] += env(t, .0005, .006) * rng.uniform(-1, 1) * .9 + env(t, .001, .02) * math.sin(2 * math.pi * 140 * t) * .8
for k, f in enumerate((1046.5, 1318.5, 1568.0)):
    t0 = .06 + k * .075
    for i in range(int(RATE * (.42 if k == 2 else .14))):
        j = int(t0 * RATE) + i
        if j >= n:
            break
        t = i / RATE
        tone = math.sin(2 * math.pi * f * t) + .3 * math.sin(2 * math.pi * 3 * f * t) + .15 * math.sin(2 * math.pi * 2 * f * t)
        s[j] += env(t, .003, .16 if k == 2 else .05) * tone * .55
write('arcade_start', s)

# Busy: two short low square-ish buzzes.
n = int(RATE * .32); s = [0.0] * n
for t0 in (0.0, .16):
    for i in range(int(RATE * .11)):
        j = int(t0 * RATE) + i
        t = i / RATE
        sq = sum(math.sin(2 * math.pi * 196 * h * t) / h for h in (1, 3, 5, 7))
        s[j] += min(1.0, t / .004) * min(1.0, (.11 - t) / .01) * sq
write('arcade_busy', s)
