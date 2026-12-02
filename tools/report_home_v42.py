"""地图重制检查V42/小白客厅对比.html: V36 vs V42 (fridge faces the room, shelf on the wall, TV plays the clip)."""
from pathlib import Path
import json, shutil, html
R = Path(__file__).resolve().parents[1]
W = R.parent
before_dir = W / '地图重制检查V36' / '新版V36'
after_dir = R / 'captures/maps_v35'
dst = W / '地图重制检查V42'
for sub in ('旧版V36', '新版V42'):
    (dst / sub).mkdir(parents=True, exist_ok=True)
key = 'xiaobai_living_room'
for f in before_dir.glob(key + '_*.png'):
    shutil.copy2(f, dst / '旧版V36' / f.name)
for f in after_dir.glob(key + '_*.png'):
    shutil.copy2(f, dst / '新版V42' / f.name)
check = json.loads((after_dir / 'check_小白客厅.json').read_text(encoding='utf-8'))[key]
physics = json.loads((after_dir / 'physics.json').read_text(encoding='utf-8'))
inter = json.loads((after_dir / 'interactions.json').read_text(encoding='utf-8'))
rides = json.loads((after_dir / 'park_rides.json').read_text(encoding='utf-8'))
fac = json.loads((after_dir / 'arcade_cafe.json').read_text(encoding='utf-8'))
tide = json.loads((after_dir / 'summit_v41.json').read_text(encoding='utf-8'))
c = check['chase']
seg = [r for r in physics['jump_segments'] if r['map'] == '小白客厅']
ok = lambda b: '<span class="ok">通过</span>' if b else '<span class="bad">未通过</span>'
rows = [('零件穿插', not check['interpenetration'], f"{len(check['interpenetration'])} 处"),
        ('地面全连通', c['single_connected_floor'] and not c['isolated'], f"{c['walkable_cells']} 格可走，孤立 {len(c['isolated'])} 处"),
        ('躲藏（木头人视线外）', c['hidden_from_guardian_pct'] >= 40, f"{c['hidden_from_guardian_pct']}%（V36 为 47.6%）"),
        ('起跑线清空', not check['start_line_blocked'], f"{len(check['start_line_blocked'])} 处遮挡"),
        ('小白客厅真实物理跳跃', bool(seg) and all(r['ok'] for r in seg), f"{sum(r['ok'] for r in seg)}/{len(seg)} 段")]
rows += [(r['label'], r['ok'], r.get('data', '')) for r in inter]
table = ''.join(f'<tr><td>{html.escape(a)}</td><td>{ok(b)}</td><td>{html.escape(str(d))}</td></tr>' for a, b, d in rows)
fig = lambda p, cap: f'<figure><img src="{p}" loading="lazy"><figcaption>{cap}</figcaption></figure>' if (dst / p).exists() else ''
new_imgs = ''.join(fig(f'新版V42/{n}', cap) for n, cap in [
    ('tv_on.png', '按茶几上的遥控器：电视播放奶蛙视频（带声音，离得越远越小声）'),
    ('fridge_fixed.png', '冰箱门朝向房间'), ('shelf_moved.png', '书架靠东墙摆放'),
    (f'{key}_overview.png', '俯视'), (f'{key}_living.png', '客厅'), (f'{key}_lane_eye.png', '木头人通道视角')])
old_imgs = ''.join(fig(f'旧版V36/{key}_{k}.png', cap) for k, cap in [('overview', 'V36 俯视：冰箱门朝墙，书架立在房间中间'), ('living', 'V36 客厅')])
total_ok = physics['failed_jumps'] == 0 and all(r['ok'] for r in inter + rides + fac + tide)
page = f'''<!doctype html><html lang="zh"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>小白客厅 V42</title>
<style>:root{{--bg:#141619;--panel:#1d2024;--text:#e7e3d8;--muted:#9a978f;--accent:#ffcf7a;--ok:#8fd19e;--bad:#e88e7a;--line:#2b2f34}}
*{{box-sizing:border-box}}body{{margin:0;background:var(--bg);color:var(--text);font:15px/1.65 "Microsoft YaHei","PingFang SC",sans-serif}}
main{{max-width:1240px;margin:0 auto;padding:32px 16px 72px}}h1{{font-size:28px;margin:0 0 4px}}h2{{font-size:22px;margin:44px 0 8px;padding-top:18px;border-top:1px solid var(--line)}}
.muted{{color:var(--muted)}}.grid{{display:grid;grid-template-columns:1fr 1fr;gap:10px}}
figure{{margin:0;background:var(--panel);border-radius:8px;overflow:hidden}}figure img{{width:100%;display:block}}figcaption{{padding:5px 12px 8px;font-size:13px;color:var(--muted)}}
table{{border-collapse:collapse;width:100%;margin:8px 0}}td,th{{border-bottom:1px solid var(--line);padding:6px 10px;text-align:left;font-size:14px;vertical-align:top}}th{{color:var(--muted);font-weight:500}}
.ok{{color:var(--ok)}}.bad{{color:var(--bad)}}@media(max-width:700px){{.grid{{grid-template-columns:1fr}}}}</style></head><body><main>
<h1>小白客厅 — V42</h1><p class="muted">冰箱方向、书架位置、电视遥控器与视频。</p>
<ul><li>冰箱：整体转 180°，冰箱门朝向房间（之前朝着墙），开门动画与碰撞跟着一起转。</li>
<li>书架：隔断书架从房间中间移到东墙空位，背靠墙摆放；客厅中间腾出通道。</li>
<li>电视：茶几上的遥控器（加了红色电源键）靠近按 E 开 / 关电视；打开后在显像管屏幕上循环播放「奶蛙画面参考.mp4」，带声音，离电视越远声音越小。各玩家看到的开关状态同步。</li></ul>
<p>全部回归：{len(physics["jump_segments"])} 段真实物理跳跃，失败 {physics["failed_jumps"]}；交互 {sum(r["ok"] for r in inter)}/{len(inter)}；游乐园设施 {sum(r["ok"] for r in rides)}/{len(rides)}；网吧/电玩城设施 {sum(r["ok"] for r in fac)}/{len(fac)}；攀登顶峰 {sum(r["ok"] for r in tide)}/{len(tide)}。{ok(total_ok)}</p>
<h2>检查</h2><table><tr><th>项目</th><th>结果</th><th>数据</th></tr>{table}</table>
<h2>新版 V42</h2><div class="grid">{new_imgs}</div>
<h2>旧版 V36</h2><div class="grid">{old_imgs}</div>
</main></body></html>'''
(dst / '小白客厅对比.html').write_text(page, encoding='utf-8')
print('REPORT_V42', total_ok)
