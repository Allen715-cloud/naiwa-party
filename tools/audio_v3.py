"""Soft original paw steps: tapered, low-pass noise with a quiet padded contact."""
import wave, math, random, struct, pathlib
root=pathlib.Path(__file__).resolve().parents[1]/'assets/audio'
for k,name in enumerate([f'paw_step_{i}' for i in range(4)]+['swish','punch','paper']):
    rng=random.Random(82+k); rate=24000; duration=.17 if k<4 else [.22,.16,.32][k-4]; samples=[]; low=0
    for i in range(int(rate*duration)):
        t=i/rate; u=t/duration; low+=.10*(rng.uniform(-1,1)-low)
        envelope=math.sin(math.pi*u)**2*(1-u)
        if k<4:value=(low*.24+math.sin(2*math.pi*(65+k*8)*t)*.055)*envelope
        elif name=='swish':value=low*.32*envelope
        elif name=='punch':value=(low*.34+math.sin(2*math.pi*105*t)*.18)*envelope
        else:value=low*.28*envelope
        samples.append(struct.pack('<h',int(value*32767)))
    with wave.open(str(root/(name+'.wav')),'wb') as f:f.setparams((1,2,rate,0,'NONE','not compressed')); f.writeframes(b''.join(samples))
print('7 original soft sounds generated')
