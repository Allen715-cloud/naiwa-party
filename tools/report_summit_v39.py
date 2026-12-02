"""地图重制检查V39/攀登顶峰对比.html: V38 (indoor scaffold hall) vs V39 (island fortress)."""
from pathlib import Path
import json, shutil, html
R = Path(__file__).resolve().parents[1]
W = R.parent
before_dir = W / '地图重制检查V35' / '新版V35'
after_dir = R / 'captures/maps_v35'
dst = W / '地图重制检查V39'
for sub in ('旧版V38', '新版V39'):
    (dst / sub).mkdir(parents=True, exist_ok=True)
key = 'climbing_summit'
for f in before_dir.glob(key + '_*.png'):
    shutil.copy2(f, dst / '旧版V38' / f.name)
for f in after_dir.glob(key + '_*.png'):
    shutil.copy2(f, dst / '新版V39' / f.name)
check = json.loads((after_dir / 'check_攀登顶峰.json').read_text(encoding='utf-8'))[key]
physics = json.loads((after_dir / 'physics.json').read_text(encoding='utf-8'))
tide = json.loads((after_dir / 'summit_v39.json').read_text(encoding='utf-8'))
inter = json.loads((after_dir / 'interactions.json').read_text(encoding='utf-8'))
rides = json.loads((after_dir / 'park_rides.json').read_text(encoding='utf-8'))
fac = json.loads((after_dir / 'arcade_cafe.json').read_text(encoding='utf-8'))
s = check['summit']
seg = [r for r in physics['jump_segments'] if r['map'] == '攀登顶峰']
ZH = {'12 tide spawns on clear beach': '12 个出生点都在空旷沙滩上', 'ladder climbs one tier (5.4)': '梯子能爬上一层（5.4）',
      'summit stays above the highest tide': '顶峰高于最高水位', 'tier 5 floods at the end (only the summit is safe)': '最后阶段第 5 层被淹（只有顶峰安全）',
      'swim rings float up with the tide': '游泳圈随潮水浮起', 'tide surface covers the sea': '潮水水面覆盖整片海',
      'a player left on the beach drowns': '留在沙滩的玩家会被淹', 'a player on the summit survives the final tide': '顶峰上的玩家撑过最终水位'}
ok = lambda b: '<span class="ok">通过</span>' if b else '<span class="bad">未通过</span>'
names = ['A 中路（坡道）', 'B 西路（八角平台）', 'C 东路（海中石柱）']
rows = [('零件穿插', not check['interpenetration'], f"{len(check['interpenetration'])} 处"),
        ('路线每一步有支撑', not s['unsupported_steps'], f"{len(s['unsupported_steps'])} 处悬空"),
        ('路线每一步头顶有空间', not s['headroom_failures'], f"{len(s['headroom_failures'])} 处"),
        ('三条路线真实物理跳跃（含爬梯、坡道、石柱、八角台）', bool(seg) and all(r['ok'] for r in seg), f"{sum(r['ok'] for r in seg)}/{len(seg)} 段")]
for i, r in enumerate(s['tide_routes']):
    rows.append((f'路线 {names[i] if i < 3 else i}', r['top'] >= 32.4, f"{r['steps']} 步，从 {r['start']} 到 {r['top']}"))
rows.append(('机关', s['traps']['sweepers'] == 6, f"红色旋转横杆 {s['traps']['sweepers']} 根，移动平台 {s['traps']['moving_platforms']} 个，浮起的游泳圈 {s['traps']['floating']} 个"))
rows += [(ZH.get(r['label'], r['label']), r['ok'], r['data']) for r in tide]
table = ''.join(f'<tr><td>{html.escape(a)}</td><td>{ok(b)}</td><td>{html.escape(str(d))}</td></tr>' for a, b, d in rows)
stages = [('开局', '-0.3', '沙滩干燥'), ('12 秒', '3.2', '沙滩、堤道被淹'), ('29 秒', '8.6', '第 1 层（5.4）被淹'), ('48 秒', '14.0', '第 2 层（10.8）被淹'),
          ('71 秒', '19.4', '第 3 层（16.2）被淹'), ('96 秒', '24.8', '第 4 层（21.6）被淹'), ('120 秒', '30.2', '第 5 层（27.0）被淹，只剩顶峰（32.4）')]
stage_rows = ''.join(f'<tr><td>{a}</td><td>{b}</td><td>{c}</td></tr>' for a, b, c in stages)
shots_old = [('overview', '旧版俯视'), ('start_scale', '旧版起点'), ('upper_transfers', '旧版上层'), ('route_b_beams', '旧版横梁路线')]
shots_new = [('overview', '俯视：海岛、沙滩、六层要塞'), ('lane_eye', '起点视角'), ('beach', '沙滩堤道：棕榈、遮阳伞、红色圆顶'), ('fortress', '要塞：之字坡道、梯子、红色横杆'),
             ('lagoon_west', '西路：泻湖上的八角平台与旋转横杆'), ('pillars', '东路：海中石柱（两根会上下浮动）'), ('summit_top', '顶峰：旗子、蘑菇伞平台、木箱台阶')]
