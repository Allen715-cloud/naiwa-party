"""Lighter paw contacts: shorter, less bass-heavy, never remote footstep playback."""
from pathlib import Path
import sys,json
sys.path.insert(0,str(Path(__file__).parent/'audio_deps'))
import numpy as np,soundfile as sf
from scipy.signal import butter,sosfiltfilt,resample_poly
R=Path(__file__).resolve().parents[1];dst=R/'assets/audio';report={}
x,sr=sf.read(R/'tools/audio_sources/barefoot_tile.mp3')
if x.ndim>1:x=x.mean(axis=1)
for i,t in enumerate([.89,2.4,3.97,5.72]):
    a=x[int((t-.02)*sr):int((t+.145)*sr)]
    for surface,lo,hi,level in [('tile',150,1650,-22),('wood',130,1250,-22),('fabric',170,900,-23)]:
        y=sosfiltfilt(butter(3,[lo,hi],fs=sr,btype='bandpass',output='sos'),a)
        # Retain a soft, quick contact instead of a low thud or a sharp tick.
        n=int(.009*sr);y[:n]*=np.linspace(0,1,n)**1.4
        n=int(.065*sr);y[-n:]*=np.linspace(1,0,n)**1.5
        y-=y.mean();y*=10**(level/20)/max(np.sqrt(np.mean(y*y)),1e-9)
        y=np.tanh(y*1.15)/1.15
        y=resample_poly(y,44100,sr)
        sf.write(dst/f'paw_{surface}_{i}.wav',y,44100,subtype='PCM_16')
        report[f'{surface}_{i}']={'seconds':round(len(y)/44100,3),'rms_db':round(float(20*np.log10(np.sqrt(np.mean(y*y)))),2),'peak':round(float(abs(y).max()),4)}
(R/'tests/audio_v7_levels.json').write_text(json.dumps(report,indent=2))
mix=np.zeros(44100*5)
for i,t in enumerate([.15,.58,1.15,1.58,2.15,2.58]):
    y,_=sf.read(dst/f'paw_{["tile","wood","fabric"][i//2]}_{i%2}.wav')
    start=round(t*44100);mix[start:start+len(y)]+=y*.8*10**(-7/20)
y,sr=sf.read(dst/'cat_hiss_active.wav');y=resample_poly(y,44100,sr)*.9*10**(-5/20)
start=int(3.6*44100);mix[start:start+len(y)]+=y
sf.write(R/'captures/声音试听_v7.wav',mix,44100,subtype='PCM_16')
print('AUDIO_V7_OK',report)
