"""Publish V121: the living room in the chosen art direction; the sun no longer floods indoor maps at 流畅."""
from pathlib import Path
import shutil, hashlib, zipfile, json

R = Path(__file__).resolve().parents[1]
W = R.parent.resolve()
release = (W / '奶蛙派对_Play').resolve()
backup = (R / 'art_source' / 'v120_release_backup').resolve()
assert release.is_relative_to(W) and backup.is_relative_to(W)

pending = release / '奶蛙派对_v121_pending.pck'
official = release / '奶蛙派对.pck'
assert pending.exists() and pending.stat().st_size > 150_000_000
backup.mkdir(exist_ok=True)
saved = backup / '奶蛙派对_v120.pck'
if not saved.exists():
    shutil.copy2(official, saved)
pending.replace(official)
# Keep only the newest release backup (the user, 2026-11-12: older ones were 36 GB of clutter)
for old in (R / 'art_source').glob('v*_release_backup'):
    if old.is_dir() and old.resolve() != backup:
        shutil.rmtree(old)

history = (release / '先读我.txt').read_text(encoding='utf-8-sig')
# A re-publish of V121 (fixed build) must not stack a second V121 section on top of the first.
DIVIDER = '—— 以下为 V120 说明 ——\n'
if history.startswith('奶蛙派对 V121'):
    history = history[history.index(DIVIDER) + len(DIVIDER):]
guide = '''奶蛙派对 V121 · 客厅换上新画面

客厅是第四张换成新画风「电影感写实」的地图：天花板开了两条天窗，午后偏暖的阳光斜照进来，在深色木地板上落下一道道光带；吊灯和台灯是温暖的局部光；木地板是均匀的缎面光泽，看得清木纹。其他地图之后继续逐张换。
修复：画质选「流畅」时，仓库、超市和客厅这几张室内图的阳光会穿过屋顶照亮整个房间（「流畅」原本关掉了所有阴影）。现在室内图的太阳在任何画质下都保留阴影，阳光只从天窗照进来，「流畅」也因此更流畅一些。
修复：上一版说明里提到的游乐园测试那一项已经查清，是测试本身的问题（谁是狙神一队被全灭就立即结束回合，单个回合太短），和新画面无关；测试已改为累计 60 秒的实际对局再判断，连跑 6 次全部通过。
检查：客厅地图测试、游乐园测试、超市测试、速递规则测试 17 项、地图物理测试、模式与地图分配测试、Chaos Crate Brawl 规则测试 33 项、瞄准镜测试通过；三档画质各截图检查并测帧时间；打包后的版本冒烟测试无报错；4 台联机客户端 + 2 个陪练用打包后的版本跑完 8 回合四次，分数和角色一致。
''' + DIVIDER + history
NAMES = ['小白客厅', '奶蛙游乐园', '通宵网吧', '奶蛙洗浴中心', '曼巴烧烤摊', '攀登顶峰', '电玩城', '玻璃桥', '小超市', '雪地冰场', '冰湖广场', '快递分拣中心', '彼岸参道', '高原赛道', '曼巴']
new_part = guide[:guide.index('—— 以下为')]
assert not [n for n in NAMES if n in new_part], [n for n in NAMES if n in new_part]
(release / '先读我.txt').write_text(guide, encoding='utf-8-sig')
# (2026-11-12, the user: no per-version 验证记录 file in the release folder - 先读我.txt has the whole history)

zip_pending = W / '奶蛙派对_测试版_v121_pending.zip'
zip_final = W / '奶蛙派对_测试版.zip'
with zipfile.ZipFile(zip_pending, 'w', zipfile.ZIP_DEFLATED, compresslevel=6) as z:
    for file in sorted(release.rglob('*')):
        if file.is_file() and not file.name.endswith('.tmp'):
            z.write(file, Path(release.name) / file.relative_to(release))
with zipfile.ZipFile(zip_pending) as z:
    assert z.testzip() is None
    assert hashlib.sha256(z.read('奶蛙派对_Play/奶蛙派对.pck')).digest() == hashlib.sha256(official.read_bytes()).digest()
zip_pending.replace(zip_final)

manifest = dict(version=121, pack_bytes=official.stat().st_size,
                pack_sha256=hashlib.sha256(official.read_bytes()).hexdigest(),
                zip_bytes=zip_final.stat().st_size, previous_pack_backup=str(saved.relative_to(R)))
(R / 'tests' / 'release_v121.json').write_text(json.dumps(manifest, indent=2, ensure_ascii=False), encoding='utf-8')
print(json.dumps(manifest, ensure_ascii=False))
