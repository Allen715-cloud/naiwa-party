"""V110 车车爆: a looping car engine hum, synthesized (assets/audio/rl_engine.wav, 1.0 s, 44.1 kHz mono 16-bit).

A 50 Hz fundamental and its harmonics (exactly 50 periods in the second, so it loops without a click), a firing
pulse on every other cycle, rolled off above ~1 kHz with no noise or hiss: a low, rounded hum that stays in the
mid-low range (the user found bright pool sounds shrill, V91). The game pitches it with the car's speed.
Run: python -I tools/engine_sfx_v110.py
"""
import math, struct, wave, pathlib

RATE = 44100
F0 = 50.0
OUT = pathlib.Path(__file__).resolve().parents[1] / 'assets' / 'audio' / 'rl_engine.wav'

def harmonic_amp(k):
    # warm: strong 2nd (the firing frequency), gently falling, nothing above ~24 x 50 = 1.2 kHz
    a = 1.0 / (k ** 1.15)
    if k == 2: a *= 1.8
    if k == 4: a *= 1.3
    if k > 12: a *= math.exp(-(k - 12) / 4.0)
    return a if k <= 24 else 0.0

phases = [(k * 2.399963) % (2 * math.pi) for k in range(25)]   # fixed, golden-angle phases (no peaky sum)
samples = []
for n in range(RATE):
    t = n / RATE
    s = sum(harmonic_amp(k) * math.sin(2 * math.pi * F0 * k * t + phases[k]) for k in range(1, 25))
    # a soft firing pulse each other cycle (25 Hz), so it chugs rather than drones
    pulse = 0.82 + 0.18 * (0.5 + 0.5 * math.cos(2 * math.pi * 25.0 * t)) ** 3
    samples.append(s * pulse)
# one-pole low-pass run twice round the loop (so the start matches the end)
alpha = 1 - math.exp(-2 * math.pi * 1100.0 / RATE)
y = 0.0
for _ in range(2):
    out = []
    for s in samples:
        y += alpha * (s - y); out.append(y)
samples = out
peak = max(abs(s) for s in samples)
samples = [s / peak * 0.5 for s in samples]
OUT.parent.mkdir(parents=True, exist_ok=True)
with wave.open(str(OUT), 'wb') as w:
    w.setnchannels(1); w.setsampwidth(2); w.setframerate(RATE)
    w.writeframes(b''.join(struct.pack('<h', int(max(-1, min(1, s)) * 32767)) for s in samples))
# energy above 3 kHz (V91 harshness measure): should be ~0
print('ENGINE wrote', OUT.name, 'peak 0.5, harmonics to', int(F0 * 24), 'Hz')
