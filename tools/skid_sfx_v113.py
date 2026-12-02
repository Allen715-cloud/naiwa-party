"""V113 车车爆 tyre squeal loop -> assets/audio/rl_skid.wav.
A rubbery squeal kept mid-range (the user dislikes shrill sounds): a wavering ~760 Hz tone with a little of its
octave, plus noise through a resonant band-pass at ~850 Hz, everything low-passed under ~2.2 kHz. 1.6 s, seamless.
Run: python -I tools/skid_sfx_v113.py"""
from pathlib import Path
import math, random, struct, wave

RATE = 22050
LOOP = 1.6
FADE = 0.2
OUT = Path(__file__).resolve().parents[1] / 'assets' / 'audio' / 'rl_skid.wav'


def bandpass(xs, f0, q):
    w = 2 * math.pi * f0 / RATE
    alpha = math.sin(w) / (2 * q)
    b0, b1, b2 = alpha, 0.0, -alpha
    a0, a1, a2 = 1 + alpha, -2 * math.cos(w), 1 - alpha
    y1 = y2 = x1 = x2 = 0.0
    out = []
    for x in xs:
        y = (b0 * x + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2) / a0
        x2, x1, y2, y1 = x1, x, y1, y
        out.append(y)
    return out


def lowpass(xs, fc):
    a = 1 - math.exp(-2 * math.pi * fc / RATE)
    y = 0.0
    out = []
    for x in xs:
        y += a * (x - y)
        out.append(y)
    return out


def main():
    random.seed(113)
    n = int(RATE * (LOOP + FADE))
    noise = bandpass([random.uniform(-1, 1) for _ in range(n)], 850.0, 7.0)
    tone = []
    phase = 0.0
    for i in range(n):
        t = i / RATE
        f = 760 + 28 * math.sin(2 * math.pi * 5.3 * t) + 14 * math.sin(2 * math.pi * 1.7 * t + 1.0)
        phase += 2 * math.pi * f / RATE
        am = 0.75 + 0.25 * math.sin(2 * math.pi * 3.1 * t + 0.4)
        tone.append(am * (math.sin(phase) + 0.22 * math.sin(2 * phase + 0.3)))
    mix = [0.5 * tone[i] + 2.2 * noise[i] for i in range(n)]
    mix = lowpass(lowpass(mix, 2200.0), 2200.0)
    # seamless loop: cross-fade the tail into the head
    m = int(RATE * LOOP)
    k = int(RATE * FADE)
    loop = mix[:m]
    for i in range(k):
        w = i / k
        loop[i] = loop[i] * w + mix[m + i] * (1 - w)
    peak = max(abs(x) for x in loop) or 1.0
    scale = 0.5 / peak   # about -6 dB
    OUT.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(OUT), 'wb') as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b''.join(struct.pack('<h', int(max(-1, min(1, x * scale)) * 32767)) for x in loop))
    print('SKID', OUT, len(loop))


if __name__ == '__main__':
    main()
