"""V5: recorded contact foley and the active breath from an actual cat recording."""
from pathlib import Path
import sys,json
sys.path.insert(0,str(Path(__file__).parent/'audio_deps'))
import numpy as np,soundfile as sf
from scipy.signal import butter,sosfilt,resample_poly
R=Path(__file__).resolve().parents[1]; dst=R/'assets/audio'; stats={}
def mono(path):
 x,sr=sf.read(path);return (x.mean(axis=1) if x.ndim>1 else x),sr
def save(name,x,sr,target=-19):
 x=x-np.mean(x);fade=min(int(sr*.012),len(x)//5)
 x[:fade]*=np.linspace(0,1,fade);x[-fade:]*=np.linspace(1,0,fade)
 rms=np.sqrt(np.mean(x*x)); x*=10**(target/20)/max(rms,1e-8)
 # Gentle peak compression preserves transients without hard clipping.
 x=np.tanh(x*1.3)/1.3
 if np.max(np.abs(x))>.87:x*=.87/np.max(np.abs(x))
 sf.write(dst/(name+'.wav'),x,sr,subtype='PCM_16')
 stats[name]={'seconds':round(len(x)/sr,3),'rms_db':round(float(20*np.log10(np.sqrt(np.mean(x*x))+1e-9)),2),'peak_db':round(float(20*np.log10(np.max(np.abs(x))+1e-9)),2)}
x,sr=mono(R/'tools/audio_sources/barefoot_tile.mp3')
# Extract individual soft contacts; discard long pauses and release/suction tails.
for i,t in enumerate([.89,2.4,3.97,5.72]):
 a=x[int((t-.04)*sr):int((t+.18)*sr)]
 for surface,cutoff,level in [('tile',3300,-18),('wood',2200,-18),('fabric',1100,-20)]:
  f=sosfilt(butter(2,[100,cutoff],fs=sr,btype='bandpass',output='sos'),a)
  save('paw_'+surface+'_'+str(i),resample_poly(f,2,3),29400,level)
x,sr=mono(dst/'pixabay_cat_growl_hiss.mp3')
x=x[int(5.84*sr):int(6.98*sr)];x=sosfilt(butter(2,[190,9000],fs=sr,btype='bandpass',output='sos'),x)
save('cat_hiss_active',x,sr,-14)
# Short door latch Foley derived from the same recorded soft contact, with low resonance.
x,sr=mono(R/'tools/audio_sources/barefoot_tile.mp3');a=x[int(2.36*sr):int(2.62*sr)]
a=sosfilt(butter(2,1500,fs=sr,output='sos'),a);save('fridge_latch',a,sr,-20)
(R/'tests/audio_v5_levels.json').write_text(json.dumps(stats,indent=2),encoding='utf-8')
print(json.dumps(stats,indent=2))
