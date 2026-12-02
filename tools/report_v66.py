from pathlib import Path
import json, shutil, html
R = Path(r"<PROJECT_DIR>"); W = R.parent
cap = R / 'captures/maps_v35'; dst = W / '地图重制检查V66'; (dst / '新版V66').mkdir(parents=True, exist_ok=True)
K = 'cat_night_market'
shots = [(R / 'assets/loading/cat_night_market.jpg', '重做后的烧烤摊（加载画面）：烧烤店、门口的外摆桌、烤炉冒烟、楼顶露台'),
         (cap / f'{K}_shop_front.png', '店门口：卷帘门拉起，两台炭烤炉冒烟，霓虹招牌（只有篮球图案，没有文字）'),
         (cap / f'{K}_inside.png', '店里：操作台、串串展示冷柜、折叠桌和红塑料凳；两侧都有门'),
         (cap / f'{K}_terrace.png', '楼顶露台：桌子、楼顶烤炉、遮阳伞；铁楼梯（东）和爬梯（门口西侧）都能上'),
         (cap / f'{K}_stair.png', '东边的铁楼梯，楼梯旁边是通往店侧门的过道'),
         (cap / f'{K}_seating.png', '外摆区：折叠桌、红凳子、两张大方桌（可以蹲着钻过去）、啤酒箱台阶、遮阳伞、冰红茶冷柜'),
         (cap / f'{K}_grills.png', '炭烤炉'),
         (cap / f'{K}_road.png', '马路：路缘、车道线、斑马线、三轮车、电动车、路灯'),
         (cap / f'{K}_court.png', '马路对面的街头篮球场：两个门，后面两个角是开的，可以绕'),
         (cap / f'{K}_alley.png', '西边小巷（店的侧门通到这里）'),
         (cap / f'{K}_overview.png', '俯视')]
imgs = []
for src, c in shots:
    if src.exists():
        name = src.name if src.suffix == '.png' else 'bbq_loading.jpg'; shutil.copy2(src, dst / '新版V66' / name); imgs.append((f'新版V66/{name}', c))
old = cap / 'market_cover_before_v66.png'
if old.exists():
    shutil.copy2(old, dst / '新版V66' / 'old_cover.png'); imgs.append(('新版V66/old_cover.png', '对比：重做前的旧版'))
res = json.loads((cap / 'bbq.json').read_text(encoding='utf-8'))
chk = json.loads((cap / 'check_曼巴烧烤摊.json').read_text(encoding='utf-8'))[K]
ZH = {'the rebuilt BBQ street hosts 传传爆, 谁是狙神 and 抢夺帽子 (56 x 72)': '重做后的烧烤街玩传传爆、谁是狙神和抢夺帽子（14 × 18 米）',
      'up the steel stair onto the roof terrace': '走铁楼梯上楼顶露台',
      'up the ladder onto the roof terrace': '爬梯子上楼顶露台',
      'through the shop and out of the west door into the alley': '从店门口进去、西边侧门出来到小巷',
      "out of the shop's east door and down the passage beside the stair": '从店东边侧门出来，走楼梯旁的过道',
      'into the street court by a gate, out by an open back corner': '从门进篮球场，从后面开着的角出来',
      'the charcoal grills smoke': '炭烤炉冒烟',
      'the iced-tea fridge still holds 12 drinkable bottles': '冰红茶冷柜还是 12 瓶能喝',
      'the street, the shop, the court and the roof terrace join up for bots': '街道、店里、球场和楼顶在陪练路线里都连通',
      'bots can find their way up to the roof terrace': '陪练能自己找路上楼顶',
      '谁是狙神 teams start at opposite ends (court / shop)': '谁是狙神两队分别从球场和店里出生，前后对称',
      'bots play 传传爆 along the street': '陪练满街玩传传爆',
      'bots play 谁是狙神 along the street': '陪练玩谁是狙神',
      'bots play 抢夺帽子 along the street': '陪练满街玩抢夺帽子'}
ok = lambda b: '<span class="ok">通过</span>' if b else '<span class="bad">未通过</span>'
row = lambda label, good, data: f'<tr><td>{html.escape(label)}</td><td>{ok(good)}</td><td>{html.escape(data[:160])}</td></tr>'
table = ''.join(row(ZH.get(r['label'], r['label']), r['ok'], r['data']) for r in res)
c = chk['chase']
table += row('零件穿插 / 悬空 / 地面连通', not chk['interpenetration'] and not chk['unsupported'] and not c['isolated'],
             f"穿插 {len(chk['interpenetration'])}，悬空 {len(chk['unsupported'])}，可走 {c['walkable_cells']} 格，连通 {c['connected_cells']} 格")
fig = lambda p, cap_: f'<figure><img src="{p}" loading="lazy"><figcaption>{cap_}</figcaption></figure>'
page = f'''<!doctype html><html lang="zh"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>烧烤摊 V66</title>
<style>:root{{--bg:#141619;--panel:#1d2024;--text:#e7e3d8;--muted:#9a978f;--ok:#8fd19e;--bad:#e88e7a;--line:#2b2f34}}*{{box-sizing:border-box}}body{{margin:0;background:var(--bg);color:var(--text);font:15px/1.65 "Microsoft YaHei",sans-serif}}
main{{max-width:1240px;margin:0 auto;padding:32px 16px 72px}}h2{{margin-top:40px}}.grid{{display:grid;grid-template-columns:1fr 1fr;gap:10px}}figure{{margin:0;background:var(--panel);border-radius:8px;overflow:hidden}}figure img{{width:100%;display:block}}figcaption{{padding:5px 12px 8px;font-size:13px;color:var(--muted)}}
table{{border-collapse:collapse;width:100%}}td,th{{border-bottom:1px solid var(--line);padding:6px 10px;text-align:left;font-size:14px}}.ok{{color:var(--ok)}}.bad{{color:var(--bad)}}@media(max-width:700px){{.grid{{grid-template-columns:1fr}}}}</style></head><body><main>
<h1>V66 — 「曼巴烧烤摊」重做</h1>
<p>不再沿用旧版围成一圈的夜市摊位，按真实的路边烧烤店重新规划：烧烤店和楼顶露台、门口外摆、马路、马路对面的街头篮球场（呼应「曼巴」，只放球场和篮球图案，没有真人形象和文字）。</p>
<h2>检查</h2><table><tr><th>项目</th><th>结果</th><th>数据</th></tr>{table}</table>
<h2>截图</h2><div class="grid">{''.join(fig(p, c_) for p, c_ in imgs)}</div></main></body></html>'''
(dst / '报告.html').write_text(page, encoding='utf-8'); print('REPORT_V66', all(r['ok'] for r in res), len(imgs))
