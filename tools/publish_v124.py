"""Publish V124: the humanoid 奶蛙 model replaces the V30 frog."""
from pathlib import Path
import shutil, hashlib, zipfile, json

R = Path(__file__).resolve().parents[1]
W = R.parent.resolve()
release = (W / '奶蛙派对_Play').resolve()
backup = (R / 'art_source' / 'v122_release_backup').resolve()
assert release.is_relative_to(W) and backup.is_relative_to(W)

pending = release / '奶蛙派对_v124_pending.pck'
official = release / '奶蛙派对.pck'
assert pending.exists() and pending.stat().st_size > 150_000_000
backup.mkdir(exist_ok=True)
saved = backup / '奶蛙派对_v122.pck'
if not saved.exists():
    shutil.copy2(official, saved)
pending.replace(official)
# Keep only the newest release backup (the user, 2026-11-12: older ones were 36 GB of clutter)
for old in (R / 'art_source').glob('v*_release_backup'):
    if old.is_dir() and old.resolve() != backup:
        shutil.rmtree(old)

history = (release / '先读我.txt').read_text(encoding='utf-8-sig')
# A re-publish of V124 (fixed build) must not stack a second V124 section on top of the first.
DIVIDER = '—— 以下为 V122 说明 ——\n'
if history.startswith('奶蛙派对 V124'):
    history = history[history.index(DIVIDER) + len(DIVIDER):]
guide = '''奶蛙派对 V124 · 奶蛙换成新的人形模型

角色「奶蛙」换成了新的人形模型：有膝盖、脚掌和五根手指，旧版奶蛙模型已从游戏里删除。（版本号从 V122 直接到 V124，中间的 V123 是没有发布的候选。）
动作全部按新骨骼重做：待机、走、跑、跳、下蹲、左键出拳、大笑（仰头大笑和弯腰捧腹交替，双手捂肚子），以及各种道具的握持和使用。走路时脚掌踩地不打滑，肚子保持圆。
双手握持按新模型的手臂长度重新设计：步枪和火箭筒改为侧身站姿，篮球抱在胸前，小包裹抱在胸前，大包裹顶在头上用双手扶住；锤子为单手。
第一人称用的是新模型自己的右臂，有真实的手指。
表情：大笑时嘴沿模型原有的嘴唇真正张开，露出上下两排牙和舌头，眼睛闭成向上的弧线；平时每隔几秒眨一次眼。
眼神：别人的奶蛙在你走近时，两只眼珠会一起看向你；你离得远，它的眼睛就保持平常的样子。这是每个人的电脑各自算的，所以不同玩家看到的同一只奶蛙，眼神可以不一样。你自己的奶蛙（第三人称）会看向离它最近的玩家。
一起换成新模型的地方：主菜单和选角色界面的展示与头像、三张地图里的奶蛙雕像（保持大笑喷水的造型）、拉力赛路边的观众、被淘汰时的碎片和残骸；有雕像的三张地图重新渲染了加载画面。
耄耋没有改动。
检查：Chaos Crate Brawl 规则测试 33 项、瞄准镜测试、两张有雕像的地图测试、地图物理测试、模式与地图分配测试、拉力赛四组测试、训练营测试、界面走查通过；大笑时从 264 个角度和时刻检查没有穿帮；打包后的版本两个角色各三种模式冒烟测试无报错；4 台联机客户端 + 2 个陪练用打包后的版本跑完 8 回合三次，分数和角色一致。
还没做的：眼神跟随只在单机里用陪练模拟过，没有由两位真人玩家在联网对局里对比；旧版奶蛙的一部分动作代码还留在工程里但已不再使用。
''' + DIVIDER + history
NAMES = ['小白客厅', '奶蛙游乐园', '通宵网吧', '奶蛙洗浴中心', '曼巴烧烤摊', '攀登顶峰', '电玩城', '玻璃桥', '小超市', '雪地冰场', '冰湖广场', '快递分拣中心', '彼岸参道', '高原赛道', '曼巴']
new_part = guide[:guide.index('—— 以下为')]
assert not [n for n in NAMES if n in new_part], [n for n in NAMES if n in new_part]
(release / '先读我.txt').write_text(guide, encoding='utf-8-sig')
CREDIT = '''
## V124 奶蛙人形模型

角色「奶蛙」改用用户提供的 Meshy AI 生成模型（`Meshy_AI_Waving_Yellow_Blob_20261114_animated_mixamo_All_animation.glb`，带 mixamo 命名的骨架，T 字绑定姿势）。这是 Meshy 导出的原始网格和贴图，不是本地重建；模型的使用权属以用户的 Meshy 账号条款为准。Meshy 自带的动画没有使用。
`tools/frog_human_v124.py` 在本地 Blender 中处理：修正蒙皮权重、修补网格破面、把手部贴图调匀、重建嘴周围的皮肤并重新烘焙这一块贴图、制作口腔、牙齿、舌头、眼球、瞳孔和眼皮，并导出第一人称用的右臂。全部动作为 `scripts/frog_human.gd` 中的程序骨骼动作，未使用 Mixamo 动画。淘汰碎片与残骸由 `tools/derived_frog_v23.py` 从新模型重新生成。笑声仍为用户原声，未替换。
旧版奶蛙（本地重建的 V30 模型）及其历史对比模型已从工程的运行资源中删除；含旧版模型的上一个发布包备份在 `art_source/v122_release_backup/`。
'''
for doc in ('素材来源.md', 'ASSETS.md'):
    text = (release / doc).read_text(encoding='utf-8')
    if '## V124 奶蛙人形模型' not in text:
        (release / doc).write_text(text.rstrip('\n') + '\n' + CREDIT, encoding='utf-8')
# (2026-11-12, the user: no per-version 验证记录 file in the release folder - 先读我.txt has the whole history)

zip_pending = W / '奶蛙派对_测试版_v124_pending.zip'
zip_final = W / '奶蛙派对_测试版.zip'
with zipfile.ZipFile(zip_pending, 'w', zipfile.ZIP_DEFLATED, compresslevel=6) as z:
    for file in sorted(release.rglob('*')):
        if file.is_file() and not file.name.endswith('.tmp'):
            z.write(file, Path(release.name) / file.relative_to(release))
with zipfile.ZipFile(zip_pending) as z:
    assert z.testzip() is None
    assert hashlib.sha256(z.read('奶蛙派对_Play/奶蛙派对.pck')).digest() == hashlib.sha256(official.read_bytes()).digest()
zip_pending.replace(zip_final)

manifest = dict(version=124, pack_bytes=official.stat().st_size,
                pack_sha256=hashlib.sha256(official.read_bytes()).hexdigest(),
                zip_bytes=zip_final.stat().st_size, previous_pack_backup=str(saved.relative_to(R)))
(R / 'tests' / 'release_v124.json').write_text(json.dumps(manifest, indent=2, ensure_ascii=False), encoding='utf-8')
print(json.dumps(manifest, ensure_ascii=False))