fig = lambda p, c: f'<figure><img src="{p}" loading="lazy"><figcaption>{c}</figcaption></figure>' if (dst / p).exists() else ''
old_imgs = ''.join(fig(f'旧版V38/{key}_{k}.png', c) for k, c in shots_old)
new_imgs = ''.join(fig(f'新版V39/{key}_{k}.png', c) for k, c in shots_new)
total_ok = physics['failed_jumps'] == 0 and all(r['ok'] for r in inter + rides + fac + tide)
page = f'''<!doctype html><html lang="zh"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>攀登顶峰 V39</title>
<style>:root{{--bg:#141619;--panel:#1d2024;--text:#e7e3d8;--muted:#9a978f;--accent:#ffcf7a;--ok:#8fd19e;--bad:#e88e7a;--line:#2b2f34}}
*{{box-sizing:border-box}}body{{margin:0;background:var(--bg);color:var(--text);font:15px/1.65 "Microsoft YaHei","PingFang SC",sans-serif}}
main{{max-width:1240px;margin:0 auto;padding:32px 16px 72px}}h1{{font-size:28px;margin:0 0 4px}}h2{{font-size:22px;margin:44px 0 8px;padding-top:18px;border-top:1px solid var(--line)}}
h3{{font-size:15px;color:var(--accent);margin:22px 0 8px;font-weight:600}}.muted{{color:var(--muted)}}.grid{{display:grid;grid-template-columns:1fr 1fr;gap:10px}}
figure{{margin:0;background:var(--panel);border-radius:8px;overflow:hidden}}figure img{{width:100%;display:block}}figcaption{{padding:5px 12px 8px;font-size:13px;color:var(--muted)}}
table{{border-collapse:collapse;width:100%;margin:8px 0}}td,th{{border-bottom:1px solid var(--line);padding:6px 10px;text-align:left;font-size:14px;vertical-align:top}}th{{color:var(--muted);font-weight:500}}
.ok{{color:var(--ok)}}.bad{{color:var(--bad)}}@media(max-width:700px){{.grid{{grid-template-columns:1fr}}}}</style></head><body><main>
<h1>攀登顶峰 — V39 海岛要塞</h1><p class="muted">按参考截图重做：浅海泻湖中的沙岩要塞，从沙滩出发，沿三条路线向上爬，躲开旋转横杆，赶在潮水之前登顶。</p>
<ul><li>地图 64×80：南边是沙滩和堤道（棕榈树、遮阳伞、红色圆顶障碍、矮砖墙），北边是六层要塞，每层高 5.4，顶峰 32.4。</li>
<li>三条路线：中路走之字形坡道，然后爬梯子，最后踩木箱塔上顶；西路在泻湖上的八角平台之间跳，其中两个平台上有旋转横杆；东路跳海中石柱，其中两根会上下浮动。三条路线都靠梯子和木箱台阶继续往上，在第 4 层汇合。</li>
<li>新增可爬的梯子：靠近梯子，按任意方向键就会往上爬，松手会慢慢滑下。</li>
<li>6 根红色旋转横杆守在坡道和平台上，会把人扫下去。泻湖里有 4 个游泳圈，会随潮水浮起来，可以当救命筏。</li>
<li>户外晴天：天空、海面、远处的小岛；掉进泻湖不会马上死（水浅，可以从沙滩边的台阶爬回去），但潮水涨上来就会被淹。</li>
<li>潮水按新地形重新调整，每个阶段刚好淹掉一层：</li></ul>
<table><tr><th>时间</th><th>水位</th><th>效果</th></tr>{stage_rows}</table>
<p>全部回归：{len(physics["jump_segments"])} 段真实物理跳跃，失败 {physics["failed_jumps"]}；交互 {sum(r["ok"] for r in inter)}/{len(inter)}；游乐园设施 {sum(r["ok"] for r in rides)}/{len(rides)}；网吧/电玩城设施 {sum(r["ok"] for r in fac)}/{len(fac)}；涨潮检查 {sum(r["ok"] for r in tide)}/{len(tide)}。{ok(total_ok)}</p>
<h2>检查</h2><table><tr><th>项目</th><th>结果</th><th>数据</th></tr>{table}</table>
<h2>新版 V39</h2><div class="grid">{new_imgs}</div>
<h2>旧版 V38（室内脚手架大厅）</h2><div class="grid">{old_imgs}</div>
</main></body></html>'''
(dst / '攀登顶峰对比.html').write_text(page, encoding='utf-8')
print('REPORT_V39', dst / '攀登顶峰对比.html')
