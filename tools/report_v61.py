from pathlib import Path
import json, shutil, html
R = Path(r"<PROJECT_DIR>"); W = R.parent
cap = R / 'captures/maps_v35'; dst = W / '地图重制检查V61'; (dst / '新版V61').mkdir(parents=True, exist_ok=True)
shots = [(R / 'assets/loading/naifrog_park.jpg', '重做后的乐园（加载画面）：中央湖和小岛、四座拱桥，西边碰碰车和镜子迷宫，东边摩天轮、旋转木马和激流勇进，北边城堡'),
         (cap / 'naifrog_park_lagoon.png', '中央湖：小岛上是大笑的奶蛙喷泉，四座拱桥，湖里有石头，四个角有坡道上岸'),
         (cap / 'naifrog_park_island.png', '小岛'),
         (cap / 'naifrog_park_bumper.png', '碰碰车保留：能开，撞 4 次就爆炸，过一会儿车会回来'),
         (cap / 'naifrog_park_maze.png', '镜子迷宫：四面各一个入口，里面有几条环路'),
         (cap / 'naifrog_park_flume.png', '激流勇进：爬上高塔，顺着水槽滑进中央湖'),
         (cap / 'naifrog_park_east.png', '东边：摩天轮和旋转木马'),
         (cap / 'naifrog_park_castle.png', '北边：奶蛙城堡（谁是狙神蓝队出生在这边）'),
         (cap / 'naifrog_park_gate_eye.png', '南边：乐园大门（谁是狙神红队出生在这边）'),
         (cap / 'naifrog_park_terrace_view.png', '大门边的观景台，看向中央湖和城堡'),
         (cap / 'naifrog_park_overview.png', '俯视')]
imgs = []
for src, c in shots:
    if src.exists():
        name = src.name if src.suffix == '.png' else 'naifrog_park_loading.jpg'; shutil.copy2(src, dst / '新版V61' / name); imgs.append((f'新版V61/{name}', c))
res = json.loads((cap / 'park.json').read_text(encoding='utf-8'))
rides = json.loads((cap / 'park_rides.json').read_text(encoding='utf-8')) if (cap / 'park_rides.json').exists() else []
ZH = {'the rebuilt park hosts 传传爆, 谁是狙神 and 抢夺帽子 (72 x 88)': '重做后的乐园玩传传爆、谁是狙神和抢夺帽子（18 × 22 米）',
      'over a humped bridge to the island and off the other side without getting wet': '走拱桥上小岛、再从另一边的拱桥下来，全程不沾水',
      'wading in the lagoon is slow; the ramps take you out': '在湖里蹚水变慢；湖角的坡道能走上岸',
      'climb the flume tower, ride the log flume down into the lagoon': '爬上激流勇进高塔，顺水槽滑进中央湖',
      'the mirror maze, the island and the flume tower are all reachable (bots can path there)': '镜子迷宫、小岛、激流勇进高塔都和全图连通（陪练能走到）',
      '谁是狙神 teams start at opposite ends (main gate / castle), mirrored': '谁是狙神两队分别从大门和城堡出生，南北对称',
      'bots play 传传爆 across the whole park': '陪练在整个乐园里玩传传爆',
      'bots play 谁是狙神 across the whole park': '陪练在整个乐园里玩谁是狙神',
      'bots play 抢夺帽子 across the whole park': '陪练在整个乐园里玩抢夺帽子',
      'bots use both the west land (bumper cars, maze, pirate ship) and the east land (wheel, flume, teacups)': '陪练东西两边都会去（西边碰碰车、迷宫、海盗船；东边摩天轮、激流、咖啡杯）',
      'rides registered': '游乐设施都已登记（滑梯 2、旋转木马/咖啡杯 2、海盗船 1、摩天轮 1、蹦床 2）',
      'map size follows the layout': '地图尺寸和布局一致',
      'maodie walks up the slide stairs to the 1.5 m deck': '耄耋能走上滑梯平台（1.5 米）',
      'maodie slides down the chute to the run-out': '耄耋能顺着滑梯滑到底',
      'naifrog walks up the slide stairs to the 1.5 m deck': '奶蛙能走上滑梯平台（1.5 米）',
      'naifrog slides down the chute to the run-out': '奶蛙能顺着滑梯滑到底',
      'trampoline bounces a player to 2.5 m': '蹦床把人弹到 2.5 米高',
      'teacups spin faster, pirate ship swings a little faster': '咖啡杯转得更快，海盗船摆得稍快',
      'teacups carries a rider': '咖啡杯能载人转',
      'bumper rink has four drivable cars': '碰碰车场有 4 辆能开的车',
      'E gets into a bumper car and E gets out again': '按 E 上车、再按 E 下车',
      'bumper car reaches 2.5x running speed': '碰碰车最快是跑步速度的 2.5 倍',
      'the 4th crash blows the car up': '第 4 次相撞时车会爆炸',
      'an empty car that gets rammed never blows up': '没人坐的车被撞不会爆炸',
      'the blast throws the driver': '爆炸会把司机炸飞',
      'the car comes back after the blast': '爆炸后车会重新出现',
      'pirate ship swings with a rider aboard': '海盗船载人摆动'}
