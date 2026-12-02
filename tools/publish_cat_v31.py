"""Publish V31 (new 耄耋 model) into 咪哈游_Play after the pending pack passed its smoke test."""
from pathlib import Path
import shutil, hashlib, zipfile, json

R = Path(__file__).resolve().parents[1]
W = R.parent.resolve()
release = (W / '咪哈游_Play').resolve()
backup = (R / 'art_source' / 'v30_release_backup').resolve()
assert release.is_relative_to(W) and backup.is_relative_to(W)

pending = release / '咪哈游_v31_pending.pck'
official = release / '咪哈游.pck'
assert pending.exists() and pending.stat().st_size > 150_000_000
backup.mkdir(exist_ok=True)
saved = backup / '咪哈游_v30.pck'
if not saved.exists():
    shutil.copy2(official, saved)
pending.replace(official)

guide = '''咪哈游 V31 · 耄耋全新模型（奶蛙 V30 新模型继续使用）

双击“开始游戏.cmd”。显卡兼容问题使用“兼容模式启动.cmd”。联机时所有玩家需使用同一版本的完整文件夹。

耄耋按“耄耋模型例子截图”与概念图重新建模：折耳贴在头顶两角，宽厚胸毛遮住上臂，加长的身体与圆拱后背，
肥厚后腿，尾巴绕到身前；脸部由概念图正面投影，身体虎斑纹按照片取色，带毛簇起伏与毛发法线。
哈气：下颌张开，露出口腔、上下犬齿和舌头。手纸强化：全身竖起短毛簇，第一人称前腿同步。
第一人称右前腿为专门制作的完整前腿，与第三人称同一毛色与骨骼；死亡碎块与残块由新模型重新生成。

修正：扇掌时前爪不再带起后脚和尾巴的皮肤；被奶蛙感染大笑时双爪收在胸前，不再向两侧张开。

检查：在自然光下检查正面、侧面、背面、四分之三；连续录制待机、走、跑、跳、扇掌、哈气、被淘汰的
第三人称与第一人称视频；扇掌、被感染大笑、哈气的肩肘腹穿模特写；第一/第三人称前腿对照。
检查画面和视频在项目目录“耄耋模型检查/V31新模型”。导出包已通过加载检查（含强化毛簇与第一人称前腿）。
'''
(release / '先读我.txt').write_text(guide, encoding='utf-8-sig')
(release / '验证记录_v31.txt').write_text(guide, encoding='utf-8-sig')

zip_pending = W / '咪哈游_测试版_v31_pending.zip'
zip_final = W / '咪哈游_测试版.zip'
with zipfile.ZipFile(zip_pending, 'w', zipfile.ZIP_DEFLATED, compresslevel=6) as z:
    for file in sorted(release.rglob('*')):
        if file.is_file():
            z.write(file, Path(release.name) / file.relative_to(release))
with zipfile.ZipFile(zip_pending) as z:
    assert z.testzip() is None
    assert hashlib.sha256(z.read('咪哈游_Play/咪哈游.pck')).digest() == hashlib.sha256(official.read_bytes()).digest()
zip_pending.replace(zip_final)

manifest = dict(version=31, pack_bytes=official.stat().st_size,
                pack_sha256=hashlib.sha256(official.read_bytes()).hexdigest(),
                zip_bytes=zip_final.stat().st_size, previous_pack_backup=str(saved.relative_to(R)))
(R / 'tests' / 'release_v31.json').write_text(json.dumps(manifest, indent=2, ensure_ascii=False), encoding='utf-8')
print(json.dumps(manifest, ensure_ascii=False))
