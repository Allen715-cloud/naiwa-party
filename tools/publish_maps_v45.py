"""Publish V45 (奶蛙乐园: slide flipped, faster rides, 2.5 m trampolines, drivable bumper cars, painted backdrop walls) into 咪哈游_Play after the pending pack passed its smoke test."""
from pathlib import Path
import shutil, hashlib, zipfile, json

R = Path(__file__).resolve().parents[1]
W = R.parent.resolve()
release = (W / '咪哈游_Play').resolve()
backup = (R / 'art_source' / 'v44_release_backup').resolve()
assert release.is_relative_to(W) and backup.is_relative_to(W)

pending = release / '咪哈游_v45_pending.pck'
official = release / '咪哈游.pck'
assert pending.exists() and pending.stat().st_size > 150_000_000
backup.mkdir(exist_ok=True)
saved = backup / '咪哈游_v44.pck'
if not saved.exists():
    shutil.copy2(official, saved)
pending.replace(official)

history = (release / '先读我.txt').read_text(encoding='utf-8-sig')
guide = '''咪哈游 V45 · 奶蛙乐园：碰碰车能开了

滑梯：出口和楼梯互换方向。
旋转咖啡杯、摩天轮转得更快，海盗船摆得略快；蹦床能把人弹到约 2.5 米高。
碰碰车：走到车旁按 E 上车，再按 E 下车。W 朝你看的方向开，S 倒车，速度是奔跑的 2.5 倍，只能在场地围栏里开。
  撞墙、撞车、撞到场内的人都算一次碰撞；撞到第 4 次车会爆炸，把司机和附近的玩家炸飞（不会淘汰），6 秒后车回到原位。
边界：四周的砖墙换成画着草原、树林、远山和蓝天白云的风景墙。
检查：306 段真实物理跳跃、14 项交互、游乐园 16 项、网吧/电玩城 9 项、攀登顶峰 16 项全部通过。
对比：「地图重制检查V45/奶蛙乐园对比.html」。

—— 以下为 V44 说明 ——
''' + history.split('\n', 1)[1].lstrip('\n')
(release / '先读我.txt').write_text(guide, encoding='utf-8-sig')
(release / '验证记录_v45.txt').write_text(guide, encoding='utf-8-sig')

zip_pending = W / '咪哈游_测试版_v45_pending.zip'
zip_final = W / '咪哈游_测试版.zip'
with zipfile.ZipFile(zip_pending, 'w', zipfile.ZIP_DEFLATED, compresslevel=6) as z:
    for file in sorted(release.rglob('*')):
        if file.is_file():
            z.write(file, Path(release.name) / file.relative_to(release))
with zipfile.ZipFile(zip_pending) as z:
    assert z.testzip() is None
    assert hashlib.sha256(z.read('咪哈游_Play/咪哈游.pck')).digest() == hashlib.sha256(official.read_bytes()).digest()
zip_pending.replace(zip_final)

manifest = dict(version=45, pack_bytes=official.stat().st_size,
                pack_sha256=hashlib.sha256(official.read_bytes()).hexdigest(),
                zip_bytes=zip_final.stat().st_size, previous_pack_backup=str(saved.relative_to(R)))
(R / 'tests' / 'release_v45.json').write_text(json.dumps(manifest, indent=2, ensure_ascii=False), encoding='utf-8')
print(json.dumps(manifest, ensure_ascii=False))
