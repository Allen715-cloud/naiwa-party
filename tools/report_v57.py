from pathlib import Path
import json, shutil, html
R = Path(r"<PROJECT_DIR>"); W = R.parent
cap = R / 'captures/maps_v35'; dst = W / '地图重制检查V57'; (dst / '新版V57').mkdir(parents=True, exist_ok=True)
shots = [(R / 'assets/loading/depot.jpg', '速递专属地图：快递分拣中心（加载画面）。月台上 5 个门，用到的门打开，货车刷成队伍颜色，门前一道同色光柱'),
         (cap / 'depot_dock.png', '月台：每个门前有坡道，两侧有铁楼梯；门头写「X队货车 · N 号门」，没用到的门写「暂停收货」'),
         (cap / 'depot_zone.png', '自家货车里：地上「收货区」、车厢里写着队名，扛着包裹走进来就记分'),
         (cap / 'depot_player_eye.png', '出生时的视角：脚下是自己队颜色的出发区，同色的线带箭头一直通到货车'),
         (cap / 'depot_hud_start.png', '游戏中：头顶「▼ 你的货车」隔墙也看得见；左下角写「蓝队 5号门」，上方是各队得分'),
         (cap / 'depot_hud_carry.png', '扛着大包裹时，右下角提示「大包裹 → 5 号门」'),
         (cap / 'depot_spawn.png', '南侧四个出发区和四条线（四队时）'),
         (cap / 'depot_belt.png', '环形传送带：小包裹从投料口出来，一直绕圈，站在旁边就能拿；人站上去也会被带着走'),
         (cap / 'depot_racks.png', '货架过道：大包裹在最底层托盘上，叉车在过道里来回开'),
         (cap / 'depot_mezzanine.png', '西侧二楼（铁楼梯上去，有办公室），分拣滑槽滑回一楼'),
         (cap / 'depot_lift.png', '东侧货梯：自动上下，地面和二楼各有一道会自动抬起的护栏'),
         (cap / 'depot_trucks.png', '从月台看一辆打开的货车'),
         (cap / 'depot_overview.png', '俯视（去掉屋顶和墙）')]
imgs = []
for src, c in shots:
    if src.exists():
        name = src.name if src.suffix == '.png' else 'depot_loading.jpg'; shutil.copy2(src, dst / '新版V57' / name); imgs.append((f'新版V57/{name}', c))
res = json.loads((cap / 'depot.json').read_text(encoding='utf-8'))
ZH = {'速递 plays only on its own map': '速递以后只在这张专属地图上玩',
      'teams are red / yellow / blue / green; 谁是狙神 stays red vs blue': '队伍颜色改为红、黄、蓝、绿；「谁是狙神」仍是红蓝两队',
      'map pieces: 5 docks, 3 forklifts, freight lift with 2 gates, 8 large-parcel spots, loop belt, nav graph': '地图零件齐全：5 个门、3 台叉车、货梯和 2 道护栏、8 个大包裹位置、环形传送带、陪练寻路图',
      'doors open symmetrically for 1-4 teams; those trucks are painted in the team colours, the rest closed': '1—4 队时打开的门左右对称，货车刷成对应队伍颜色，其余门关闭',
      "every team's floor line runs unobstructed from its pad into its truck; pads are clear": '每队地上的线从出发区一路通到自家货车，中间没有东西挡着；出发区没有被占',
      'signs name the team trucks, never the map': '门头牌只写队名和门号，不出现地图名',
      "carrying a large parcel along your colour's line (up the ramp) scores 5 for your team only": '扛着大包裹沿自己颜色的线走（上坡道）就能走进自家货车，只给自己队加 5 分（四队各试一遍）',
      "walking into another team's truck scores nothing": '走进别队的货车不算分',
      'a delivered large parcel is back on its pallet 3 s later': '大包裹送达 3 秒后回到原来的托盘上',
      'small parcels ride the loop belt at 3 u/s, and the belt carries players too': '小包裹在传送带上绕圈走，人站上去也会被带着走',
      'standing beside the belt you can grab a passing small parcel': '站在传送带旁边就能拿到经过的小包裹',
      'large parcels can be picked off the rack pallets from the aisle': '在过道里就能拿到货架底层托盘上的大包裹',
      'a forklift knocks a carrier aside and the parcel drops': '被叉车撞到会被推开，手里的包裹掉落',
      'the freight lift rises by itself with its rider; the floor gate shuts while it is up': '货梯自动上下，人站上去会被带到二楼；货梯在上面时地面护栏会落下',
      'the sorting chute slides you from the mezzanine down to the floor': '分拣滑槽能从二楼滑回一楼',
      'parcels (with their belt position) and the team count reach peers': '包裹（包括在传送带上的位置）和队伍数会同步给联机玩家',
      'bots fetch parcels, climb to the dock and fill their own trucks': '陪练会拿包裹、上月台、送进自家货车（真实一回合，三队都送到）'}
