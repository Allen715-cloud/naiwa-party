"""Fetch the exact third-party inputs; keep originals and attribution."""
import json, pathlib, urllib.request, wave, math, random, struct
ROOT = pathlib.Path(__file__).resolve().parents[1]
def download(url, dest):
    dest = ROOT / dest
    if not dest.exists():
        urllib.request.urlretrieve(url, dest)
    print(dest.name, dest.stat().st_size)
p = json.loads((ROOT/'tools/polyhaven_wood_floor.json').read_text(encoding='utf-8-sig'))
for key, name in [('Diffuse','wood_color.jpg'), ('nor_gl','wood_normal.jpg'), ('Rough','wood_rough.jpg')]:
    download(p[key]['1k']['jpg']['url'], 'assets/textures/'+name)
for file in ['07.asf','07_01.amc']:
    download('https://mocap.cs.cmu.edu/subjects/07/'+file, 'assets/motion/'+file)
download('https://cdn.pixabay.com/audio/2022/03/24/audio_29f7c94158.mp3', 'assets/audio/pixabay_cat_growl_hiss.mp3')
# Retarget the measured left/right femur channels to our short cat limbs.
frames=[]; frame={}
for line in (ROOT/'assets/motion/07_01.amc').read_text().splitlines():
    s=line.split()
    if not s or s[0].startswith(('#',':')): continue
    if s[0].isdigit():
        if frame: frames.append(frame)
        frame={}
    else: frame[s[0]]=[float(x) for x in s[1:]]
if frame: frames.append(frame)
cycle=frames[30:150]
data={'source':'CMU 07_01, 120 Hz, femur flexion; stylized amplitude retarget', 'fps':120,
      'left':[round(math.radians(f['lfemur'][0])*0.6,5) for f in cycle],
      'right':[round(math.radians(f['rfemur'][0])*0.6,5) for f in cycle]}
(ROOT/'assets/motion/walk.json').write_text(json.dumps(data))
# Original procedural effects, used when no downloadable Pixabay file is available.
random.seed(11)
for name,duration in [('hiss',1.1),('shot',0.32),('boom',0.9),('punch',0.16),('tick',0.08),('win',0.6),('step',0.1),('bolt',0.28)]:
    samples=[]; rate=24000
    for i in range(int(duration*rate)):
        t=i/rate; n=random.uniform(-1,1); env=(1-t/duration)**2
        if name=='hiss': v=n*min(t*15,1)*env*.45+math.sin(t*1200)*env*.03
        elif name=='shot': v=(n*.7+math.sin(2*math.pi*(150*t-130*t*t))*.3)*env
        elif name=='boom': v=(n*.55+math.sin(2*math.pi*55*t)*.45)*env
        elif name=='tick': v=math.sin(2*math.pi*950*t)*env*.25
        elif name=='win': v=math.sin(2*math.pi*[523,659,784][min(2,int(t*5))]*t)*env*.25
        else: v=n*env*.4
        samples.append(struct.pack('<h',int(max(-1,min(1,v))*26000)))
    with wave.open(str(ROOT/'assets/audio'/f'{name}.wav'),'wb') as w:
        w.setparams((1,2,rate,0,'NONE','not compressed')); w.writeframes(b''.join(samples))
