"""Publish V34 (character size 66/76 cm + crouch) into 咪哈游_Play after the pending pack passed its smoke test."""
from pathlib import Path
import shutil, hashlib, zipfile, json

R = Path(__file__).resolve().parents[1]
W = R.parent.resolve()
release = (W / '咪哈游_Play').resolve()
backup = (R / 'art_source' / 'v33_release_backup').resolve()
assert release.is_relative_to(W) and backup.is_relative_to(W)

pending = release / '咪哈游_v34_pending.pck'
official = release / '咪哈游.pck'
assert pending.exists() and pending.stat().st_size > 150_000_000
backup.mkdir(exist_ok=True)
saved = backup / '咪哈游_v33.pck'
if not saved.exists():
    shutil.copy2(official, saved)
pending.replace(official)

guide = '''咪哈游 V34 · 角色体型放大 + 下蹲

角色在游戏内的体型改为：耄耋 66 cm、奶蛙 76 cm（餐桌 75 cm）。模型、碰撞体、视角高度、名字/帽子/炸弹位置一起调整。
新增下蹲：按住 C 下蹲，可移动但速度减半；桌底只有 63 cm 高，站着进不去，蹲下才能钻过。
在桌下松开 C 时，若头顶有遮挡会保持下蹲，出来后自动站起。陪练遇到只能蹲着通过的低处会自动下蹲。
小白客厅的手纸架改为四个位置螺旋上升的搁板，放大后的耄耋仍能一路跳到顶端取得手纸。
检查：158 段真实物理跳跃全部通过；两名角色站立钻不过桌底、下蹲可以通过、松键保持下蹲、钻出后自动站起均通过；12 项交互全部通过。

—— 以下为 V33 说明 ——


双击“开始游戏.cmd”。显卡兼容问题使用“兼容模式启动.cmd”。联机时所有玩家需使用同一版本的完整文件夹。

七张地图全部用新的模块化零件重做：61 个独立零件（桌椅、烤炉、摊位、食物、纸箱堆、米袋、冰柜、煤气罐、
凳子堆、篷布屏风、灯笼、调料架、盘子堆等），每件带手工感的木板缝、歪斜、磨损与烘焙接触阴影。
比例统一为 4 游戏单位 = 1 米：耄耋约 44 cm、奶蛙约 56 cm，桌子 75 cm、烤炉 86 cm、盘子 24 cm、烤串 27 cm。
曼巴烧烤摊每个摊位从后到前为库存→备料台/烤炉→员工通道→出餐台；摊位后巷贯通可绕行，
篷布屏风与凳子堆遮挡视线，桌下可钻、踏凳可跳上桌。金属、木、塑料、食物、纸箱分别设置纹理与反光；
夜市照明为冷蓝夜色 + 灯笼 + 每摊三盏工作灯。奶蛙游乐园与电玩城设施交互保持可用。

检查：159 段真实物理跳跃全部通过；12 项交互全部通过；烧烤摊零穿插、零悬空、地面全部连通。
旧版与新版对比：项目目录“地图重制检查V33/地图对比.html”。
'''
(release / '先读我.txt').write_text(guide, encoding='utf-8-sig')
(release / '验证记录_v34.txt').write_text(guide, encoding='utf-8-sig')

zip_pending = W / '咪哈游_测试版_v34_pending.zip'
zip_final = W / '咪哈游_测试版.zip'
with zipfile.ZipFile(zip_pending, 'w', zipfile.ZIP_DEFLATED, compresslevel=6) as z:
    for file in sorted(release.rglob('*')):
        if file.is_file():
            z.write(file, Path(release.name) / file.relative_to(release))
with zipfile.ZipFile(zip_pending) as z:
    assert z.testzip() is None
    assert hashlib.sha256(z.read('咪哈游_Play/咪哈游.pck')).digest() == hashlib.sha256(official.read_bytes()).digest()
zip_pending.replace(zip_final)

manifest = dict(version=34, pack_bytes=official.stat().st_size,
                pack_sha256=hashlib.sha256(official.read_bytes()).hexdigest(),
                zip_bytes=zip_final.stat().st_size, previous_pack_backup=str(saved.relative_to(R)))
(R / 'tests' / 'release_v34.json').write_text(json.dumps(manifest, indent=2, ensure_ascii=False), encoding='utf-8')
print(json.dumps(manifest, ensure_ascii=False))
