from pathlib import Path
import sys,wave
R=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(R/'tools/audio_deps'))
import numpy as np
from scipy.signal import butter,sosfilt
rng=np.random.default_rng(24);rate=44100
def save(name,sound):
 sound=np.tanh(sound);peak=np.max(np.abs(sound));sound=sound/max(peak,1)*.8
 sound[:220]*=np.linspace(0,1,220);sound[-880:]*=np.linspace(1,0,880)
 with wave.open(str(R/'assets/audio'/f'{name}.wav'),'w') as f:f.setnchannels(1);f.setsampwidth(2);f.setframerate(rate);f.writeframes((sound*32767).astype('<i2').tobytes())
def tone(length,notes):
 t=np.arange(int(length*rate))/rate;out=np.zeros_like(t)
 for at,freq,duration in notes:
  d=np.maximum(0,t-at);env=(t>=at)*(d<duration)*np.exp(-d*4/duration)*(1-np.exp(-d*180))
  out+=env*(np.sin(2*np.pi*freq*d)+.18*np.sin(2*np.pi*freq*2.76*d))*.5
 return out
save('guardian_away',tone(1.8,[(0,294,.55),(.38,370,.55),(.76,440,.75)]))
t=np.arange(int(.65*rate))/rate
motor=sosfilt(butter(2,[140,1200],fs=rate,btype='bandpass',output='sos'),rng.normal(0,1,t.size))
save('guardian_turn',motor*.32*np.sin(np.pi*t/.65)+.34*np.sin(2*np.pi*(180*t+260*t*t))*np.sin(np.pi*t/.65))
save('guardian_watch',tone(1.1,[(0,110,.42),(.2,110,.75),(.2,165,.75)]))
save('spring_launch',tone(.7,[(0,196,.18),(.09,392,.18),(.18,784,.4)]))
save('dance_note',tone(.45,[(0,523,.3),(.05,784,.34)]))
t=np.arange(int(1.6*rate))/rate
noise=sosfilt(butter(2,[300,1800],fs=rate,btype='bandpass',output='sos'),rng.normal(0,1,t.size))
env=np.zeros_like(t)
for at in [.12,.42,.75,1.06]:env+=np.exp(-((t-at)/.052)**2)
save('drink_sip',noise*env*.25+np.sin(2*np.pi*(100*t+12*np.sin(t*18)))*env*.16)
print('V24 cue audio ready: six locally synthesized nonverbal sounds')
