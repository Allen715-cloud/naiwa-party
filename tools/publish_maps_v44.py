"""Publish V44 (frog heads only in the park, laughing 奶蛙 statues, one bath screen removed) into 咪哈游_Play after the pending pack passed its smoke test."""
from pathlib import Path
import shutil, hashlib, zipfile, json

R = Path(__file__).resolve().parents[1]
W = R.parent.resolve()
release = (W / '咪哈游_Play').resolve()
backup = (R / 'art_source' / 'v43_release_backup').resolve()
assert release.is_relative_to(W) and backup.is_relative_to(W)

pending = release / '咪哈游_v44_pending.pck'
official = release / '咪哈游.pck'
assert pending.exists() and pending.stat().st_size > 150_000_000
backup.mkdir(exist_ok=True)
saved = backup / '咪哈游_v43.pck'
if not saved.exists():
    shutil.copy2(official, saved)
pending.replace(official)

history = (release / '先读我.txt').read_text(encoding='utf-8-sig')
guide = '''咪哈游 V44 · 奶蛙雕像、去掉青蛙头

除奶蛙游乐园外，各地图挂着的黄色青蛙头装饰全部删除（洗浴中心、通宵网吧、电玩城）。
奶蛙洗浴中心的喷泉和攀登顶峰山顶的绿色青蛙雕像，改成大笑姿势的奶蛙（游戏里的角色模型）；喷泉的水从奶蛙嘴里喷出。
奶蛙洗浴中心：删掉两个浴池中间的一面屏风。
检查：306 段真实物理跳跃、14 项交互、游乐园 10 项、网吧/电玩城 9 项、攀登顶峰 16 项全部通过；四张改动的地图零件穿插 0、地面全连通。
对比：「地图重制检查V44/奶蛙雕像与青蛙头对比.html」。

—— 以下为 V43 说明 ——
''' + history.split('\n', 1)[1].lstrip('\n')
(release / '先读我.txt').write_text(guide, encoding='utf-8-sig')
(release / '验证记录_v44.txt').write_text(guide, encoding='utf-8-sig')

zip_pending = W / '咪哈游_测试版_v44_pending.zip'
zip_final = W / '咪哈游_测试版.zip'
with zipfile.ZipFile(zip_pending, 'w', zipfile.ZIP_DEFLATED, compresslevel=6) as z:
    for file in sorted(release.rglob('*')):
        if file.is_file():
            z.write(file, Path(release.name) / file.relative_to(release))
with zipfile.ZipFile(zip_pending) as z:
    assert z.testzip() is None
    assert hashlib.sha256(z.read('咪哈游_Play/咪哈游.pck')).digest() == hashlib.sha256(official.read_bytes()).digest()
zip_pending.replace(zip_final)

manifest = dict(version=44, pack_bytes=official.stat().st_size,
                pack_sha256=hashlib.sha256(official.read_bytes()).hexdigest(),
                zip_bytes=zip_final.stat().st_size, previous_pack_backup=str(saved.relative_to(R)))
(R / 'tests' / 'release_v44.json').write_text(json.dumps(manifest, indent=2, ensure_ascii=False), encoding='utf-8')
print(json.dumps(manifest, ensure_ascii=False))
