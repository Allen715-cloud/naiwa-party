"""V104: the sledgehammer's and the food's sounds from real recordings (all CC0 / see art_source/cc0_audio_v104/SOURCES.txt).
Reads the originals in art_source/cc0_audio_v104, converts them with ffmpeg (arg 1: its path) to 32 kHz mono, trims and
evens them out, places them on a timeline and writes assets/audio/dk_hit_heavy, dk_gulp, dk_eat, dk_chew .wav.
The hammer's two real hits are pitched down and darkened for weight; the rest are the recordings as they are."""
import struct, subprocess, sys, tempfile, wave
from pathlib import Path

R = Path(__file__).resolve().parents[1]
SRC = R / 'art_source/cc0_audio_v104'
OUT = R / 'assets/audio'
FF = sys.argv[1]
RATE = 32000


def load(name, filt='anull'):
    """The recording as float samples at RATE, through an ffmpeg audio filter."""
    with tempfile.TemporaryDirectory() as d:
        o = Path(d) / 'x.wav'
        subprocess.run([FF, '-y', '-loglevel', 'error', '-nostdin', '-i', str(SRC / name), '-af', filt + ',aresample=%d' % RATE,
                        '-ac', '1', '-sample_fmt', 's16', str(o)], check=True)
        w = wave.open(str(o)); d2 = w.readframes(w.getnframes()); w.close()
    return [x / 32768 for x in struct.unpack('<%dh' % (len(d2) // 2), d2)]


def trim(s, keep=.02, floor=.04):
    """From just before the sound starts to where it has died away."""
    pk = max(abs(x) for x in s) or 1
    idx = [i for i, x in enumerate(s) if abs(x) > pk * floor]
    a = max(0, idx[0] - int(RATE * keep)); b = min(len(s), idx[-1] + int(RATE * .03))
    out = s[a:b]; fade = min(len(out), int(RATE * .02))
    return [x * (1 if i < len(out) - fade else (len(out) - i) / fade) for i, x in enumerate(out)]


def level(s, peak):
    pk = max(abs(x) for x in s) or 1
    return [x / pk * peak for x in s]


def place(length, parts):
    t = [0.0] * int(RATE * length)
    for at, s in parts:
        j = int(at * RATE)
        for i, x in enumerate(s):
            if j + i < len(t):
                t[j + i] += x
    return t


def write(name, s, peak=.92):
    pk = max(abs(x) for x in s) or 1
    with wave.open(str(OUT / (name + '.wav')), 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(RATE)
        w.writeframes(b''.join(struct.pack('<h', int(max(-1, min(1, x / pk * peak)) * 32000)) for x in s))
    print('SFX', name, round(len(s) / RATE, 2), 's')


# The hammer: a real hit an octave-ish down for its body, a heavier low hit under it, nothing bright left.
body = level(trim(load('thwack-08.wav', 'highpass=f=32,asetrate=44100*0.70,lowpass=f=1400,lowpass=f=1400'), floor=.01), .8)
low = level(trim(load('thwack-05.wav', 'highpass=f=32,asetrate=44100*0.62,lowpass=f=500'), floor=.01), .55)
mid = level(trim(load('thwack-07.wav', 'asetrate=44100*0.72,highpass=f=70,lowpass=f=1600'), floor=.01), 1.0)   # what small speakers can carry
write('dk_hit_heavy', place(1.0, [(0, body), (.004, low), (0, mid)]))

# Drinking: three real gulps.
g1 = level(trim(load('Drink_02.wav', 'highpass=f=70')), .9)
g2 = level(trim(load('Drink_03.wav', 'highpass=f=70')), .85)
g3 = level(trim(load('Drink_02.wav', 'highpass=f=70,asetrate=44100*0.94')), .8)
write('dk_gulp', place(1.15, [(.08, g1), (.44, g2), (.74, g3)]))

# The popsicle: a real bite through something crisp, then two chews.
c1 = level(trim(load('crunch.2.ogg', 'highpass=f=120')), 1.0)
c2 = level(trim(load('crunch.5.ogg', 'highpass=f=120')), .8)
c3 = level(trim(load('crunch.4.ogg', 'highpass=f=120')), .65)
write('dk_eat', place(1.15, [(0, c1), (.42, c2), (.78, c3)]))

# 大果: quicker crisp chews (real cucumber crunches, the ones without the hiss).
b1 = level(trim(load('crunch_5_0.ogg', 'highpass=f=120')), .95)
b2 = level(trim(load('crunch_3_0.ogg', 'highpass=f=120')), .85)
b3 = level(trim(load('crunch_4_0.ogg', 'highpass=f=120')), .8)
write('dk_chew', place(1.0, [(0, b1), (.34, b2), (.66, b3)]))
print('ITEM_SFX_V104_DONE')
