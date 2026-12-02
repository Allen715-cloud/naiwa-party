"""地图重制检查V41/攀登顶峰对比.html: V40 vs V41 (taller 奶蛙峰, faster traps, new traps, no domes)."""
from pathlib import Path
import json, shutil, html
R = Path(__file__).resolve().parents[1]
W = R.parent
before_dir = W / '地图重制检查V40' / '新版V40'
after_dir = R / 'captures/maps_v35'
dst = W / '地图重制检查V41'
for sub in ('旧版V40', '新版V41'):
    (dst / sub).mkdir(parents=True, exist_ok=True)
key = 'climbing_summit'
for f in before_dir.glob(key + '_*.png'):
    shutil.copy2(f, dst / '旧版V40' / f.name)
for f in after_dir.glob(key + '_*.png'):
    shutil.copy2(f, dst / '新版V41' / f.name)
check = json.loads((after_dir / 'check_攀登顶峰.json').read_text(encoding='utf-8'))[key]
physics = json.loads((after_dir / 'physics.json').read_text(encoding='utf-8'))
tide = json.loads((after_dir / 'summit_v41.json').read_text(encoding='utf-8'))
inter = json.loads((after_dir / 'interactions.json').read_text(encoding='utf-8'))
rides = json.loads((after_dir / 'park_rides.json').read_text(encoding='utf-8'))
fac = json.loads((after_dir / 'arcade_cafe.json').read_text(encoding='utf-8'))
s = check['summit']
seg = [r for r in physics['jump_segments'] if r['map'] == '攀登顶峰']
ZH = {'12 tide spawns on clear beach': '12 个出生点都在空旷沙滩上', 'ladder climbs the 4.0 tower': '梯子能爬上 4.0 高的石台', 'two spinning discs and one swinging bridge': '两个旋转圆盘、一座秋千桥', 'spinning disc carries a rider': '旋转圆盘带着人转', 'swinging bridge carries a rider': '秋千桥载人来回摆', 'station 23 floods at the end (only station 24 and the summit are safe)': '最后阶段第 23 站被淹（只有第 24 站和顶峰安全）', 'swinging log ram knocks a player off the bridge': '摆锤原木把人撞开', 'wind fan gust pushes a player': '大风扇阵风把人吹走', 'conveyor carries a standing player back down': '传送带把站着不动的人带回坡底', 'neon tiles blink solid / gone': '霓虹砖块会消失再出现',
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
    rows.append((f'路线 {names[i] if i < len(names) else i}', r['top'] >= 48.6, f"{r['steps']} 步，从 {r['start']} 到 {r['top']}"))
rows.append(('机关', s['traps']['sweepers'] == 5, f"红色旋转横杆 {s['traps']['sweepers']} 根（更快），移动平台 {s['traps']['moving_platforms']} 个（更快），会下沉的木板 {s['traps']['sinking']} 块，浮起的游泳圈 {s['traps']['floating']} 个；另有摆锤原木 3 个、风扇 2 台、传送带 2 段、消失砖块 3 块"))
rows += [(ZH.get(r['label'], r['label']), r['ok'], r['data']) for r in tide]
table = ''.join(f'<tr><td>{html.escape(a)}</td><td>{ok(b)}</td><td>{html.escape(str(d))}</td></tr>' for a, b, d in rows)
stages = [('开局', '-0.3', '沙滩干燥'), ('16 秒', '3.35', '沙滩和第 0 站被淹'), ('38 秒', '8.75', '第 3 站被淹，要到第 4 站（10.0）'), ('64 秒', '17.55', '第 7 站被淹，要到第 8 站（15.8）以上'),
          ('94 秒', '24.55', '第 12 站被淹，要到第 13 站（25.4）以上'), ('128 秒', '37.35', '第 17 站被淹，要到第 18 站（35.6）以上'), ('160 秒', '45.95', '第 23 站被淹，只剩第 24 站和顶峰（48.6）')]
stage_rows = ''.join(f'<tr><td>{a}</td><td>{b}</td><td>{c}</td></tr>' for a, b, c in stages)
shots_old = [('overview', 'V40 俯视'), ('beach', 'V40 从沙滩看'), ('high_course', 'V40 第二圈')]
shots_new = [('overview', '俯视：三圈赛道，山更高'), ('lane_eye', '起点视角'), ('beach', '从沙滩看奶蛙峰'), ('first_turn', '第一圈'),
             ('lap2', '第二圈：传送带、秋千桥、消失砖块、风扇独木桥'), ('lap3', '第三圈：摆锤桥、木筏、传送带'), ('summit_top', '顶峰（48.6）')]
fig = lambda p, c: f'<figure><img src="{p}" loading="lazy"><figcaption>{c}</figcaption></figure>' if (dst / p).exists() else ''
old_imgs = ''.join(fig(f'旧版V40/{key}_{k}.png', c) for k, c in shots_old)
new_imgs = ''.join(fig(f'新版V41/{key}_{k}.png', c) for k, c in shots_new)
total_ok = physics['failed_jumps'] == 0 and all(r['ok'] for r in inter + rides + fac + tide)
page = f'''<!doctype html><html lang="zh"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>攀登顶峰 V41</title>
<style>:root{{--bg:#141619;--panel:#1d2024;--text:#e7e3d8;--muted:#9a978f;--accent:#ffcf7a;--ok:#8fd19e;--bad:#e88e7a;--line:#2b2f34}}
*{{box-sizing:border-box}}body{{margin:0;background:var(--bg);color:var(--text);font:15px/1.65 "Microsoft YaHei","PingFang SC",sans-serif}}
main{{max-width:1240px;margin:0 auto;padding:32px 16px 72px}}h1{{font-size:28px;margin:0 0 4px}}h2{{font-size:22px;margin:44px 0 8px;padding-top:18px;border-top:1px solid var(--line)}}
h3{{font-size:15px;color:var(--accent);margin:22px 0 8px;font-weight:600}}.muted{{color:var(--muted)}}.grid{{display:grid;grid-template-columns:1fr 1fr;gap:10px}}
figure{{margin:0;background:var(--panel);border-radius:8px;overflow:hidden}}figure img{{width:100%;display:block}}figcaption{{padding:5px 12px 8px;font-size:13px;color:var(--muted)}}
table{{border-collapse:collapse;width:100%;margin:8px 0}}td,th{{border-bottom:1px solid var(--line);padding:6px 10px;text-align:left;font-size:14px;vertical-align:top}}th{{color:var(--muted);font-weight:500}}
.ok{{color:var(--ok)}}.bad{{color:var(--bad)}}@media(max-width:700px){{.grid{{grid-template-columns:1fr}}}}</style></head><body><main>
<h1>攀登顶峰 — V41 奶蛙峰（加高版）</h1><p class="muted">在 V40 的基础上：删掉所有红色圆顶，山加高到 48.6，赛道从两圈变成三圈，机关提速，新增四种陷阱。</p>
<ul><li>删除：沙滩、坡道、旋转圆盘上的红色圆顶全部去掉。</li>
<li>加高：山顶从 36 升到 48.6；赛道 25 个站点、24 段机关（V40 是 17 个站点、16 段），路线点从 158 个增加到约 257 个。第二、三圈的木平台改成用斜撑挂在山壁上。</li>
<li>提速：旋转横杆约 1.6 倍（2.6–3.0 弧度/秒），来回木筏周期 3.4–4.4 秒缩短到 2.2–2.5 秒、摆幅加大，浮动岩柱和浮石周期缩短到约 1.8–2.1 秒、浮动更大，旋转圆盘约 1.6 倍，秋千桥周期 4.2 秒缩短到 3.0 秒。</li>
<li>新陷阱：<b>摆锤原木桥</b>（粗原木横着摆过桥面，把人撞下去）、<b>反向传送带坡道</b>（站着不动会被带回坡底）、<b>消失霓虹砖</b>（亮 2.3 秒后闪烁、消失，再出现）、<b>风扇独木桥</b>（山壁一侧的大风扇阵风把人吹向海面）。</li>
<li>赛道变长，涨潮回合从 120 秒延长到 160 秒；潮水按新高度重新分段：</li></ul><table><tr><th>时间</th><th>水位</th><th>效果</th></tr>{stage_rows}</table>
<p>全部回归：{len(physics["jump_segments"])} 段真实物理跳跃，失败 {physics["failed_jumps"]}；交互 {sum(r["ok"] for r in inter)}/{len(inter)}；游乐园设施 {sum(r["ok"] for r in rides)}/{len(rides)}；网吧/电玩城设施 {sum(r["ok"] for r in fac)}/{len(fac)}；涨潮检查 {sum(r["ok"] for r in tide)}/{len(tide)}。{ok(total_ok)}</p>
<h2>检查</h2><table><tr><th>项目</th><th>结果</th><th>数据</th></tr>{table}</table>
<h2>新版 V41</h2><div class="grid">{new_imgs}</div>
<h2>旧版 V40</h2><div class="grid">{old_imgs}</div>
</main></body></html>'''
(dst / '攀登顶峰对比.html').write_text(page, encoding='utf-8')
print('REPORT_V41', dst / '攀登顶峰对比.html')
