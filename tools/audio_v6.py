"""Muted contact foley and a new, natural-pitch short feline hiss."""
from pathlib import Path
import sys,json
sys.path.insert(0,str(Path(__file__).parent/'audio_deps'))
import numpy as np,soundfile as sf
from scipy.signal import butter,sosfiltfilt,resample_poly
R=Path(__file__).resolve().parents[1]; dst=R/'assets/audio'; report={}
def mono(path):
 x,sr=sf.read(path);return (x.mean(axis=1) if x.ndim>1 else x),sr
def save(name,x,sr,target):
 x=x-np.mean(x); n=min(int(sr*.023),len(x)//5)
 x[:n]*=np.linspace(0,1,n)**1.5; x[-n:]*=np.linspace(1,0,n)**1.5
 x*=10**(target/20)/max(np.sqrt(np.mean(x*x)),1e-8)
 x=np.tanh(x*1.2)/1.2
 if abs(x).max()>.82:x*=.82/abs(x).max()
 sf.write(dst/(name+'.wav'),x,sr,subtype='PCM_16')
 spectrum=abs(np.fft.rfft(x))**2; freq=np.fft.rfftfreq(len(x),1/sr)
 report[name]={'seconds':round(len(x)/sr,3),'rms_db':round(float(20*np.log10(np.sqrt(np.mean(x*x)))),2),'high_energy_fraction':round(float(spectrum[freq>1800].sum()/spectrum.sum()),5)}
x,sr=mono(R/'tools/audio_sources/barefoot_tile.mp3')
for i,t in enumerate([.89,2.4,3.97,5.72]):
 a=x[int((t-.05)*sr):int((t+.19)*sr)]
 for surface,cutoff,level in [('tile',650,-21),('wood',520,-21),('fabric',420,-22)]:
  f=sosfiltfilt(butter(4,[55,cutoff],fs=sr,btype='bandpass',output='sos'),a)
  save('paw_'+surface+'_'+str(i),resample_poly(f,2,3),29400,level)
x,sr=mono(R/'tools/audio_sources/catHisses_Zabuhailo.mp3')
# Keep the second breath, at original speed; no growl, meow or pitch shifting.
x=sosfiltfilt(butter(2,[300,9800],fs=sr,btype='bandpass',output='sos'),x)
save('cat_hiss_active',x[int(1.36*sr):int(2.09*sr)],sr,-16)
(R/'tests/audio_v6_levels.json').write_text(json.dumps(report,indent=2),encoding='utf-8')
print(json.dumps(report,indent=2))
