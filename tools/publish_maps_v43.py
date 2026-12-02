"""Publish V43 (小白客厅 TV video quieter) into 咪哈游_Play after the pending pack passed its smoke test."""
from pathlib import Path
import shutil, hashlib, zipfile, json

R = Path(__file__).resolve().parents[1]
W = R.parent.resolve()
release = (W / '咪哈游_Play').resolve()
backup = (R / 'art_source' / 'v42_release_backup').resolve()
assert release.is_relative_to(W) and backup.is_relative_to(W)

pending = release / '咪哈游_v43_pending.pck'
official = release / '咪哈游.pck'
assert pending.exists() and pending.stat().st_size > 150_000_000
backup.mkdir(exist_ok=True)
saved = backup / '咪哈游_v42.pck'
if not saved.exists():
    shutil.copy2(official, saved)
pending.replace(official)

history = (release / '先读我.txt').read_text(encoding='utf-8-sig')
guide = '''咪哈游 V43 · 电视音量降低

小白客厅电视播放视频的音量降低约 12 dB（约为原来的四分之一响度），离电视越远仍然越小声。

—— 以下为 V42 说明 ——
''' + history.split('\n', 1)[1].lstrip('\n')
(release / '先读我.txt').write_text(guide, encoding='utf-8-sig')
(release / '验证记录_v43.txt').write_text(guide, encoding='utf-8-sig')

zip_pending = W / '咪哈游_测试版_v43_pending.zip'
zip_final = W / '咪哈游_测试版.zip'
with zipfile.ZipFile(zip_pending, 'w', zipfile.ZIP_DEFLATED, compresslevel=6) as z:
    for file in sorted(release.rglob('*')):
        if file.is_file():
            z.write(file, Path(release.name) / file.relative_to(release))
with zipfile.ZipFile(zip_pending) as z:
    assert z.testzip() is None
    assert hashlib.sha256(z.read('咪哈游_Play/咪哈游.pck')).digest() == hashlib.sha256(official.read_bytes()).digest()
zip_pending.replace(zip_final)

manifest = dict(version=43, pack_bytes=official.stat().st_size,
                pack_sha256=hashlib.sha256(official.read_bytes()).hexdigest(),
                zip_bytes=zip_final.stat().st_size, previous_pack_backup=str(saved.relative_to(R)))
(R / 'tests' / 'release_v43.json').write_text(json.dumps(manifest, indent=2, ensure_ascii=False), encoding='utf-8')
print(json.dumps(manifest, ensure_ascii=False))
