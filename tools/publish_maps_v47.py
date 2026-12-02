"""Publish V47 (玻璃桥 mode + map, net cafe headset, cat first-person arm textures in the pack) into 咪哈游_Play after the pending pack passed its smoke test."""
from pathlib import Path
import shutil, hashlib, zipfile, json

R = Path(__file__).resolve().parents[1]
W = R.parent.resolve()
release = (W / '咪哈游_Play').resolve()
backup = (R / 'art_source' / 'v46_release_backup').resolve()
assert release.is_relative_to(W) and backup.is_relative_to(W)

pending = release / '咪哈游_v47_pending.pck'
official = release / '咪哈游.pck'
assert pending.exists() and pending.stat().st_size > 150_000_000
backup.mkdir(exist_ok=True)
saved = backup / '咪哈游_v46.pck'
if not saved.exists():
    shutil.copy2(official, saved)
pending.replace(official)

history = (release / '先读我.txt').read_text(encoding='utf-8-sig')
guide = '''咪哈游 V47 · 新模式：玻璃桥

玻璃桥（第 7 种模式，专属地图「玻璃桥」）：起点和终点之间是 16 排玻璃，每排左右两块。有的排里藏着一块一踩就碎的普通玻璃，掉下去就淘汰。
  不用排队，所有人自由往前跳，按走完的先后计分。碎掉的玻璃不会复原，可以看别人怎么走；也可以用左键把别人推下去。
  藏普通玻璃的排数随人数变化（1 人 4 排、6 人 7 排、12 人 11 排）。一局 8 回合现在会玩到全部 7 种模式。
通宵网吧：桌上那个看不出是什么的黑圈，换成了挂在耳机架上的头戴式耳机。
修复：之前打包时漏掉了耄耋第一人称手臂的贴图，玩耄耋时第一人称手臂会加载失败；现在已经打进包里。
检查：323 段真实物理跳跃、14 项交互、游乐园 17 项、网吧/电玩城 9 项、攀登顶峰 16 项、玻璃桥 16 项全部通过。
对比：「地图重制检查V47/玻璃桥与耳机.html」。

—— 以下为 V46 说明 ——
''' + history  # the previous 先读我 keeps its own title line
(release / '先读我.txt').write_text(guide, encoding='utf-8-sig')
(release / '验证记录_v47.txt').write_text(guide, encoding='utf-8-sig')

zip_pending = W / '咪哈游_测试版_v47_pending.zip'
zip_final = W / '咪哈游_测试版.zip'
with zipfile.ZipFile(zip_pending, 'w', zipfile.ZIP_DEFLATED, compresslevel=6) as z:
    for file in sorted(release.rglob('*')):
        if file.is_file() and not file.name.endswith('.tmp'):
            z.write(file, Path(release.name) / file.relative_to(release))
with zipfile.ZipFile(zip_pending) as z:
    assert z.testzip() is None
    assert hashlib.sha256(z.read('咪哈游_Play/咪哈游.pck')).digest() == hashlib.sha256(official.read_bytes()).digest()
zip_pending.replace(zip_final)

manifest = dict(version=47, pack_bytes=official.stat().st_size,
                pack_sha256=hashlib.sha256(official.read_bytes()).hexdigest(),
                zip_bytes=zip_final.stat().st_size, previous_pack_backup=str(saved.relative_to(R)))
(R / 'tests' / 'release_v47.json').write_text(json.dumps(manifest, indent=2, ensure_ascii=False), encoding='utf-8')
print(json.dumps(manifest, ensure_ascii=False))