ok = lambda b: '<span class="ok">通过</span>' if b else '<span class="bad">未通过</span>'
table = ''.join(f'<tr><td>{html.escape(ZH.get(r["label"], r["label"]))}</td><td>{ok(r["ok"])}</td><td>{html.escape(r["data"][:140])}</td></tr>' for r in res)
fig = lambda p, c: f'<figure><img src="{p}" loading="lazy"><figcaption>{c}</figcaption></figure>'
doors = '<table><tr><th>队伍数</th><th>打开的门（左→右 1—5 号）</th><th>颜色</th></tr><tr><td>1 队</td><td>3 号</td><td>红</td></tr><tr><td>2 队</td><td>2、4 号</td><td>红、黄</td></tr><tr><td>3 队</td><td>1、3、5 号</td><td>红、黄、蓝</td></tr><tr><td>4 队</td><td>1、2、4、5 号</td><td>红、黄、蓝、绿</td></tr></table>'
page = f'''<!doctype html><html lang="zh"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>速递 V57</title>
<style>:root{{--bg:#141619;--panel:#1d2024;--text:#e7e3d8;--muted:#9a978f;--ok:#8fd19e;--bad:#e88e7a;--line:#2b2f34}}*{{box-sizing:border-box}}body{{margin:0;background:var(--bg);color:var(--text);font:15px/1.65 "Microsoft YaHei",sans-serif}}
main{{max-width:1240px;margin:0 auto;padding:32px 16px 72px}}h2{{margin-top:40px}}.grid{{display:grid;grid-template-columns:1fr 1fr;gap:10px}}figure{{margin:0;background:var(--panel);border-radius:8px;overflow:hidden}}figure img{{width:100%;display:block}}figcaption{{padding:5px 12px 8px;font-size:13px;color:var(--muted)}}
table{{border-collapse:collapse;width:100%}}td,th{{border-bottom:1px solid var(--line);padding:6px 10px;text-align:left;font-size:14px}}.ok{{color:var(--ok)}}.bad{{color:var(--bad)}}@media(max-width:700px){{.grid{{grid-template-columns:1fr}}}}</style></head><body><main>
<h1>V57 — 速递专属地图「快递分拣中心」，每队一辆车</h1>
<p>每队把包裹送进自己颜色的货车。没有加急件；货梯自动上下；队伍颜色红、黄、蓝、绿。找自家收货区有六重提示：车和门头牌是队伍颜色、门前同色光柱、地上同色的线从出发区通到车里、头顶「▼ 你的货车」隔墙可见、左下角写着门号、加载画面第一行告诉你是哪队几号门。</p>
<h2>门怎么开</h2>{doors}
<h2>检查</h2><table><tr><th>项目</th><th>结果</th><th>数据</th></tr>{table}</table>
<h2>截图</h2><div class="grid">{''.join(fig(p, c) for p, c in imgs)}</div></main></body></html>'''
(dst / '速递.html').write_text(page, encoding='utf-8'); print('REPORT_V57', all(r['ok'] for r in res), len(imgs))
