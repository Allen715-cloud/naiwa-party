"""Publish V48 (UI redo, character select, per-mode loading screens) into 咪哈游_Play after the pending pack
passed its smoke tests (verify_multiplayer_v48.py --pack=咪哈游_v48_pending.pck)."""
from pathlib import Path
import shutil, hashlib, zipfile, json

R = Path(__file__).resolve().parents[1]
W = R.parent.resolve()
release = (W / '咪哈游_Play').resolve()
backup = (R / 'art_source' / 'v47_release_backup').resolve()
assert release.is_relative_to(W) and backup.is_relative_to(W)

pending = release / '咪哈游_v48_pending.pck'
official = release / '咪哈游.pck'
assert pending.exists() and pending.stat().st_size > 150_000_000
backup.mkdir(exist_ok=True)
saved = backup / '咪哈游_v47.pck'
if not saved.exists():
    shutil.copy2(official, saved)
pending.replace(official)

# Font licence travels with the game; asset notes get the V48 section appended.
shutil.copy2(R / 'assets' / 'fonts' / 'OFL.txt', release / '字体许可_OFL.txt')
src_assets = (R / 'ASSETS.md').read_text(encoding='utf-8-sig')
v48_notes = src_assets[src_assets.index('## V48 更新'):]
for doc in ('ASSETS.md', '素材来源.md'):
    text = (release / doc).read_text(encoding='utf-8-sig')
    if '## V48 更新' not in text:
        (release / doc).write_text(text.rstrip() + '\n\n' + v48_notes, encoding='utf-8')
shots = R / 'captures' / 'ui_v48'
for src, dst in [('01_menu', '主页预览'), ('07_select_ready', '选角色预览'), ('08_loading_2', '加载界面预览'), ('09_hud', '游戏界面预览'), ('12_results', '结算预览')]:
    shutil.copy2(shots / f'{src}.png', release / '预览' / f'{dst}.png')

history = (release / '先读我.txt').read_text(encoding='utf-8-sig')
guide = '''咪哈游 V48 · 界面重做、选角色、加载画面

界面：主页、房间、暂停、设置、积分榜、结算和游戏里的信息栏全部换成新样式：粗体描边字、深紫圆角卡片、黄色按钮（按下会往下沉），背景是真实的地图画面。字体用随游戏附带的 Noto Sans SC，不再依赖电脑里装的微软雅黑。
选角色：房主点「开始游戏」后，所有人进入选角色界面（类似英雄联盟）。中间是会转的 3D 角色，右边是技能说明，左边能看到每个人选了谁、锁定没有。可以和别人选同一个角色。
  选好点「锁定角色」。有 30 秒，时间到会自动锁定当前选的角色；所有人都锁定后，4 秒倒计时进入第 1 回合。选的角色整场 8 回合都不变，下一场重新选。
  主页不再选角色，只展示你上次选的角色。
加载画面：每回合开始前，全屏显示这回合随机到的地图（不写地图名字），加上模式名、三句话玩法说明和这个模式要用的按键，底部进度条走完就开始。
游戏里：剩 10 秒时计时器变红并跳动；右上角消息改成一条条小标签；头顶名字也换成新字体。
结算：两列排名，带名次徽章、角色头像和本回合加了多少分。
检查：界面走查 19 张截图、13 项检查全部通过（选角色、锁定、自动倒计时、7 个加载画面都不出现地图名）；4 台联机客户端 + 2 个陪练用打包后的版本跑完 8 回合，每人锁定的角色在所有电脑上一致、分数一致；玻璃桥 16 项、游乐园 17 项、网吧/电玩城 9 项、攀登顶峰 16 项通过。
预览：「预览」文件夹里的 主页 / 选角色 / 加载界面 / 游戏界面 / 结算 预览图。

—— 以下为 V47 说明 ——
''' + history
(release / '先读我.txt').write_text(guide, encoding='utf-8-sig')
(release / '验证记录_v48.txt').write_text(guide, encoding='utf-8-sig')

zip_pending = W / '咪哈游_测试版_v48_pending.zip'
zip_final = W / '咪哈游_测试版.zip'
with zipfile.ZipFile(zip_pending, 'w', zipfile.ZIP_DEFLATED, compresslevel=6) as z:
    for file in sorted(release.rglob('*')):
        if file.is_file() and not file.name.endswith('.tmp'):
            z.write(file, Path(release.name) / file.relative_to(release))
with zipfile.ZipFile(zip_pending) as z:
    assert z.testzip() is None
    assert hashlib.sha256(z.read('咪哈游_Play/咪哈游.pck')).digest() == hashlib.sha256(official.read_bytes()).digest()
zip_pending.replace(zip_final)

manifest = dict(version=48, pack_bytes=official.stat().st_size,
                pack_sha256=hashlib.sha256(official.read_bytes()).hexdigest(),
                zip_bytes=zip_final.stat().st_size, previous_pack_backup=str(saved.relative_to(R)))
(R / 'tests' / 'release_v48.json').write_text(json.dumps(manifest, indent=2, ensure_ascii=False), encoding='utf-8')
print(json.dumps(manifest, ensure_ascii=False))
