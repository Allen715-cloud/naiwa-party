"""地图重制检查V40/攀登顶峰对比.html: V39 (island fortress) vs V40 (奶蛙峰 spiral course)."""
from pathlib import Path
import json, shutil, html
R = Path(__file__).resolve().parents[1]
W = R.parent
before_dir = W / '地图重制检查V39' / '新版V39'
after_dir = R / 'captures/maps_v35'
dst = W / '地图重制检查V40'
for sub in ('旧版V39', '新版V40'):
    (dst / sub).mkdir(parents=True, exist_ok=True)
key = 'climbing_summit'
for f in before_dir.glob(key + '_*.png'):
    shutil.copy2(f, dst / '旧版V39' / f.name)
for f in after_dir.glob(key + '_*.png'):
    shutil.copy2(f, dst / '新版V40' / f.name)
check = json.loads((after_dir / 'check_攀登顶峰.json').read_text(encoding='utf-8'))[key]
physics = json.loads((after_dir / 'physics.json').read_text(encoding='utf-8'))
tide = json.loads((after_dir / 'summit_v40.json').read_text(encoding='utf-8'))
inter = json.loads((after_dir / 'interactions.json').read_text(encoding='utf-8'))
rides = json.loads((after_dir / 'park_rides.json').read_text(encoding='utf-8'))
fac = json.loads((after_dir / 'arcade_cafe.json').read_text(encoding='utf-8'))
s = check['summit']
seg = [r for r in physics['jump_segments'] if r['map'] == '攀登顶峰']
ZH = {'12 tide spawns on clear beach': '12 个出生点都在空旷沙滩上', 'ladder climbs the 4.0 tower': '梯子能爬上 4.0 高的石台', 'two spinning discs and one swinging bridge': '两个旋转圆盘、一座秋千桥', 'spinning disc carries a rider': '旋转圆盘带着人转', 'swinging bridge carries a rider': '秋千桥载人来回摆', 'station 15 floods at the end (only station 16 and the summit are safe)': '最后阶段第 15 站被淹（只有第 16 站和顶峰安全）',
      'summit stays above the highest tide': '顶峰高于最高水位', 'tier 5 floods at the end (only the summit is safe)': '最后阶段第 5 层被淹（只有顶峰安全）',
      'swim rings float up with the tide': '游泳圈随潮水浮起', 'tide surface covers the sea': '潮水水面覆盖整片海',
      'a player left on the beach drowns': '留在沙滩的玩家会被淹', 'a player on the summit survives the final tide': '顶峰上的玩家撑过最终水位'}
ok = lambda b: '<span class="ok">通过</span>' if b else '<span class="bad">未通过</span>'
names = ['环山赛道']
rows = [('零件穿插', not check['interpenetration'], f"{len(check['interpenetration'])} 处"),
        ('路线每一步有支撑', not s['unsupported_steps'], f"{len(s['unsupported_steps'])} 处悬空"),
        ('路线每一步头顶有空间', not s['headroom_failures'], f"{len(s['headroom_failures'])} 处"),
        ('整条赛道真实物理跳跃（逐段跳）', bool(seg) and all(r['ok'] for r in seg), f"{sum(r['ok'] for r in seg)}/{len(seg)} 段")]
for i, r in enumerate(s['tide_routes']):
    rows.append((f'路线 {names[i] if i < len(names) else i}', r['top'] >= 36.0, f"{r['steps']} 步，从 {r['start']} 到 {r['top']}"))
rows.append(('机关', s['traps']['sweepers'] == 5, f"红色旋转横杆 {s['traps']['sweepers']} 根，移动平台 {s['traps']['moving_platforms']} 个，会下沉的木板 {s['traps']['sinking']} 块，浮起的游泳圈 {s['traps']['floating']} 个"))
rows += [(ZH.get(r['label'], r['label']), r['ok'], r['data']) for r in tide]
table = ''.join(f'<tr><td>{html.escape(a)}</td><td>{ok(b)}</td><td>{html.escape(str(d))}</td></tr>' for a, b, d in rows)
stages = [('开局', '-0.3', '沙滩干燥'), ('12 秒', '3.4', '沙滩和第 0 站被淹'), ('29 秒', '9.2', '第 1–3 站被淹，要到第 4 站（10.2）'), ('48 秒', '14.2', '第 5 站被淹，要到第 6 站（14.0）以上'),
          ('71 秒', '21.6', '第 9 站被淹，要到第 10 站（19.6）以上'), ('96 秒', '27.5', '第 12 站被淹，要到第 13 站（27.0）以上'), ('120 秒', '33.2', '第 15 站被淹，只剩第 16 站和顶峰（36）')]