ok = lambda b: '<span class="ok">通过</span>' if b else '<span class="bad">未通过</span>'
row = lambda r: f'<tr><td>{html.escape(ZH.get(r["label"], r["label"]))}</td><td>{ok(r["ok"])}</td><td>{html.escape(r["data"][:140])}</td></tr>'
table = ''.join(row(r) for r in res)
table2 = ''.join(row(r) for r in rides)
fig = lambda p, c: f'<figure><img src="{p}" loading="lazy"><figcaption>{c}</figcaption></figure>'
page = f'''<!doctype html><html lang="zh"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>游乐园 V61</title>
<style>:root{{--bg:#141619;--panel:#1d2024;--text:#e7e3d8;--muted:#9a978f;--ok:#8fd19e;--bad:#e88e7a;--line:#2b2f34}}*{{box-sizing:border-box}}body{{margin:0;background:var(--bg);color:var(--text);font:15px/1.65 "Microsoft YaHei",sans-serif}}
main{{max-width:1240px;margin:0 auto;padding:32px 16px 72px}}h2{{margin-top:40px}}.grid{{display:grid;grid-template-columns:1fr 1fr;gap:10px}}figure{{margin:0;background:var(--panel);border-radius:8px;overflow:hidden}}figure img{{width:100%;display:block}}figcaption{{padding:5px 12px 8px;font-size:13px;color:var(--muted)}}
table{{border-collapse:collapse;width:100%}}td,th{{border-bottom:1px solid var(--line);padding:6px 10px;text-align:left;font-size:14px}}.ok{{color:var(--ok)}}.bad{{color:var(--bad)}}@media(max-width:700px){{.grid{{grid-template-columns:1fr}}}}</style></head><body><main>
<h1>V61 — 「奶蛙游乐园」重做</h1>
<p>不再沿用旧地图的围墙大厅和木头人跑道，按真实主题乐园重新规划：中央湖加小岛和四座拱桥，四个园区围一圈；南北对称，谁是狙神两队一边一头。碰碰车按要求保留（能开、撞 4 次爆炸）。</p>
<h2>地图检查</h2><table><tr><th>项目</th><th>结果</th><th>数据</th></tr>{table}</table>
<h2>游乐设施检查（含碰碰车）</h2><table><tr><th>项目</th><th>结果</th><th>数据</th></tr>{table2}</table>
<h2>截图</h2><div class="grid">{''.join(fig(p, c) for p, c in imgs)}</div></main></body></html>'''
(dst / '报告.html').write_text(page, encoding='utf-8'); print('REPORT_V61', all(r['ok'] for r in res + rides), len(imgs), len(rides))
