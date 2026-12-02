"""V53: original looping music for the 小白客厅 TV, replacing the downloaded clip's soundtrack.

Everything is synthesized here (no samples). The loop is exactly as long as naifrog_tv.ogv
(872 frames at 30 fps), 16 bars of 4/4, and every note is written into a circular buffer so the
VideoStreamPlayer loop has no seam. Output: art_source/tv_music_v53.wav (48 kHz stereo).
"""
from pathlib import Path
import sys, wave
R = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(R / 'tools/audio_deps'))
import numpy as np
from scipy.signal import butter, sosfilt

rate = 48000
LOOP = 872 / 30                      # video length in seconds
N = int(round(LOOP * rate))
BEAT = LOOP / 64                     # 16 bars x 4 beats, about 132 BPM
rng = np.random.default_rng(53)
mix = {'L': np.zeros(N), 'R': np.zeros(N)}

def hz(m): return 440.0 * 2 ** ((m - 69) / 12)
def env(n, attack, decay, sustain, release_at, release):
    t = np.arange(n) / rate
    e = np.minimum(1, t / attack) * (sustain + (1 - sustain) * np.exp(-t / decay))
    e *= np.clip(1 - (t - release_at) / release, 0, 1)
    return e

def put(sig, beat, pan=0.0):
    """Add sig at a beat position, wrapping around the loop end."""
    start = int(round(beat * BEAT * rate)) % N
    gl, gr = np.sqrt(0.5 - pan / 2), np.sqrt(0.5 + pan / 2)
    pos = 0
    while pos < sig.size:
        at = (start + pos) % N
        take = min(sig.size - pos, N - at)
        mix['L'][at:at + take] += sig[pos:pos + take] * gl
        mix['R'][at:at + take] += sig[pos:pos + take] * gr
        pos += take

# --- instruments -------------------------------------------------------------
def lead(m, beats):
    f, hold = hz(m), beats * BEAT
    n = int((hold + .25) * rate); t = np.arange(n) / rate
    vib = 1 + .004 * np.sin(2 * np.pi * 5.5 * t) * np.clip((t - .12) * 6, 0, 1)
    ph = 2 * np.pi * f * np.cumsum(vib) / rate
    s = sum(np.sin(k * ph) / k for k in range(1, 40, 2) if k * f < 7000)   # soft square
    s += .35 * np.sin(2 * ph)
    return .16 * s * env(n, .006, .18, .55, hold, .12)

