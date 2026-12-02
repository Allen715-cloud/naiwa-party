"""Publish V126: 奶蛙 pushes supermarket carts (hands on the lowered handle) and sits in the basket."""
from pathlib import Path
import shutil, hashlib, zipfile, json

R = Path(__file__).resolve().parents[1]
W = R.parent.resolve()
release = (W / '奶蛙派对_Play').resolve()
backup = (R / 'art_source' / 'v125_release_backup').resolve()
assert release.is_relative_to(W) and backup.is_relative_to(W)

pending = release / '奶蛙派对_v126_pending.pck'
official = release / '奶蛙派对.pck'
assert pending.exists() and pending.stat().st_size > 150_000_000
backup.mkdir(exist_ok=True)
saved = backup / '奶蛙派对_v125.pck'
if not saved.exists():
    shutil.copy2(official, saved)
pending.replace(official)
# Keep only the newest release backup (the user, 2026-11-12: older ones were 36 GB of clutter)
for old in (R / 'art_source').glob('v*_release_backup'):
    if old.is_dir() and old.resolve() != backup:
        shutil.rmtree(old)

history = (release / '先读我.txt').read_text(encoding='utf-8-sig')
# A re-publish of V126 (fixed build) must not stack a second V126 section on top of the first.
DIVIDER = '—— 以下为 V125 说明 ——\n'
if history.startswith('奶蛙派对 V126'):
    history = history[history.index(DIVIDER) + len(DIVIDER):]
guide = '''奶蛙派对 V126 · 奶蛙推购物车

奶蛙推超市购物车有了推车动作：身体前倾，两只手握住把手，脚下照常走路，手不离开把手；推着转弯时身体跟着车头转。
坐进购物车车筐里时，用和车车爆副驾驶同样的坐姿：靠着车筐后面的儿童座板，双手放在肚子上，两条腿往前伸。
购物车的把手降到了奶蛙胸口的高度（原来在车筐顶上，比奶蛙的头还高，手够不着）；耄耋推车时往后站了一点，不会碰到降低后的把手。
耄耋的动作没有改动。
检查：奶蛙推车时两只手都握在把手上；购物车所在地图的碰撞检查和两个角色的防卡检查通过；购物车测试 13 项、所在地图测试 13 项通过；打包后的版本两个角色冒烟测试无报错，联机客户端校验三次通过。
还没做的：推车和坐车筐的动作没有由两位真人玩家在联网对局里对比过。
''' + DIVIDER + history
NAMES = ['小白客厅', '奶蛙游乐园', '通宵网吧', '奶蛙洗浴中心', '曼巴烧烤摊', '攀登顶峰', '电玩城', '玻璃桥', '小超市', '雪地冰场', '冰湖广场', '快递分拣中心', '彼岸参道', '高原赛道', '曼巴', '游乐园']
new_part = guide[:guide.index('—— 以下为')]
assert not [n for n in NAMES if n in new_part], [n for n in NAMES if n in new_part]
(release / '先读我.txt').write_text(guide, encoding='utf-8-sig')
# (no new third-party assets in V126: the cart handle is built by our own scripts)

zip_pending = W / '奶蛙派对_测试版_v126_pending.zip'
zip_final = W / '奶蛙派对_测试版.zip'
with zipfile.ZipFile(zip_pending, 'w', zipfile.ZIP_DEFLATED, compresslevel=6) as z:
    for file in sorted(release.rglob('*')):
        if file.is_file() and not file.name.endswith('.tmp'):
            z.write(file, Path(release.name) / file.relative_to(release))
with zipfile.ZipFile(zip_pending) as z:
    assert z.testzip() is None
    assert hashlib.sha256(z.read('奶蛙派对_Play/奶蛙派对.pck')).digest() == hashlib.sha256(official.read_bytes()).digest()
zip_pending.replace(zip_final)

manifest = dict(version=126, pack_bytes=official.stat().st_size,
                pack_sha256=hashlib.sha256(official.read_bytes()).hexdigest(),
                zip_bytes=zip_final.stat().st_size, previous_pack_backup=str(saved.relative_to(R)))
(R / 'tests' / 'release_v126.json').write_text(json.dumps(manifest, indent=2, ensure_ascii=False), encoding='utf-8')
print(json.dumps(manifest, ensure_ascii=False))
