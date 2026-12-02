"""Publish V49: the game is renamed 咪哈游 → 奶蛙派对 (release folder 奶蛙派对_Play, 奶蛙派对.exe / .pck, 奶蛙派对_测试版.zip)."""
from pathlib import Path
import shutil, hashlib, zipfile, json

R = Path(__file__).resolve().parents[1]
W = R.parent.resolve()
release = (W / '奶蛙派对_Play').resolve()
backup = (R / 'art_source' / 'v48_release_backup').resolve()
assert release.is_relative_to(W) and backup.is_relative_to(W)

pending = release / '奶蛙派对_v49_pending.pck'
official = release / '奶蛙派对.pck'
assert pending.exists() and pending.stat().st_size > 150_000_000
backup.mkdir(exist_ok=True)
saved = backup / '咪哈游_v48.pck'
if not saved.exists():
    shutil.copy2(official, saved)
pending.replace(official)

history = (release / '先读我.txt').read_text(encoding='utf-8-sig').replace('咪哈游_Play', '奶蛙派对_Play').replace('咪哈游', '奶蛙派对')
guide = '''奶蛙派对 V49 · 游戏改名（原名「咪哈游」）

游戏名字从「咪哈游」改成「奶蛙派对」：主页标题、窗口标题、文件夹（奶蛙派对_Play）、程序（奶蛙派对.exe / 奶蛙派对.pck）和压缩包（奶蛙派对_测试版.zip）都换成新名字。
启动方式不变：双击「开始游戏.cmd」，显卡兼容问题用「兼容模式启动.cmd」。
设置（昵称、音量、画质、上次选的角色）会从旧版自动读过来，不用重新设置。
联机时所有人都要用这个新版本，新旧版本不能互相加入。
检查：界面走查 13 项、4 台联机客户端 + 2 个陪练用打包后的版本跑完 8 回合（7 种模式全部出现、分数和角色一致）。

—— 以下为 V48 说明 ——
''' + history
(release / '先读我.txt').write_text(guide, encoding='utf-8-sig')
(release / '验证记录_v49.txt').write_text(guide, encoding='utf-8-sig')

zip_pending = W / '奶蛙派对_测试版_v49_pending.zip'
zip_final = W / '奶蛙派对_测试版.zip'
with zipfile.ZipFile(zip_pending, 'w', zipfile.ZIP_DEFLATED, compresslevel=6) as z:
    for file in sorted(release.rglob('*')):
        if file.is_file() and not file.name.endswith('.tmp'):
            z.write(file, Path(release.name) / file.relative_to(release))
with zipfile.ZipFile(zip_pending) as z:
    assert z.testzip() is None
    assert hashlib.sha256(z.read('奶蛙派对_Play/奶蛙派对.pck')).digest() == hashlib.sha256(official.read_bytes()).digest()
zip_pending.replace(zip_final)
old_zip = W / '咪哈游_测试版.zip'
if old_zip.exists():
    old_zip.unlink()  # superseded by 奶蛙派对_测试版.zip (the V48 pack itself is kept in the backup folder)

manifest = dict(version=49, pack_bytes=official.stat().st_size,
                pack_sha256=hashlib.sha256(official.read_bytes()).hexdigest(),
                zip_bytes=zip_final.stat().st_size, previous_pack_backup=str(saved.relative_to(R)))
(R / 'tests' / 'release_v49.json').write_text(json.dumps(manifest, indent=2, ensure_ascii=False), encoding='utf-8')
print(json.dumps(manifest, ensure_ascii=False))