def bass(m, beats):
    f, hold = hz(m), beats * BEAT
    n = int((hold + .08) * rate); t = np.arange(n) / rate
    ph = 2 * np.pi * f * t
    tri = sum(((-1) ** (k // 2)) * np.sin(k * ph) / k ** 2 for k in range(1, 24, 2) if k * f < 5000)
    return (.42 * tri + .25 * np.sin(ph)) * env(n, .004, .22, .35, hold, .06)

def keys(m, beats):
    f, hold = hz(m), beats * BEAT
    n = int((hold + .3) * rate); t = np.arange(n) / rate
    index = 1.6 * np.exp(-t * 9)
    s = np.sin(2 * np.pi * f * t + index * np.sin(2 * np.pi * f * t)) + .15 * np.sin(2 * np.pi * 2 * f * t) * np.exp(-t * 14)
    return .07 * s * env(n, .003, .16, .2, hold, .2)

def kick():
    n = int(.32 * rate); t = np.arange(n) / rate
    ph = 2 * np.pi * np.cumsum(48 + 110 * np.exp(-t * 30)) / rate
    return .55 * np.sin(ph) * np.exp(-t * 11) * np.minimum(1, t / .001)

def snare():
    n = int(.22 * rate); t = np.arange(n) / rate
    noise = sosfilt(butter(2, [900, 7000], fs=rate, btype='bandpass', output='sos'), rng.normal(0, 1, n))
    return .2 * noise * np.exp(-t * 20) + .14 * np.sin(2 * np.pi * 190 * t) * np.exp(-t * 28)

def hat(open_=False):
    n = int((.25 if open_ else .05) * rate); t = np.arange(n) / rate
    noise = sosfilt(butter(4, 7500, fs=rate, btype='highpass', output='sos'), rng.normal(0, 1, n))
    return .07 * noise * np.exp(-t * (14 if open_ else 70))

# --- score --------------------------------------------------------------------
C5, D5, E5, F5, G5, A5, B5 = 72, 74, 76, 77, 79, 81, 83
C6, D6, E6, F6, G6 = 84, 86, 88, 89, 91
C5_, B4, G4 = 72, 71, 67
CHORDS = ['C', 'Am', 'F', 'G', 'C', 'Am', 'Dm', 'G', 'F', 'G', 'Em', 'Am', 'F', 'G', 'C', 'G']
TRIAD = {'C': (60, 64, 67), 'Am': (57, 60, 64), 'F': (57, 60, 65), 'G': (55, 59, 62), 'Dm': (57, 62, 65), 'Em': (55, 59, 64)}
ROOT = {'C': 48, 'Am': 45, 'F': 41, 'G': 43, 'Dm': 50, 'Em': 40}
MELODY = [  # one list per bar: (beat in bar, note, length in beats)
    [(0, E5, .5), (.5, G5, .5), (1, C6, 1), (2, G5, .5), (2.5, E5, .5), (3, D5, 1)],
    [(0, C5, 1), (1, E5, .5), (1.5, A5, 1.5), (3, G5, 1)],
    [(0, A5, .5), (.5, G5, .5), (1, F5, .5), (1.5, A5, .5), (2, C6, 1.5), (3.5, A5, .5)],
    [(0, B5, 1), (1, G5, .5), (1.5, D5, .5), (2, G5, 2)],
    [(0, G5, .5), (.5, E5, .5), (1, G5, .5), (1.5, C6, .5), (2, E6, 1), (3, D6, 1)],
    [(0, C6, 1), (1, A5, .5), (1.5, E5, .5), (2, A5, 1.5), (3.5, B5, .5)],
    [(0, C6, .5), (.5, A5, .5), (1, F5, 1), (2, D5, .5), (2.5, F5, .5), (3, A5, 1)],
    [(0, G5, 1.5), (1.5, F5, .5), (2, D5, .5), (2.5, B4, .5), (3, G4, 1)],
    [(0, F5, .25), (.25, F5, .25), (.5, A5, .5), (1, C6, .5), (1.5, A5, .5), (2, F5, 1)],
    [(0, G5, .25), (.25, G5, .25), (.5, B5, .5), (1, D6, .5), (1.5, B5, .5), (2, G5, 1)],
    [(0, E5, .5), (.5, G5, .5), (1, B5, .5), (1.5, E6, .5), (2, D6, .5), (2.5, B5, .5), (3, G5, 1)],
    [(0, A5, 1.5), (1.5, C6, .5), (2, B5, .5), (2.5, A5, .5), (3, E5, 1)],
    [(0, A5, .5), (.5, C6, .5), (1, F6, 1), (2, E6, .5), (2.5, C6, .5), (3, A5, 1)],
    [(0, B5, .5), (.5, D6, .5), (1, G6, 1), (2, F6, .5), (2.5, D6, .5), (3, B5, 1)],
    [(0, C6, 1.5), (1.5, G5, .5), (2, E5, 1), (3, C5_, 1)],
    [(0, D5, .5), (.5, E5, .5), (1, F5, .5), (1.5, G5, .5), (2, A5, .5), (2.5, B5, .5), (3, D6, 1)],
]

for bar, chord in enumerate(CHORDS):
    b0 = bar * 4
    for at, note, length in MELODY[bar]:
        tone = lead(note, length * .92)
        put(tone, b0 + at, pan=-.12)
        put(tone * .28, b0 + at + .75, pan=.45)          # dotted-eighth echo
    r = ROOT[chord]
    for at, note, length in [(0, r, .75), (1.5, r + 12, .4), (2, r, .75), (3, r + 7, .5), (3.5, r + 12, .4)]:
        put(bass(note, length), b0 + at)
    for at in (.5, 1.5, 2.5, 3.5):
        for note in TRIAD[chord]:
            put(keys(note, .3), b0 + at, pan=.3)
    put(kick(), b0); put(kick(), b0 + 2)
    if bar % 2: put(kick(), b0 + 2.5)
    put(snare(), b0 + 1); put(snare(), b0 + 3)
    for at in np.arange(0, 4, .5):
        put(hat(open_=(at == 3.5 and bar % 2 == 1)), b0 + at, pan=.25)
    if bar == 15:                                         # fill back into the top
        for at in (3.25, 3.5, 3.75):
            put(snare() * .8, b0 + at)

# --- master -------------------------------------------------------------------
out = np.stack([mix['L'], mix['R']], axis=1)
tilt = butter(1, 9000, fs=rate, btype='lowpass', output='sos')
out = sosfilt(tilt, np.vstack([out, out]), axis=0)[N:]           # filter twice round so the loop stays seamless
out = np.tanh(out * 1.4)
out *= 0.89 / np.max(np.abs(out))
path = R / 'art_source' / 'tv_music_v53.wav'
with wave.open(str(path), 'w') as f:
    f.setnchannels(2); f.setsampwidth(2); f.setframerate(rate)
    f.writeframes((out * 32767).astype('<i2').tobytes())
rms = 20 * np.log10(np.sqrt(np.mean(out ** 2)))
print(f'V53 TV loop: {LOOP:.4f} s, {60 / BEAT:.2f} BPM, RMS {rms:.1f} dBFS -> {path.relative_to(R)}')
