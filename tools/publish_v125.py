"""Publish V125: 奶蛙 sits in vehicles (driver's hands on the wheel), car cabins and bumper cars refitted."""
from pathlib import Path
import shutil, hashlib, zipfile, json

R = Path(__file__).resolve().parents[1]
W = R.parent.resolve()
release = (W / '奶蛙派对_Play').resolve()
backup = (R / 'art_source' / 'v124_release_backup').resolve()
assert release.is_relative_to(W) and backup.is_relative_to(W)

pending = release / '奶蛙派对_v125_pending.pck'
official = release / '奶蛙派对.pck'
assert pending.exists() and pending.stat().st_size > 150_000_000
backup.mkdir(exist_ok=True)
saved = backup / '奶蛙派对_v124.pck'
if not saved.exists():
    shutil.copy2(official, saved)
pending.replace(official)
# Keep only the newest release backup (the user, 2026-11-12: older ones were 36 GB of clutter)
for old in (R / 'art_source').glob('v*_release_backup'):
    if old.is_dir() and old.resolve() != backup:
        shutil.rmtree(old)

history = (release / '先读我.txt').read_text(encoding='utf-8-sig')
# A re-publish of V125 (fixed build) must not stack a second V125 section on top of the first.
DIVIDER = '—— 以下为 V124 说明 ——\n'
if history.startswith('奶蛙派对 V125'):
    history = history[history.index(DIVIDER) + len(DIVIDER):]
guide = '''奶蛙派对 V125 · 奶蛙坐车有了坐姿

奶蛙坐车时不再保持跳跃的姿势：
· 车车爆主驾驶、开碰碰车：坐在座垫上，身子微微前倾，双手向前握住方向盘，方向盘转动时手跟着转。
· 车车爆副驾驶：坐姿，背靠椅背，双手放在肚子上。按 W 探出天窗时是正常站姿，按 S 坐回去。
· 坐着时身体始终朝车头；坐着也能大笑，幅度小一些。
为了让新奶蛙坐得进去、手够得着方向盘，车里也改了：
· 车车爆的五种车：座垫按各自车顶高度降低，坐直后头不会穿出车顶；方向盘换成小一号的圆环，加了转向柱，挪到手够得着又不碰肚子的位置。
· 碰碰车：座垫和椅背移到车尾，方向盘换成带转向柱的圆环放在车头。车的外形大小和碰撞不变；耄耋的座位往前挪了一点，坐在新椅背前面。
耄耋的动作没有改动。
检查：五种车和碰碰车里奶蛙双手都握在方向盘上（方向盘打满时一只手会稍微离开轮缘）；耄耋在两种车里都检查过；碰碰车所在地图的碰撞检查和两个角色的防卡检查通过；拉力赛四组测试、Chaos Crate Brawl 规则测试 33 项、瞄准镜测试通过；打包后的版本两个角色冒烟测试无报错，联机客户端校验三次通过。
还没做的：坐车姿势没有由两位真人玩家在联网对局里对比过。
''' + DIVIDER + history
NAMES = ['小白客厅', '奶蛙游乐园', '通宵网吧', '奶蛙洗浴中心', '曼巴烧烤摊', '攀登顶峰', '电玩城', '玻璃桥', '小超市', '雪地冰场', '冰湖广场', '快递分拣中心', '彼岸参道', '高原赛道', '曼巴', '游乐园']
new_part = guide[:guide.index('—— 以下为')]
assert not [n for n in NAMES if n in new_part], [n for n in NAMES if n in new_part]
(release / '先读我.txt').write_text(guide, encoding='utf-8-sig')
# (no new third-party assets in V125: the seats, wheels and columns are built by our own scripts)

zip_pending = W / '奶蛙派对_测试版_v125_pending.zip'
zip_final = W / '奶蛙派对_测试版.zip'
with zipfile.ZipFile(zip_pending, 'w', zipfile.ZIP_DEFLATED, compresslevel=6) as z:
    for file in sorted(release.rglob('*')):
        if file.is_file() and not file.name.endswith('.tmp'):
            z.write(file, Path(release.name) / file.relative_to(release))
with zipfile.ZipFile(zip_pending) as z:
    assert z.testzip() is None
    assert hashlib.sha256(z.read('奶蛙派对_Play/奶蛙派对.pck')).digest() == hashlib.sha256(official.read_bytes()).digest()
zip_pending.replace(zip_final)

manifest = dict(version=125, pack_bytes=official.stat().st_size,
                pack_sha256=hashlib.sha256(official.read_bytes()).hexdigest(),
                zip_bytes=zip_final.stat().st_size, previous_pack_backup=str(saved.relative_to(R)))
(R / 'tests' / 'release_v125.json').write_text(json.dumps(manifest, indent=2, ensure_ascii=False), encoding='utf-8')
print(json.dumps(manifest, ensure_ascii=False))
