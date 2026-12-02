"""V63: synthesize assets/audio/tv_glitch.wav - the CRT losing its signal before the 耄耋 clips:
static bursts, a 50 Hz mains buzz, a 15.6 kHz line whine, digital chirps and a hard cut. Pure Python."""
import math, random, struct, wave
from pathlib import Path

RATE, LENGTH = 32000, 1.15
OUT = Path(__file__).resolve().parents[1] / 'assets/audio/tv_glitch.wav'
rng = random.Random(63)
n = int(RATE * LENGTH)
# Static gates: on/off bursts of noise, denser toward the end.
gates = []
t = 0.0
while t < LENGTH:
    length = rng.uniform(.03, .14)
    gates.append((t, t + length, rng.uniform(.45, 1.0)))
    t += length + rng.uniform(.0, .05 if t > .6 else .09)
chirps = [(rng.uniform(.05, 1.0), rng.uniform(.04, .09), rng.uniform(600, 2400), rng.uniform(-9000, 9000)) for _ in range(9)]
samples = []
lp = 0.0
for i in range(n):
    t = i / RATE
    gain = 0.0
    for a, b, g in gates:
        if a <= t < b:
            gain = g
            break
    raw = rng.uniform(-1, 1)
    lp += (raw - lp) * .55                       # slightly darker static
    s = lp * gain * .75
    s += .16 * (1 if math.sin(2 * math.pi * 50 * t) > 0 else -1) * (.6 + .4 * gain)   # mains buzz
    s += .05 * math.sin(2 * math.pi * 15625 * t)                                     # CRT line whine
    for start, dur, f0, sweep in chirps:
        if start <= t < start + dur:
            u = t - start
            s += .35 * math.sin(2 * math.pi * (f0 * u + .5 * sweep * u * u)) * math.sin(math.pi * u / dur)
    fade_in = min(1.0, t / .01)
    fade_out = min(1.0, (LENGTH - t) / .006)
    samples.append(max(-1.0, min(1.0, s * fade_in * fade_out * .8)))
OUT.parent.mkdir(parents=True, exist_ok=True)
with wave.open(str(OUT), 'wb') as w:
    w.setnchannels(1); w.setsampwidth(2); w.setframerate(RATE)
    w.writeframes(b''.join(struct.pack('<h', int(v * 32000)) for v in samples))
print('TV_GLITCH', OUT, round(LENGTH, 2), 's')
