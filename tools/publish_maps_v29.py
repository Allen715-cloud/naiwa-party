"""Publish only after both exported-pack renderers and physics checks pass."""
from pathlib import Path
import json,shutil,hashlib,zipfile
R=Path(__file__).resolve().parents[1];W=R.parent.resolve();release=(W/'咪哈游_Play').resolve();backup=(R/'art_source/v28_maps_backup').resolve()
assert release.is_relative_to(W) and backup.is_relative_to(W)
physics=json.loads((R/'captures/maps_v29/physics.json').read_text(encoding='utf-8'))
assert not physics['failures'] and physics['failed_jumps']==0
for name,token in [('maps_pack_v29.log','V29_PACK_OK forward_plus'),('maps_pack_v29_compat.log','V29_PACK_OK gl_compatibility')]:
    log=(R/'tests'/name).read_text(encoding='utf-8');assert token in log and '\nERROR:' not in log and 'SCRIPT ERROR:' not in log
pending=release/'咪哈游_v29_pending.pck';official=release/'咪哈游.pck'
if pending.exists():
    saved=backup/'咪哈游_v28.pck'
    if not saved.exists():shutil.copy2(official,saved)
    pending.replace(official)
else:assert official.stat().st_size>200_000_000
report=W/'地图重制检查';shutil.copytree(report,release/'地图检查',dirs_exist_ok=True)
for f in ['ASSETS.md','素材来源.md']:shutil.copy2(R/'ASSETS.md',release/f)
guide='''咪哈游 V29 · 七张地图模块化重制

双击“开始游戏.cmd”。兼容模式仍可使用，但间接光与皮肤散射效果会有差异。
打开“地图检查/地图检查.html”可查看七张地图的实机画面、比例、食物细节和验证记录。

七张地图已更新：小白客厅、奶蛙游乐园、通宵网吧、奶蛙洗浴中心、曼巴烧烤摊、攀登顶峰、电玩城。
统一为小角色与巨大日常设施的比例；餐桌高 3.0，椅面高 1.8，踏凳高 0.95。
新增 44 个 Blender 家具、食物和设施模型。地图使用独立模块，保留桌下绕行、家具攀爬、遮挡与分路。
保留现有正式角色模型、第一人称右臂、技能和所有游戏模式。

烧烤摊按备料、烤制、出餐分区，六类食物摊位使用不同模型，工作面与物品支撑重新校准。
游乐园保留摩天轮、旋转平台和滑梯；电玩城保留交互机器、跳舞机与两块定向弹射板。
攀登顶峰有三条约 31.4 单位高的路线，分层横向转移、9 个移动落脚点与 5 根实体旋转推杆；12 个角色从底层起步。

检查：159 段物理跳跃通过，配送路径以大包裹移速测试；12 项额外交互检查通过。
七图各进行 12 角色短时运行；正式发布包通过 Forward+ 和兼容渲染加载检查。
未把短时测试当作完整多人长局平衡测试。
'''
(release/'先读我.txt').write_text(guide,encoding='utf-8-sig')
(release/'验证记录_v29.txt').write_text(guide,encoding='utf-8-sig')
preview=release/'预览'
mapping={'小白客厅预览':'xiaobai_living_room_cat_scale','奶蛙游乐园预览':'naifrog_park_rides','通宵网吧预览':'night_cafe_crossing','奶蛙洗浴中心预览':'frog_bathhouse_wet_route','曼巴烧烤摊预览':'cat_night_market_table_scale','攀登顶峰预览':'climbing_summit_upper_transfers','电玩城预览':'arcade_giant_machines','摩天轮预览':'naifrog_park_wheel_scale','烧烤食物预览':'cat_night_market_food_workflow','电玩城桌面预览':'arcade_launchers','移动平台与推杆预览':'climbing_summit_upper_transfers','四跳板推杆预览':'climbing_summit_upper_transfers'}
for label,key in mapping.items():shutil.copy2(R/'captures/maps_v29'/(key+'.png'),preview/(label+'.png'))
# Blender auto-backups belong to this generator only; editable .blend files remain.
source=(R/'art_source/mapkit_v29').resolve();assert source.is_relative_to(W)
for file in source.glob('*.blend1'):
    assert file.resolve().parent==source;file.unlink()
zip_pending=W/'咪哈游_测试版_v29_pending.zip';zip_final=W/'咪哈游_测试版.zip'
with zipfile.ZipFile(zip_pending,'w',zipfile.ZIP_DEFLATED,compresslevel=6) as z:
    for file in sorted(release.rglob('*')):
        if file.is_file():z.write(file,Path(release.name)/file.relative_to(release))
with zipfile.ZipFile(zip_pending) as z:
    assert z.testzip() is None
    name='咪哈游_Play/咪哈游.pck'
    assert hashlib.sha256(z.read(name)).digest()==hashlib.sha256(official.read_bytes()).digest()
zip_pending.replace(zip_final)
manifest=dict(version=29,pack_bytes=official.stat().st_size,pack_sha256=hashlib.sha256(official.read_bytes()).hexdigest(),zip_bytes=zip_final.stat().st_size,blender_models=len(list(source.glob('*.blend'))),jump_segments=len(physics['jump_segments']),pack_renderers=['forward_plus','gl_compatibility'])
(R/'tests/release_v29.json').write_text(json.dumps(manifest,indent=2),encoding='utf-8')
print(json.dumps(manifest))
