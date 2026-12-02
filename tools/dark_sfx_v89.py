"""V89: synthesize the dark mode's sounds (pure Python). Writes assets/audio/dk_*.wav and the three guitar notes
(gtr_ds5 / gtr_cs5 / gtr_b4, plucked-string Karplus-Strong, left ringing)."""
import math, random, struct, wave
from pathlib import Path

RATE = 32000
OUT = Path(__file__).resolve().parents[1] / 'assets/audio'
rng = random.Random(89)


def write(name, s, peak_to=.85):
    peak = max(1e-6, max(abs(x) for x in s))
    with wave.open(str(OUT / (name + '.wav')), 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(RATE)
        w.writeframes(b''.join(struct.pack('<h', int(x / peak * peak_to * 32000)) for x in s))
    print('SFX', name, round(len(s) / RATE, 2), 's')


def env(t, attack, decay):
    return min(1.0, t / attack) * math.exp(-t / decay)


def noise_lp(n, cutoff):
    """Low-passed noise (one-pole), cutoff in Hz."""
    a = math.exp(-2 * math.pi * cutoff / RATE); y = 0.0; out = []
    for _ in range(n):
        y = a * y + (1 - a) * rng.uniform(-1, 1); out.append(y)
    return out


def gun(name, length, body_hz, crack_decay, boom_decay, tail_cut):
    n = int(RATE * length); low = noise_lp(n, tail_cut); s = []
    for i in range(n):
        t = i / RATE
        crack = env(t, .0004, crack_decay) * rng.uniform(-1, 1)
        boom = env(t, .001, boom_decay) * (math.sin(2 * math.pi * body_hz * t * (1 - t)) * .9 + low[i] * 2.5)
        s.append(crack * .9 + boom)
    write(name, s)


gun('dk_pistol', .45, 140, .012, .07, 900)
gun('dk_rifle', .9, 90, .02, .16, 600)

# Dry fire: a small double click.
n = int(RATE * .12); s = [0.0] * n
for t0 in (0, .035):
    for i in range(int(RATE * .02)):
        j = int(t0 * RATE) + i; t = i / RATE
        s[j] += env(t, .0003, .003) * (rng.uniform(-1, 1) * .7 + math.sin(2 * math.pi * 3200 * t) * .5)
write('dk_dry', s)


def thud(name, length, hz, decay, noise_cut, noise_amt, ring=0.0, ring_hz=0.0):
    n = int(RATE * length); low = noise_lp(n, noise_cut); s = []
    for i in range(n):
        t = i / RATE
        v = env(t, .001, decay) * (math.sin(2 * math.pi * hz * t * (1 - .5 * t)) + low[i] * noise_amt)
        if ring:
            v += env(t, .001, ring) * math.sin(2 * math.pi * ring_hz * t) * .35
        s.append(v)
    write(name, s)


thud('dk_hit_wood', .3, 180, .05, 2500, 2.0, .08, 900)     # stick, guitar body
thud('dk_hit_heavy', .6, 70, .14, 700, 3.0, .25, 420)      # sledgehammer
thud('dk_hit_rock', .3, 240, .035, 3500, 2.5)               # rock
# Dagger: a quick bright slash.
n = int(RATE * .3); hi = [rng.uniform(-1, 1) for _ in range(n)]; s = []
prev = 0.0
for i in range(n):
    t = i / RATE; x = hi[i] - prev; prev = hi[i]
    s.append(env(t, .02, .05) * x * .8 + env(t, .001, .08) * math.sin(2 * math.pi * (2400 + 3000 * t) * t) * .3)
write('dk_hit_slash', s)
# Hurt: a short low thump for whoever is hit (played on their own screen).
thud('dk_hurt', .25, 110, .06, 400, 1.2)


def pluck(name, hz, length=2.4):
    """Karplus-Strong plucked string with a soft body resonance - an acoustic guitar note left ringing."""
    n = int(RATE * length); period = RATE / hz; N = int(period); frac = period - N
    buf = [rng.uniform(-1, 1) * .8 for _ in range(N + 2)]
    # soften the pick a little
    for k in range(2):
        buf = [(buf[i] + buf[i - 1]) * .5 for i in range(len(buf))]
    s = []; idx = 0; decay = .996
    for i in range(n):
        a = buf[idx % len(buf)]; b = buf[(idx + 1) % len(buf)]
        y = decay * ((1 - frac) * a + frac * b + a) * .5
        buf[idx % len(buf)] = y; idx += 1
        t = i / RATE
        s.append(y * (1 - math.exp(-t / .002)) + .15 * math.sin(2 * math.pi * 110 * t) * y)
    write(name, s, .8)


# V92: the guitar notes are no longer made here - this pluck() ran 20-44 cents flat (its ring buffer was two samples
# longer than the period). They are recorded from 吉他谱播放器.html instead: tools/guitar_record_v92.py.

# Rocket launch: a whoomph and a rushing hiss.
n = int(RATE * 1.2); low = noise_lp(n, 1800); s = []
for i in range(n):
    t = i / RATE
    s.append(env(t, .003, .09) * math.sin(2 * math.pi * 75 * t) * 1.3 + min(1, t / .05) * math.exp(-t / .45) * low[i] * 3.0)
write('dk_rocket', s)

# Big explosion (the rocket's): a deep boom with a long rumble.
n = int(RATE * 2.4); low = noise_lp(n, 380); mid = noise_lp(n, 2200); s = []
for i in range(n):
    t = i / RATE
    s.append(env(t, .002, .5) * low[i] * 5.0 + env(t, .001, .06) * mid[i] * 2.0 + env(t, .004, .3) * math.sin(2 * math.pi * 42 * t) * 1.2)
write('dk_blast', s)
# The C4: bigger, longer.
n = int(RATE * 4.0); low = noise_lp(n, 260); mid = noise_lp(n, 1600); s = []
for i in range(n):
    t = i / RATE
    s.append(env(t, .003, 1.1) * low[i] * 6.0 + env(t, .001, .1) * mid[i] * 2.5 + env(t, .006, .6) * math.sin(2 * math.pi * 33 * t) * 1.5)
write('dk_c4_boom', s)

# C4 beep: a short high square-ish "di".
n = int(RATE * .09); s = []
for i in range(n):
    t = i / RATE
    sq = sum(math.sin(2 * math.pi * 2900 * h * t) / h for h in (1, 3, 5))
    s.append(min(1, t / .002) * min(1, (.09 - t) / .01) * sq)
write('dk_c4_beep', s, .6)
# C4 plant: a press, a click and two arming chirps.
n = int(RATE * .5); s = [0.0] * n
for i in range(int(RATE * .03)):
    t = i / RATE; s[i] += env(t, .0005, .006) * rng.uniform(-1, 1)
for t0, f in ((.18, 2600), (.30, 3400)):
    for i in range(int(RATE * .07)):
        j = int(t0 * RATE) + i; t = i / RATE
        s[j] += min(1, t / .002) * math.exp(-t / .05) * math.sin(2 * math.pi * f * t) * .7
write('dk_c4_plant', s)

# Eating: three crunchy bites.
n = int(RATE * .7); s = [0.0] * n
for t0 in (0, .22, .44):
    burst = noise_lp(int(RATE * .09), 3000)
    for i, x in enumerate(burst):
        j = int(t0 * RATE) + i; t = i / RATE
        if j < n:
            s[j] += env(t, .002, .025) * x * (2.5 + rng.uniform(-.5, .5))
write('dk_eat', s)
# Chewing betel nut: slower, wetter chews.
n = int(RATE * .9); s = [0.0] * n
for t0 in (0, .3, .6):
    burst = noise_lp(int(RATE * .2), 900)
    for i, x in enumerate(burst):
        j = int(t0 * RATE) + i; t = i / RATE
        if j < n:
            s[j] += env(t, .02, .06) * x * 3.0 + env(t, .01, .05) * math.sin(2 * math.pi * 160 * t) * .2
write('dk_chew', s)

# Heal: a soft rising sparkle.
n = int(RATE * .9); s = []
for i in range(n):
    t = i / RATE; f = 700 + 900 * t
    s.append(min(1, t / .02) * math.exp(-t / .35) * (math.sin(2 * math.pi * f * t) + .4 * math.sin(2 * math.pi * f * 2 * t)))
write('dk_heal', s, .6)
# Pick-up: a quick two-note blip.
n = int(RATE * .2); s = [0.0] * n
for t0, f in ((0, 880), (.07, 1320)):
    for i in range(int(RATE * .1)):
        j = int(t0 * RATE) + i; t = i / RATE
        if j < n:
            s[j] += min(1, t / .002) * math.exp(-t / .04) * math.sin(2 * math.pi * f * t)
write('dk_pickup', s, .55)

# Thunder: a crack, then a long rolling rumble.
n = int(RATE * 4.5); low = noise_lp(n, 160); mid = noise_lp(n, 900); s = []
for i in range(n):
    t = i / RATE
    roll = (.6 + .4 * math.sin(2 * math.pi * 1.3 * t) * math.sin(2 * math.pi * .7 * t))
    s.append(env(t, .002, .12) * mid[i] * 3.0 + min(1, t / .25) * math.exp(-t / 1.6) * low[i] * 7.0 * roll)
write('dk_thunder', s)
# Lights out: a heavy switch clunk and a low drop.
n = int(RATE * 1.4); low = noise_lp(n, 300); s = []
for i in range(n):
    t = i / RATE
    s.append(env(t, .0008, .02) * rng.uniform(-1, 1) * 1.2 + env(t, .01, .5) * (math.sin(2 * math.pi * (90 - 40 * t) * t) * .8 + low[i] * 1.5))
write('dk_lights_out', s)
# Revive: a bright whoosh up.
n = int(RATE * .8); s = []
for i in range(n):
    t = i / RATE; f = 300 + 1400 * t * t
    s.append(min(1, t / .05) * math.exp(-t / .4) * (math.sin(2 * math.pi * f * t) * .6 + rng.uniform(-1, 1) * .25))
write('dk_revive', s, .65)
