"""Publish V115: 车车爆 seat chooser card trimmed to the two choices and E 取消 (the user)."""
from pathlib import Path
import shutil, hashlib, zipfile, json

R = Path(__file__).resolve().parents[1]
W = R.parent.resolve()
release = (W / '奶蛙派对_Play').resolve()
backup = (R / 'art_source' / 'v114_release_backup').resolve()
assert release.is_relative_to(W) and backup.is_relative_to(W)

pending = release / '奶蛙派对_v115_pending.pck'
official = release / '奶蛙派对.pck'
assert pending.exists() and pending.stat().st_size > 150_000_000
backup.mkdir(exist_ok=True)
saved = backup / '奶蛙派对_v114.pck'
if not saved.exists():
    shutil.copy2(official, saved)
pending.replace(official)

history = (release / '先读我.txt').read_text(encoding='utf-8-sig')
guide = '''奶蛙派对 V115 · 车车爆选座位卡片精简

选座位：卡片上只留两个选项“1 主驾驶”“2 副驾驶”和下方一行小字“E 取消”；去掉了标题“选座位”、两行说明文字和队伍标签，卡片也变矮了。操作不变：按 1 或 2 选座，再按一次 E 取消。
检查：界面检查 9 项通过（新增：卡片上只有 1 主驾驶 / 2 副驾驶 / E 取消）；车车爆规则测试 47 项、第二次试玩修改测试 17 项、界面测试、训练营测试通过；打包后的版本用两个角色各在 Chaos Crate Brawl 和车车爆冒烟测试无报错；4 台联机客户端 + 2 个陪练用打包后的版本跑完 8 回合三次（含一次以车车爆开局），分数和角色一致。
—— 以下为 V114 说明 ——
''' + history
NAMES = ['小白客厅', '奶蛙游乐园', '通宵网吧', '奶蛙洗浴中心', '曼巴烧烤摊', '攀登顶峰', '电玩城', '玻璃桥', '小超市', '雪地冰场', '冰湖广场', '快递分拣中心', '彼岸参道', '高原赛道', '曼巴']
new_part = guide[:guide.index('—— 以下为')]
assert not [n for n in NAMES if n in new_part], [n for n in NAMES if n in new_part]
(release / '先读我.txt').write_text(guide, encoding='utf-8-sig')
(release / '验证记录_v115.txt').write_text(guide, encoding='utf-8-sig')

zip_pending = W / '奶蛙派对_测试版_v115_pending.zip'
zip_final = W / '奶蛙派对_测试版.zip'
with zipfile.ZipFile(zip_pending, 'w', zipfile.ZIP_DEFLATED, compresslevel=6) as z:
    for file in sorted(release.rglob('*')):
        if file.is_file() and not file.name.endswith('.tmp'):
            z.write(file, Path(release.name) / file.relative_to(release))
with zipfile.ZipFile(zip_pending) as z:
    assert z.testzip() is None
    assert hashlib.sha256(z.read('奶蛙派对_Play/奶蛙派对.pck')).digest() == hashlib.sha256(official.read_bytes()).digest()
zip_pending.replace(zip_final)

manifest = dict(version=115, pack_bytes=official.stat().st_size,
                pack_sha256=hashlib.sha256(official.read_bytes()).hexdigest(),
                zip_bytes=zip_final.stat().st_size, previous_pack_backup=str(saved.relative_to(R)))
(R / 'tests' / 'release_v115.json').write_text(json.dumps(manifest, indent=2, ensure_ascii=False), encoding='utf-8')
print(json.dumps(manifest, ensure_ascii=False))
