"""V57 depot sounds, synthesized: truck_load (cardboard thump + two-note chime) and forklift_hit (horn)."""
import math, random, struct, wave
from pathlib import Path

R = Path(__file__).resolve().parents[1] / 'assets/audio'
SR = 44100


def write(name, samples):
    peak = max(1e-6, max(abs(s) for s in samples))
    with wave.open(str(R / name), 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes(b''.join(struct.pack('<h', int(s / peak * .85 * 32767)) for s in samples))


rng = random.Random(57)
# Cardboard parcel landing on a truck floor, then a cheerful "delivered" chime.
n = int(SR * .75)
out, lp = [], 0.0
for i in range(n):
    t = i / SR
    noise = rng.uniform(-1, 1)
    lp += (noise - lp) * .08
    thump = lp * math.exp(-t * 28) * 2.2 + math.sin(2 * math.pi * 92 * t) * math.exp(-t * 22) * .9
    chime = 0.0
    for f0, start in ((784.0, .10), (988.0, .22)):
        if t >= start:
            u = t - start
            chime += (math.sin(2 * math.pi * f0 * u) + .3 * math.sin(2 * math.pi * f0 * 2 * u)) * math.exp(-u * 7) * .45
    out.append(thump + chime)
write('truck_load.wav', out)

# Forklift horn: two short honks of a reedy two-tone.
n = int(SR * .62)
out = []
for i in range(n):
    t = i / SR
    env = 0.0
    for start, length in ((0.0, .2), (.28, .28)):
        if start <= t < start + length:
            u = t - start
            env = min(1, u / .015) * min(1, (start + length - t) / .03)
    s = 0.0
    for f0 in (370.0, 466.0):
        ph = (f0 * t) % 1.0
        s += (1 if ph < .42 else -1) * .5 + math.sin(2 * math.pi * f0 * t) * .3
    out.append(s * env)
lp, smooth = 0.0, []
for s in out:
    lp += (s - lp) * .35
    smooth.append(lp)
write('forklift_hit.wav', smooth)
print('SFX_DEPOT_V57 ok')
