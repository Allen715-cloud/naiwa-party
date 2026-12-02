"""New CC0 sock-on-wood foley; capped transients, short soft contact, no added bass tone."""
from pathlib import Path
import sys,json
sys.path.insert(0,str(Path(__file__).parent/'audio_deps'))
import numpy as np,soundfile as sf
from scipy.signal import butter,sosfiltfilt,resample_poly
R=Path(__file__).resolve().parents[1];dst=R/'assets/audio';report={}
x,sr=sf.read(R/'tools/audio_sources/socks_wood_Yuval.mp3')
if x.ndim>1:x=x.mean(axis=1)
for i,t in enumerate([.49,1.13,2.9,4.71]):
    a=x[int((t-.055)*sr):int((t+.115)*sr)]
    for surface,hi,target in [('tile',1000,-25),('wood',850,-25),('fabric',650,-26)]:
        y=sosfiltfilt(butter(3,[180,hi],fs=sr,btype='bandpass',output='sos'),a)
        # Soft companding reduces the heel spike relative to the quiet cloth contact.
        y=np.sign(y)*np.abs(y)**.55
        y=sosfiltfilt(butter(2,hi,fs=sr,btype='lowpass',output='sos'),y)
        n=int(.025*sr);y[:n]*=np.linspace(0,1,n)**1.8
        n=int(.085*sr);y[-n:]*=np.linspace(1,0,n)**1.5
        y-=np.mean(y);y*=10**(target/20)/max(np.sqrt(np.mean(y*y)),1e-9)
        y=.17*np.tanh(y/.17)
        y=resample_poly(y,147,160)
        sf.write(dst/f'paw_{surface}_{i}.wav',y,44100,subtype='PCM_16')
        report[f'{surface}_{i}']={'source_time':t,'rms_db':round(float(20*np.log10(np.sqrt(np.mean(y*y)))),2),'peak':round(float(abs(y).max()),4)}
(R/'tests/audio_v8_levels.json').write_text(json.dumps(report,indent=2))
preview=np.zeros(44100*5)
for i,t in enumerate([.15,.60,1.20,1.65,2.25,2.7]):
    y,_=sf.read(dst/f'paw_{["wood","tile","fabric"][i//2]}_{i%2}.wav')
    start=round(t*44100);preview[start:start+len(y)]+=y*.8*10**(-7/20)
y,sr=sf.read(dst/'cat_hiss_active.wav');y=resample_poly(y,44100,sr)*.9*10**(-5/20)
start=int(3.6*44100);preview[start:start+len(y)]+=y
sf.write(R/'captures/声音试听_v8.wav',preview,44100,subtype='PCM_16')
print('AUDIO_V8_OK',report)
