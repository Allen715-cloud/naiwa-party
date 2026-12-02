"""Publish V42 (小白客厅: fridge faces the room, shelf on the wall, remote-controlled TV video) into 咪哈游_Play after the pending pack passed its smoke test."""
from pathlib import Path
import shutil, hashlib, zipfile, json

R = Path(__file__).resolve().parents[1]
W = R.parent.resolve()
release = (W / '咪哈游_Play').resolve()
backup = (R / 'art_source' / 'v41_release_backup').resolve()
assert release.is_relative_to(W) and backup.is_relative_to(W)

pending = release / '咪哈游_v42_pending.pck'
official = release / '咪哈游.pck'
assert pending.exists() and pending.stat().st_size > 150_000_000
backup.mkdir(exist_ok=True)
saved = backup / '咪哈游_v41.pck'
if not saved.exists():
    shutil.copy2(official, saved)
pending.replace(official)

history = (release / '先读我.txt').read_text(encoding='utf-8-sig')
guide = '''咪哈游 V42 · 小白客厅冰箱、书架、电视

冰箱：转了个方向，冰箱门现在朝向房间（之前朝墙），开门动画和碰撞一起转。
书架：隔断书架从客厅中间移到东墙空位，背靠墙摆放。
电视：茶几上的遥控器（红色电源键）走近按 E 开 / 关电视；打开后屏幕循环播放奶蛙视频，带声音，离得越远越小声。
检查：306 段真实物理跳跃、14 项交互、游乐园 10 项、网吧/电玩城 9 项、攀登顶峰 16 项全部通过。
对比：「地图重制检查V42/小白客厅对比.html」。

—— 以下为 V41 说明 ——
''' + history.split('\n', 1)[1].lstrip('\n')
(release / '先读我.txt').write_text(guide, encoding='utf-8-sig')
(release / '验证记录_v42.txt').write_text(guide, encoding='utf-8-sig')

zip_pending = W / '咪哈游_测试版_v42_pending.zip'
zip_final = W / '咪哈游_测试版.zip'
with zipfile.ZipFile(zip_pending, 'w', zipfile.ZIP_DEFLATED, compresslevel=6) as z:
    for file in sorted(release.rglob('*')):
        if file.is_file():
            z.write(file, Path(release.name) / file.relative_to(release))
with zipfile.ZipFile(zip_pending) as z:
    assert z.testzip() is None
    assert hashlib.sha256(z.read('咪哈游_Play/咪哈游.pck')).digest() == hashlib.sha256(official.read_bytes()).digest()
zip_pending.replace(zip_final)

manifest = dict(version=42, pack_bytes=official.stat().st_size,
                pack_sha256=hashlib.sha256(official.read_bytes()).hexdigest(),
                zip_bytes=zip_final.stat().st_size, previous_pack_backup=str(saved.relative_to(R)))
(R / 'tests' / 'release_v42.json').write_text(json.dumps(manifest, indent=2, ensure_ascii=False), encoding='utf-8')
print(json.dumps(manifest, ensure_ascii=False))