stage_rows = ''.join(f'<tr><td>{a}</td><td>{b}</td><td>{c}</td></tr>' for a, b, c in stages)
shots_old = [('overview', 'V39 俯视'), ('beach', 'V39 沙滩'), ('fortress', 'V39 要塞')]
shots_new = [('overview', '俯视：泻湖里的奶蛙峰与环山赛道'), ('lane_eye', '起点视角'), ('beach', '从沙滩看奶蛙峰'), ('first_turn', '第一圈：石柱、横杆坡道'),
             ('ladder_spinner', '梯子石台与旋转圆盘'), ('high_course', '第二圈：浮石、双横杆坡道、下沉木板'), ('summit_top', '顶峰：奶蛙雕像')]
fig = lambda p, c: f'<figure><img src="{p}" loading="lazy"><figcaption>{c}</figcaption></figure>' if (dst / p).exists() else ''
old_imgs = ''.join(fig(f'旧版V39/{key}_{k}.png', c) for k, c in shots_old)
new_imgs = ''.join(fig(f'新版V40/{key}_{k}.png', c) for k, c in shots_new)
total_ok = physics['failed_jumps'] == 0 and all(r['ok'] for r in inter + rides + fac + tide)
page = f'''<!doctype html><html lang="zh"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>攀登顶峰 V40</title>
<style>:root{{--bg:#141619;--panel:#1d2024;--text:#e7e3d8;--muted:#9a978f;--accent:#ffcf7a;--ok:#8fd19e;--bad:#e88e7a;--line:#2b2f34}}
*{{box-sizing:border-box}}body{{margin:0;background:var(--bg);color:var(--text);font:15px/1.65 "Microsoft YaHei","PingFang SC",sans-serif}}
main{{max-width:1240px;margin:0 auto;padding:32px 16px 72px}}h1{{font-size:28px;margin:0 0 4px}}h2{{font-size:22px;margin:44px 0 8px;padding-top:18px;border-top:1px solid var(--line)}}
h3{{font-size:15px;color:var(--accent);margin:22px 0 8px;font-weight:600}}.muted{{color:var(--muted)}}.grid{{display:grid;grid-template-columns:1fr 1fr;gap:10px}}
figure{{margin:0;background:var(--panel);border-radius:8px;overflow:hidden}}figure img{{width:100%;display:block}}figcaption{{padding:5px 12px 8px;font-size:13px;color:var(--muted)}}
table{{border-collapse:collapse;width:100%;margin:8px 0}}td,th{{border-bottom:1px solid var(--line);padding:6px 10px;text-align:left;font-size:14px;vertical-align:top}}th{{color:var(--muted);font-weight:500}}
.ok{{color:var(--ok)}}.bad{{color:var(--bad)}}@media(max-width:700px){{.grid{{grid-template-columns:1fr}}}}</style></head><body><main>
<h1>攀登顶峰 — V40 奶蛙峰</h1><p class="muted">参考图只借用布局和陷阱思路，外观和路线重新设计：泻湖中央一座陡峭的岩石山峰，山顶坐着玉色奶蛙雕像，一条长赛道绕山两圈直到山顶。</p>
<ul><li>山体侧面太陡，站不住，只能走赛道。赛道有 17 个木平台（站点），站点之间是 16 段各不相同的机关：上下浮动的岩柱、有横杆的坡道、左右来回的木筏、梯子石台、旋转圆盘（带红色圆顶）、高脚圆台加横杆、会下沉的木板、圆顶坡道、第二个旋转圆盘、秋千桥、木箱台阶、带横杆的独木桥、上下浮动的浮石、双横杆坡道、第二段下沉木板、第二个梯子石台，最后踩木箱登顶。</li>
<li>流程比 V39 长得多：从沙滩到山顶约 158 个路线点（V39 每条路线约 45 个）。</li>
<li>潮水按赛道高度重新调整，每个阶段淹掉落后的站点：</li></ul><table><tr><th>时间</th><th>水位</th><th>效果</th></tr>{stage_rows}</table>
<p>全部回归：{len(physics["jump_segments"])} 段真实物理跳跃，失败 {physics["failed_jumps"]}；交互 {sum(r["ok"] for r in inter)}/{len(inter)}；游乐园设施 {sum(r["ok"] for r in rides)}/{len(rides)}；网吧/电玩城设施 {sum(r["ok"] for r in fac)}/{len(fac)}；涨潮检查 {sum(r["ok"] for r in tide)}/{len(tide)}。{ok(total_ok)}</p>
<h2>检查</h2><table><tr><th>项目</th><th>结果</th><th>数据</th></tr>{table}</table>
<h2>新版 V40</h2><div class="grid">{new_imgs}</div>
<h2>旧版 V39（海岛要塞）</h2><div class="grid">{old_imgs}</div>
</main></body></html>'''
(dst / '攀登顶峰对比.html').write_text(page, encoding='utf-8')
print('REPORT_V40', dst / '攀登顶峰对比.html')
