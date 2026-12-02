"""Publish V117: 车车爆 is in real matches, so it leaves 训练营 (the user)."""
from pathlib import Path
import shutil, hashlib, zipfile, json

R = Path(__file__).resolve().parents[1]
W = R.parent.resolve()
release = (W / '奶蛙派对_Play').resolve()
backup = (R / 'art_source' / 'v116_release_backup').resolve()
assert release.is_relative_to(W) and backup.is_relative_to(W)

pending = release / '奶蛙派对_v117_pending.pck'
official = release / '奶蛙派对.pck'
assert pending.exists() and pending.stat().st_size > 150_000_000
backup.mkdir(exist_ok=True)
saved = backup / '奶蛙派对_v116.pck'
if not saved.exists():
    shutil.copy2(official, saved)
pending.replace(official)
# Keep only the newest release backup (the user, 2026-11-12: older ones were 36 GB of clutter)
for old in (R / 'art_source').glob('v*_release_backup'):
    if old.is_dir() and old.resolve() != backup:
        shutil.rmtree(old)

history = (release / '先读我.txt').read_text(encoding='utf-8-sig')
guide = '''奶蛙派对 V117 · 车车爆移出训练营

车车爆已经正式加入对局：每局 8 回合从 11 个模式里随机抽，车车爆和其他模式一样会被抽到（大约每 4 局有 3 局会出现）。因此训练营里不再有车车爆的赛道，训练营仍可以练冲冲榜和速递的地图，以及其他共用地图。
检查：确认车车爆在对局轮换里（规则测试统计抽到的比例）；训练营测试 10 项（新增：训练营里没有车车爆）、车车爆规则测试 47 项、试玩修改测试 18 项、Chaos Crate Brawl 规则测试 33 项、模式与地图分配测试、地图均衡测试、界面测试通过；打包后的版本冒烟测试无报错；4 台联机客户端 + 2 个陪练用打包后的版本跑完 8 回合三次（含一次以车车爆开局），分数和角色一致。
—— 以下为 V116 说明 ——
''' + history
NAMES = ['小白客厅', '奶蛙游乐园', '通宵网吧', '奶蛙洗浴中心', '曼巴烧烤摊', '攀登顶峰', '电玩城', '玻璃桥', '小超市', '雪地冰场', '冰湖广场', '快递分拣中心', '彼岸参道', '高原赛道', '曼巴']
new_part = guide[:guide.index('—— 以下为')]
assert not [n for n in NAMES if n in new_part], [n for n in NAMES if n in new_part]
(release / '先读我.txt').write_text(guide, encoding='utf-8-sig')
# (2026-11-12, the user: no per-version 验证记录 file in the release folder - 先读我.txt has the whole history)

zip_pending = W / '奶蛙派对_测试版_v117_pending.zip'
zip_final = W / '奶蛙派对_测试版.zip'
with zipfile.ZipFile(zip_pending, 'w', zipfile.ZIP_DEFLATED, compresslevel=6) as z:
    for file in sorted(release.rglob('*')):
        if file.is_file() and not file.name.endswith('.tmp'):
            z.write(file, Path(release.name) / file.relative_to(release))
with zipfile.ZipFile(zip_pending) as z:
    assert z.testzip() is None
    assert hashlib.sha256(z.read('奶蛙派对_Play/奶蛙派对.pck')).digest() == hashlib.sha256(official.read_bytes()).digest()
zip_pending.replace(zip_final)

manifest = dict(version=117, pack_bytes=official.stat().st_size,
                pack_sha256=hashlib.sha256(official.read_bytes()).hexdigest(),
                zip_bytes=zip_final.stat().st_size, previous_pack_backup=str(saved.relative_to(R)))
(R / 'tests' / 'release_v117.json').write_text(json.dumps(manifest, indent=2, ensure_ascii=False), encoding='utf-8')
print(json.dumps(manifest, ensure_ascii=False))
