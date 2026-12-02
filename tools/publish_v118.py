"""Publish V118: the depot in the chosen art direction (电影感写实 · 可读版)."""
from pathlib import Path
import shutil, hashlib, zipfile, json

R = Path(__file__).resolve().parents[1]
W = R.parent.resolve()
release = (W / '奶蛙派对_Play').resolve()
backup = (R / 'art_source' / 'v117_release_backup').resolve()
assert release.is_relative_to(W) and backup.is_relative_to(W)

pending = release / '奶蛙派对_v118_pending.pck'
official = release / '奶蛙派对.pck'
assert pending.exists() and pending.stat().st_size > 150_000_000
backup.mkdir(exist_ok=True)
saved = backup / '奶蛙派对_v117.pck'
if not saved.exists():
    shutil.copy2(official, saved)
pending.replace(official)
# Keep only the newest release backup (the user, 2026-11-12: older ones were 36 GB of clutter)
for old in (R / 'art_source').glob('v*_release_backup'):
    if old.is_dir() and old.resolve() != backup:
        shutil.rmtree(old)

history = (release / '先读我.txt').read_text(encoding='utf-8-sig')
# A re-publish of V118 (fixed build) must not stack a second V118 section on top of the first.
if history.startswith('奶蛙派对 V118'):
    history = history[history.index('—— 以下为 V117 说明 ——\n') + len('—— 以下为 V117 说明 ——\n'):]
guide = '''奶蛙派对 V118 · 速递仓库换上新画面

速递模式的仓库是第一张换成新画风「电影感写实」的地图：屋顶开了两条真正的天窗，午后偏暖的阳光斜照进来，空气里能看到一道道光柱；阴影里带一点冷色天光，颜色清楚、不发暗；地面、墙面、货架、纸箱有了真实的质感和轻微的使用痕迹（地面有磨痕和淡淡的水渍）。其他地图之后逐张换。
画质设置对这张图的影响：精细 = 全局光照反弹 + 光柱 + 反射（最好看，最吃显卡）；标准 = 光柱和主要灯光的阴影，没有全局光照；流畅 = 都关，比以前更流畅。
检查：速递规则测试 17 项、速递界面测试、碰撞检查（0 个多余碰撞体）、地图物理测试 295 段、模式与地图分配测试、Chaos Crate Brawl 规则测试 33 项、瞄准镜测试通过；三档画质各截图检查并测帧时间；打包后的版本冒烟测试无报错；4 台联机客户端 + 2 个陪练用打包后的版本跑完 8 回合三次，分数和角色一致。
—— 以下为 V117 说明 ——
''' + history
NAMES = ['小白客厅', '奶蛙游乐园', '通宵网吧', '奶蛙洗浴中心', '曼巴烧烤摊', '攀登顶峰', '电玩城', '玻璃桥', '小超市', '雪地冰场', '冰湖广场', '快递分拣中心', '彼岸参道', '高原赛道', '曼巴']
new_part = guide[:guide.index('—— 以下为')]
assert not [n for n in NAMES if n in new_part], [n for n in NAMES if n in new_part]
(release / '先读我.txt').write_text(guide, encoding='utf-8-sig')
# (2026-11-12, the user: no per-version 验证记录 file in the release folder - 先读我.txt has the whole history)

zip_pending = W / '奶蛙派对_测试版_v118_pending.zip'
zip_final = W / '奶蛙派对_测试版.zip'
with zipfile.ZipFile(zip_pending, 'w', zipfile.ZIP_DEFLATED, compresslevel=6) as z:
    for file in sorted(release.rglob('*')):
        if file.is_file() and not file.name.endswith('.tmp'):
            z.write(file, Path(release.name) / file.relative_to(release))
with zipfile.ZipFile(zip_pending) as z:
    assert z.testzip() is None
    assert hashlib.sha256(z.read('奶蛙派对_Play/奶蛙派对.pck')).digest() == hashlib.sha256(official.read_bytes()).digest()
zip_pending.replace(zip_final)

manifest = dict(version=118, pack_bytes=official.stat().st_size,
                pack_sha256=hashlib.sha256(official.read_bytes()).hexdigest(),
                zip_bytes=zip_final.stat().st_size, previous_pack_backup=str(saved.relative_to(R)))
(R / 'tests' / 'release_v118.json').write_text(json.dumps(manifest, indent=2, ensure_ascii=False), encoding='utf-8')
print(json.dumps(manifest, ensure_ascii=False))
