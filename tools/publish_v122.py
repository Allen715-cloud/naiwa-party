"""Publish V122: the bathhouse in the chosen art direction (电影感写实 · 可读版)."""
from pathlib import Path
import shutil, hashlib, zipfile, json

R = Path(__file__).resolve().parents[1]
W = R.parent.resolve()
release = (W / '奶蛙派对_Play').resolve()
backup = (R / 'art_source' / 'v121_release_backup').resolve()
assert release.is_relative_to(W) and backup.is_relative_to(W)

pending = release / '奶蛙派对_v122_pending.pck'
official = release / '奶蛙派对.pck'
assert pending.exists() and pending.stat().st_size > 150_000_000
backup.mkdir(exist_ok=True)
saved = backup / '奶蛙派对_v121.pck'
if not saved.exists():
    shutil.copy2(official, saved)
pending.replace(official)
# Keep only the newest release backup (the user, 2026-11-12: older ones were 36 GB of clutter)
for old in (R / 'art_source').glob('v*_release_backup'):
    if old.is_dir() and old.resolve() != backup:
        shutil.rmtree(old)

history = (release / '先读我.txt').read_text(encoding='utf-8-sig')
# A re-publish of V122 (fixed build) must not stack a second V122 section on top of the first.
DIVIDER = '—— 以下为 V121 说明 ——\n'
if history.startswith('奶蛙派对 V122'):
    history = history[history.index(DIVIDER) + len(DIVIDER):]
guide = '''奶蛙派对 V122 · 洗浴中心换上新画面

洗浴中心是第五张换成新画风「电影感写实」的地图：中庭上方开了两条天窗，午后偏暖的阳光穿过两层楼照到一楼的水池边；大理石、柱子、木门、玻璃栏杆有了真实的质感，水池保持清亮的水色；镜子照常工作（镜子里的画面不额外开全局光照，免得卡）。其他地图之后继续逐张换。
画质设置对这张图的影响和前几张一样：精细 = 全局光照反弹 + 光柱 + 反射；标准 = 光柱和中间一列灯的阴影；流畅 = 都关（室内的阳光仍只从天窗照进来）。
检查：洗浴中心地图测试、客厅、游乐园、超市、速递测试、地图物理测试、模式与地图分配测试、Chaos Crate Brawl 规则测试 33 项、瞄准镜测试通过；三档画质各截图检查并测帧时间；打包后的版本冒烟测试无报错；4 台联机客户端 + 2 个陪练用打包后的版本跑完 8 回合四次，分数和角色一致。
''' + DIVIDER + history
NAMES = ['小白客厅', '奶蛙游乐园', '通宵网吧', '奶蛙洗浴中心', '曼巴烧烤摊', '攀登顶峰', '电玩城', '玻璃桥', '小超市', '雪地冰场', '冰湖广场', '快递分拣中心', '彼岸参道', '高原赛道', '曼巴']
new_part = guide[:guide.index('—— 以下为')]
assert not [n for n in NAMES if n in new_part], [n for n in NAMES if n in new_part]
(release / '先读我.txt').write_text(guide, encoding='utf-8-sig')
# (2026-11-12, the user: no per-version 验证记录 file in the release folder - 先读我.txt has the whole history)

zip_pending = W / '奶蛙派对_测试版_v122_pending.zip'
zip_final = W / '奶蛙派对_测试版.zip'
with zipfile.ZipFile(zip_pending, 'w', zipfile.ZIP_DEFLATED, compresslevel=6) as z:
    for file in sorted(release.rglob('*')):
        if file.is_file() and not file.name.endswith('.tmp'):
            z.write(file, Path(release.name) / file.relative_to(release))
with zipfile.ZipFile(zip_pending) as z:
    assert z.testzip() is None
    assert hashlib.sha256(z.read('奶蛙派对_Play/奶蛙派对.pck')).digest() == hashlib.sha256(official.read_bytes()).digest()
zip_pending.replace(zip_final)

manifest = dict(version=122, pack_bytes=official.stat().st_size,
                pack_sha256=hashlib.sha256(official.read_bytes()).hexdigest(),
                zip_bytes=zip_final.stat().st_size, previous_pack_backup=str(saved.relative_to(R)))
(R / 'tests' / 'release_v122.json').write_text(json.dumps(manifest, indent=2, ensure_ascii=False), encoding='utf-8')
print(json.dumps(manifest, ensure_ascii=False))
