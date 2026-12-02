"""地图重制检查V45/奶蛙乐园对比.html: slide flipped, faster rides, 2.5 m trampolines, drivable bumper cars, painted backdrop walls."""
from pathlib import Path
import json, shutil, html, os
R = Path(__file__).resolve().parents[1]
W = R.parent
after_dir = R / 'captures/maps_v35'
tmp = Path(os.environ['TEMP'])
dst = W / '地图重制检查V45'
for sub in ('旧版V37', '新版V45'):
    (dst / sub).mkdir(parents=True, exist_ok=True)
old = [(W / '地图重制检查V37/新版V37' / f'naifrog_park_{k}.png', c) for k, c in [('slide', '旧版滑梯：出口与楼梯方向'), ('bumper', '旧版碰碰车：车跟着转盘转'), ('overview', '旧版俯视：砖墙围边')]]
new = [(tmp / 'v45_bumper.png', '碰碰车：四辆车可以自由驾驶（E 上下车）'), (tmp / 'v45_boom.png', '碰撞超过 3 次的碰碰车爆炸，把附近玩家炸飞'),
       (tmp / 'v45_slide.png', '滑梯：出口与楼梯互换'), (tmp / 'v45_wall_north.png', '边界墙：画着草原、远山、树和天空'),
       (tmp / 'v45_wall_east.png', '边界墙与真实天空衔接'), (after_dir / 'naifrog_park_teacups.png', '旋转咖啡杯（转得更快）'),
       (after_dir / 'naifrog_park_pirate.png', '海盗船（摆动略快）'), (after_dir / 'naifrog_park_wheel_scale.png', '摩天轮（转得更快）')]
def copy(items, sub):
    out = []
    for src, cap in items:
        if src.exists():
            name = src.name if sub != '新版V45' else src.name.replace('v45_', 'v45_')
            shutil.copy2(src, dst / sub / name); out.append((f'{sub}/{name}', cap))
    return out
old, new = copy(old, '旧版V37'), copy(new, '新版V45')
rides = json.loads((after_dir / 'park_rides.json').read_text(encoding='utf-8'))
physics = json.loads((after_dir / 'physics.json').read_text(encoding='utf-8'))
inter = json.loads((after_dir / 'interactions.json').read_text(encoding='utf-8'))
fac = json.loads((after_dir / 'arcade_cafe.json').read_text(encoding='utf-8'))
tide = json.loads((after_dir / 'summit_v41.json').read_text(encoding='utf-8'))
c = json.loads((after_dir / 'check_奶蛙游乐园.json').read_text(encoding='utf-8'))['naifrog_park']
ZH = {'rides registered': '设施登记', 'map size follows the layout': '地图尺寸', 'trampoline bounces a player to 2.5 m': '蹦床把人弹到 2.5 m',
      'teacups spin faster, pirate ship swings a little faster': '咖啡杯更快、海盗船略快', 'teacups carries a rider': '咖啡杯带着人转',
      'bumper rink has four drivable cars': '碰碰车场有四辆可驾驶的车', 'E gets into a bumper car and E gets out again': '按 E 上车、再按 E 下车',
      'bumper car reaches 2.5x running speed': '碰碰车达到奔跑速度的 2.5 倍', 'the 4th crash blows the car up': '第 4 次碰撞时爆炸',
      'the blast throws the driver': '爆炸把人炸飞', 'the car comes back after the blast': '爆炸后车会重新出现', 'pirate ship swings with a rider aboard': '海盗船载人摆动'}
def zh(label):
    for k, v in ZH.items():
        if label.endswith(k) or label == k:
            return label.replace(k, v).replace('maodie ', '耄耋 ').replace('naifrog ', '奶蛙 ')
    return label.replace('maodie walks up the slide stairs to the 1.5 m deck', '耄耋走楼梯上滑梯平台').replace('naifrog walks up the slide stairs to the 1.5 m deck', '奶蛙走楼梯上滑梯平台').replace('maodie slides down the chute to the run-out', '耄耋从滑梯滑到出口').replace('naifrog slides down the chute to the run-out', '奶蛙从滑梯滑到出口')
