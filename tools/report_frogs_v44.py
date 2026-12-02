"""地图重制检查V44/奶蛙雕像与青蛙头对比.html: frog heads removed outside the park, laughing 奶蛙 statues, one bath screen removed."""
from pathlib import Path
import json, shutil, html, os
R = Path(__file__).resolve().parents[1]
W = R.parent
after_dir = R / 'captures/maps_v35'
tmp = Path(os.environ['TEMP'])
dst = W / '地图重制检查V44'
for sub in ('旧版', '新版V44'):
    (dst / sub).mkdir(parents=True, exist_ok=True)
old = [(W / '地图重制检查V37/新版V37/frog_bathhouse_pool_scale.png', 'V43 洗浴中心：绿色青蛙喷泉'),
       (W / '地图重制检查V41/新版V41/climbing_summit_summit_top.png', 'V43 攀登顶峰：绿色青蛙雕像'),
       (W / '地图重制检查V37/新版V37/frog_bathhouse_overview.png', 'V43 洗浴中心俯视')]
new = [(tmp / 'v44_bath_statue.png', '洗浴中心：大笑的奶蛙喷泉，水从嘴里喷出'),
       (tmp / 'v44_summit_statue.png', '攀登顶峰：山顶的大笑奶蛙雕像'),
       (tmp / 'v44_bath_gap.png', '洗浴中心：两个浴池中间的屏风已删除'),
       (tmp / 'v44_bath_reception.png', '洗浴中心前台：去掉青蛙头'),
       (after_dir / 'frog_bathhouse_overview.png', '洗浴中心俯视'),
       (after_dir / 'night_cafe_counter.png', '网吧收银台：去掉青蛙头'),
       (after_dir / 'arcade_claw_wall.png', '电玩城娃娃机：去掉青蛙头'),
       (after_dir / 'climbing_summit_overview.png', '攀登顶峰俯视')]
def copy(items, sub):
    out = []
    for src, cap in items:
        if src.exists():
            shutil.copy2(src, dst / sub / src.name); out.append((f'{sub}/{src.name}', cap))
    return out
old, new = copy(old, '旧版'), copy(new, '新版V44')
physics = json.loads((after_dir / 'physics.json').read_text(encoding='utf-8'))
inter = json.loads((after_dir / 'interactions.json').read_text(encoding='utf-8'))
rides = json.loads((after_dir / 'park_rides.json').read_text(encoding='utf-8'))
fac = json.loads((after_dir / 'arcade_cafe.json').read_text(encoding='utf-8'))
tide = json.loads((after_dir / 'summit_v41.json').read_text(encoding='utf-8'))
ok = lambda b: '<span class="ok">通过</span>' if b else '<span class="bad">未通过</span>'
rows = []
for name, key in [('奶蛙洗浴中心', 'frog_bathhouse'), ('攀登顶峰', 'climbing_summit'), ('通宵网吧', 'night_cafe'), ('电玩城', 'arcade')]:
    c = json.loads((after_dir / f'check_{name}.json').read_text(encoding='utf-8'))[key]
    ch = c.get('chase', {})
    good = not c['interpenetration'] and not c.get('start_line_blocked') and not ch.get('isolated')
    rows.append((name, good, f"零件穿插 {len(c['interpenetration'])}，孤立 {len(ch.get('isolated', []))}，起跑线遮挡 {len(c.get('start_line_blocked', []))}" + (f"，木头人视线外 {ch['hidden_from_guardian_pct']}%" if 'hidden_from_guardian_pct' in ch else '')))
table = ''.join(f'<tr><td>{html.escape(a)}</td><td>{ok(b)}</td><td>{html.escape(d)}</td></tr>' for a, b, d in rows)
fig = lambda p, cap: f'<figure><img src="{p}" loading="lazy"><figcaption>{cap}</figcaption></figure>'
total_ok = physics['failed_jumps'] == 0 and all(r['ok'] for r in inter + rides + fac + tide) and all(r[1] for r in rows)
page = f'''<!doctype html><html lang="zh"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>奶蛙雕像 V44</title>
<style>:root{{--bg:#141619;--panel:#1d2024;--text:#e7e3d8;--muted:#9a978f;--ok:#8fd19e;--bad:#e88e7a;--line:#2b2f34}}
*{{box-sizing:border-box}}body{{margin:0;background:var(--bg);color:var(--text);font:15px/1.65 "Microsoft YaHei","PingFang SC",sans-serif}}
main{{max-width:1240px;margin:0 auto;padding:32px 16px 72px}}h1{{font-size:28px;margin:0 0 4px}}h2{{font-size:22px;margin:44px 0 8px;padding-top:18px;border-top:1px solid var(--line)}}
.muted{{color:var(--muted)}}.grid{{display:grid;grid-template-columns:1fr 1fr;gap:10px}}
figure{{margin:0;background:var(--panel);border-radius:8px;overflow:hidden}}figure img{{width:100%;display:block}}figcaption{{padding:5px 12px 8px;font-size:13px;color:var(--muted)}}
table{{border-collapse:collapse;width:100%;margin:8px 0}}td,th{{border-bottom:1px solid var(--line);padding:6px 10px;text-align:left;font-size:14px}}th{{color:var(--muted);font-weight:500}}
.ok{{color:var(--ok)}}.bad{{color:var(--bad)}}@media(max-width:700px){{.grid{{grid-template-columns:1fr}}}}</style></head><body><main>
<h1>V44 — 青蛙头、奶蛙雕像、洗浴中心屏风</h1><p class="muted">只有奶蛙游乐园保留黄色青蛙头装饰。</p>
<ul><li>删除黄色青蛙头：洗浴中心（墙上两个、前台、三面屏风）、通宵网吧（收银台、电竞舞台、易拉宝）、电玩城（娃娃机、跳舞机、拳击机、大头贴机）。</li>
<li>绿色青蛙雕像改成奶蛙：洗浴中心的喷泉和攀登顶峰山顶都换成游戏里的奶蛙角色模型，摆成大笑的姿势（眯眼、张嘴、手放在肚子前）。喷泉的水从奶蛙嘴里喷出；山顶的雕像约 7 个单位高，面朝沙滩。</li>
<li>洗浴中心：删掉两个浴池中间的那面屏风。</li></ul>
<p>全部回归：{len(physics["jump_segments"])} 段真实物理跳跃，失败 {physics["failed_jumps"]}；交互 {sum(r["ok"] for r in inter)}/{len(inter)}；游乐园设施 {sum(r["ok"] for r in rides)}/{len(rides)}；网吧/电玩城设施 {sum(r["ok"] for r in fac)}/{len(fac)}；攀登顶峰 {sum(r["ok"] for r in tide)}/{len(tide)}。{ok(total_ok)}</p>
<h2>地图检查</h2><table><tr><th>地图</th><th>结果</th><th>数据</th></tr>{table}</table>
<h2>新版 V44</h2><div class="grid">{''.join(fig(p, c) for p, c in new)}</div>
<h2>旧版</h2><div class="grid">{''.join(fig(p, c) for p, c in old)}</div>
</main></body></html>'''
(dst / '奶蛙雕像与青蛙头对比.html').write_text(page, encoding='utf-8')
print('REPORT_V44', total_ok, len(new), len(old))
