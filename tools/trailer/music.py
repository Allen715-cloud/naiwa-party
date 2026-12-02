"""Procedural party-game music bed for the trailer (pure Python, no numpy).

Usage: python -I music.py out.wav seconds
124 BPM, C major, I-vi-IV-V. Soft intro for 2 bars, then full groove; ends on a held C chord.
"""
import array, math, random, sys, wave

SR = 32000
BPM = 124
BEAT = 60 / BPM
BAR = BEAT * 4
out_path = sys.argv[1]
total = float(sys.argv[2])
N = int(total * SR) + SR * 3
buf = array.array("f", [0.0]) * N
rng = random.Random(46)


def midi(n):
    return 440.0 * 2 ** ((n - 69) / 12)


def add(start, dur, freq, amp, shape, attack=0.005, release=0.08, decay=None):
    """Mix one note into buf. decay: exponential pluck time constant (seconds)."""
    i0 = int(start * SR)
    n = int((dur + release) * SR)
    ph = 0.0
    step = freq / SR
    a_n = max(1, int(attack * SR))
    d_n = int(dur * SR)
    r_n = max(1, int(release * SR))
    for k in range(n):
        idx = i0 + k
        if idx >= N:
            break
        if k < a_n:
            env = k / a_n
        elif k < d_n:
            env = 1.0
        else:
            env = max(0.0, 1 - (k - d_n) / r_n)
        if decay:
            env *= math.exp(-k / (decay * SR))
        ph += step
        ph -= int(ph)
        if shape == "sq":
            s = 1.0 if ph < 0.5 else -1.0
            s = s * 0.55 + math.sin(2 * math.pi * ph) * 0.45
        elif shape == "tri":
            s = 4 * abs(ph - 0.5) - 1
        else:
            s = math.sin(2 * math.pi * ph)
        buf[idx] += s * env * amp


def kick(t, amp=0.9):
    i0 = int(t * SR)
    ph = 0.0
    for k in range(int(0.28 * SR)):
        if i0 + k >= N:
            break
        x = k / SR
        f = 45 + 110 * math.exp(-x * 28)
        ph += f / SR
        buf[i0 + k] += math.sin(2 * math.pi * ph) * math.exp(-x * 11) * amp


def noise(t, dur, amp, tone=0.0):
    i0 = int(t * SR)
    prev = 0.0
    for k in range(int(dur * SR)):
        if i0 + k >= N:
            break
        x = k / SR
        w = rng.uniform(-1, 1)
        hp = w - prev * 0.6  # crude brightening
        prev = w
        s = hp + (math.sin(2 * math.pi * 190 * x) * tone)
        buf[i0 + k] += s * math.exp(-x / (dur * 0.28)) * amp


# C major chords (root midi) for I vi IV V
CHORDS = [(48, [60, 64, 67]), (45, [57, 60, 64]), (41, [57, 60, 65]), (43, [55, 59, 62])]
# Melody: (beat offset within 4-bar phrase, midi, beats)
PHRASE_A = [(0, 72, .5), (.5, 74, .5), (1, 76, 1), (2, 79, .5), (2.5, 76, .5), (3, 74, 1),
            (4, 72, .5), (4.5, 72, .5), (5, 69, 1), (6, 72, 1), (7, 76, 1),
            (8, 77, .5), (8.5, 76, .5), (9, 74, .5), (9.5, 72, .5), (10, 69, 1), (11, 72, 1),
            (12, 74, .5), (12.5, 76, .5), (13, 74, .5), (13.5, 71, .5), (14, 67, 1.5)]
PHRASE_B = [(0, 79, .5), (.5, 79, .5), (1, 81, .5), (1.5, 79, .5), (2, 76, 1), (3, 72, 1),
            (4, 76, .5), (4.5, 77, .5), (5, 76, .5), (5.5, 72, .5), (6, 69, 2),
            (8, 77, .5), (8.5, 81, .5), (9, 79, .5), (9.5, 77, .5), (10, 76, 1), (11, 72, 1),
            (12, 74, .5), (12.5, 72, .5), (13, 71, .5), (13.5, 74, .5), (14, 72, 2)]

bars = int(total / BAR)
end_t = total - 2.2
for b in range(bars + 1):
    t0 = b * BAR
    if t0 >= end_t:
        break
    root, chord = CHORDS[b % 4]
    intro = b < 2
    # pad
    for n in chord:
        add(t0, BAR - 0.05, midi(n), 0.045 if intro else 0.035, "tri", attack=0.12, release=0.2)
    if intro:
        for i in range(8):
            add(t0 + i * BEAT / 2, BEAT * 0.4, midi(chord[i % 3] + 12), 0.05, "sq", release=0.1, decay=0.12)
        continue
    # bass: bouncy eighths root/octave
    for i in range(8):
        n = root if i % 2 == 0 else root + 12
        add(t0 + i * BEAT / 2, BEAT * 0.42, midi(n), 0.16, "tri", release=0.03)
    # drums
    for i in range(4):
        if i in (0, 2):
            kick(t0 + i * BEAT)
        else:
            noise(t0 + i * BEAT, 0.16, 0.22, tone=0.5)
        noise(t0 + i * BEAT + BEAT / 2, 0.05, 0.07)
        noise(t0 + i * BEAT, 0.04, 0.05)
    if b % 4 == 3:
        kick(t0 + 3.5 * BEAT, 0.6)
# lead melody from bar 2, phrases alternate A/B every 4 bars
b = 2
while True:
    t0 = b * BAR
    if t0 >= end_t - BAR:
        break
    phrase = PHRASE_A if ((b - 2) // 4) % 2 == 0 else PHRASE_B
    for off, n, beats in phrase:
        st = t0 + off * BEAT
        if st >= end_t - 0.3:
            break
        add(st, beats * BEAT * 0.85, midi(n), 0.085, "sq", release=0.06, decay=0.35)
        add(st, beats * BEAT * 0.85, midi(n + 12), 0.02, "sin", release=0.06, decay=0.25)
    b += 4
# final hit
for n in [48, 60, 64, 67, 72]:
    add(end_t, 1.8, midi(n), 0.07 if n > 50 else 0.16, "tri" if n < 50 else "sq", attack=0.005, release=0.6, decay=0.9)
kick(end_t, 1.0)
noise(end_t, 0.6, 0.18)

peak = max(abs(x) for x in buf) or 1.0
g = 0.89 / peak
pcm = array.array("h", (int(max(-1, min(1, x * g)) * 32767) for x in buf))
with wave.open(out_path, "wb") as w:
    w.setnchannels(1)
    w.setsampwidth(2)
    w.setframerate(SR)
    w.writeframes(pcm.tobytes())
print("music", out_path, total, "s peak", peak)