ok = lambda b: '<span class="ok">通过</span>' if b else '<span class="bad">未通过</span>'
rows = [(zh(r['label']), r['ok'], r['data']) for r in rides]
ch = c['chase']
rows.append(('地图检查', not c['interpenetration'] and not ch['isolated'] and not c['start_line_blocked'], f"零件穿插 {len(c['interpenetration'])}，孤立 {len(ch['isolated'])}，木头人视线外 {ch['hidden_from_guardian_pct']}%"))
table = ''.join(f'<tr><td>{html.escape(a)}</td><td>{ok(b)}</td><td>{html.escape(str(d))}</td></tr>' for a, b, d in rows)
fig = lambda p, cap: f'<figure><img src="{p}" loading="lazy"><figcaption>{cap}</figcaption></figure>'
total_ok = physics['failed_jumps'] == 0 and all(r['ok'] for r in inter + rides + fac + tide) and all(r[1] for r in rows)
page = f'''<!doctype html><html lang="zh"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>奶蛙乐园 V45</title>
<style>:root{{--bg:#141619;--panel:#1d2024;--text:#e7e3d8;--muted:#9a978f;--ok:#8fd19e;--bad:#e88e7a;--line:#2b2f34}}
*{{box-sizing:border-box}}body{{margin:0;background:var(--bg);color:var(--text);font:15px/1.65 "Microsoft YaHei","PingFang SC",sans-serif}}
main{{max-width:1240px;margin:0 auto;padding:32px 16px 72px}}h1{{font-size:28px;margin:0 0 4px}}h2{{font-size:22px;margin:44px 0 8px;padding-top:18px;border-top:1px solid var(--line)}}
.muted{{color:var(--muted)}}.grid{{display:grid;grid-template-columns:1fr 1fr;gap:10px}}
figure{{margin:0;background:var(--panel);border-radius:8px;overflow:hidden}}figure img{{width:100%;display:block}}figcaption{{padding:5px 12px 8px;font-size:13px;color:var(--muted)}}
table{{border-collapse:collapse;width:100%;margin:8px 0}}td,th{{border-bottom:1px solid var(--line);padding:6px 10px;text-align:left;font-size:14px}}th{{color:var(--muted);font-weight:500}}
.ok{{color:var(--ok)}}.bad{{color:var(--bad)}}@media(max-width:700px){{.grid{{grid-template-columns:1fr}}}}</style></head><body><main>
<h1>奶蛙乐园 — V45</h1><p class="muted">滑梯、设施速度、蹦床、可驾驶碰碰车、边界背景墙。</p>
<ul><li>滑梯：整座滑梯转 180°，出口和楼梯互换方向。</li>
<li>旋转咖啡杯 0.55 → 0.95 弧度/秒；海盗船一次摆动 7.5 → 6.3 秒；摩天轮 0.19 → 0.32 弧度/秒。</li>
<li>蹦床：起跳速度 15 → 20.4，实测最高点 10.4 单位（约 2.6 m）。</li>
<li>碰碰车：四辆车停在场内，靠近按 E 上车，再按 E 下车。W 朝视角方向开、S 倒车，最高速度 17.5（奔跑 7.0 的 2.5 倍），只能在场地围栏内开。
撞墙、撞车、撞到场内行人都算碰撞（太轻的擦碰不算）；第 4 次碰撞时车爆炸，司机和 7 单位内的玩家都被炸飞（不会被淘汰），6 秒后车回到原位。被撞的行人会被撞开。</li>
<li>边界墙：四周的砖墙换成 24 单位高的风景墙，画着草地和小花、树林、远山、蓝天白云，和墙顶上方的真实天空衔接。</li></ul>
<p>全部回归：{len(physics["jump_segments"])} 段真实物理跳跃，失败 {physics["failed_jumps"]}；交互 {sum(r["ok"] for r in inter)}/{len(inter)}；游乐园设施 {sum(r["ok"] for r in rides)}/{len(rides)}；网吧/电玩城设施 {sum(r["ok"] for r in fac)}/{len(fac)}；攀登顶峰 {sum(r["ok"] for r in tide)}/{len(tide)}。{ok(total_ok)}</p>
<h2>检查</h2><table><tr><th>项目</th><th>结果</th><th>数据</th></tr>{table}</table>
<h2>新版 V45</h2><div class="grid">{''.join(fig(p, c) for p, c in new)}</div>
<h2>旧版</h2><div class="grid">{''.join(fig(p, c) for p, c in old)}</div>
</main></body></html>'''
(dst / '奶蛙乐园对比.html').write_text(page, encoding='utf-8')
print('REPORT_V45', total_ok, len(new), len(old))
