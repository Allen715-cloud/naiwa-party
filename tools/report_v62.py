from pathlib import Path
import json, shutil, html
R = Path(r"<PROJECT_DIR>"); W = R.parent
cap = R / 'captures/maps_v35'; dst = W / '地图重制检查V62'; (dst / '新版V62').mkdir(parents=True, exist_ok=True)
shots = [(R / 'assets/loading/mini_mart.jpg', '重做后的超市（加载画面）：收银台在前，两组错开的货架，货架顶上有压货纸箱和理货梯'),
         (cap / 'mini_mart_entrance.png', '从入口往里看：四个收银台、吊牌、促销横幅'),
         (cap / 'mini_mart_aisle.png', '货架过道（前后两组货架的过道是错开的，没有一眼望到底的直线）'),
         (cap / 'mini_mart_tops.png', '货架顶：理货梯能爬上去，过道 1.25 米宽，冲刺跳能从一排跳到另一排；顶上有压货纸箱要跳过'),
         (cap / 'mini_mart_checkout.png', '收银区：传送带会带着人走；旁边有购物篮台阶上收银台'),
         (cap / 'mini_mart_service.png', '出口边的服务台和烟柜、食用油堆头、防盗门'),
         (cap / 'mini_mart_cross.png', '中间的横向主通道'),
         (cap / 'mini_mart_fresh.png', '后面的生鲜区：果蔬岛（可以一级级跳上去）、散装区、冰柜、熟食柜、海鲜池、立式冷柜'),
         (cap / 'mini_mart_stockroom.png', '仓库：两个塑料门帘门口，货架能踩纸箱一路爬到顶层'),
         (cap / 'mini_mart_back_aisle.png', '后通道'),
         (cap / 'mini_mart_overview.png', '俯视')]
imgs = []
for src, c in shots:
    if src.exists():
        name = src.name if src.suffix == '.png' else 'mini_mart_loading.jpg'; shutil.copy2(src, dst / '新版V62' / name); imgs.append((f'新版V62/{name}', c))
old = R / 'captures/maps_v35/mini_mart_cover_before_v62.png'
if old.exists():
    shutil.copy2(old, dst / '新版V62' / 'old_cover.png'); imgs.append(('新版V62/old_cover.png', '对比：重做前的旧版（V55）'))
res = json.loads((cap / 'mart.json').read_text(encoding='utf-8'))
chk = json.loads((cap / 'check_小超市.json').read_text(encoding='utf-8'))['mini_mart']
ZH = {'the rebuilt supermarket hosts 传传爆, 谁是狙神 and 抢夺帽子 (56 x 72)': '重做后的超市玩传传爆、谁是狙神和抢夺帽子（14 × 18 米）',
      'climb a stock ladder onto a gondola top': '顺着理货梯爬上货架顶',
      'sprint-jump from one gondola top to the next across an aisle': '冲刺跳过过道，从一排货架顶跳到另一排',
      'at walking pace the same jump falls short, into the aisle': '不冲刺走路跳，同样的距离跳不过去，会掉进过道',
      'the checkout belts carry you along': '站在收银台传送带上会被带着走',
      'climb the stockroom racking to its top deck': '仓库：踩纸箱台阶一路爬到货架顶层',
      'four drinks coolers with 14 drinkable bottles each': '四个饮料冷柜，每个 14 瓶能喝',
      'the whole floor, the stockroom and the gondola tops join up for bots': '整层地面、仓库和货架顶都在陪练的路线里连通',
      '谁是狙神 teams start at opposite ends (entrance / fresh food), mirrored': '谁是狙神两队分别从入口和生鲜区出生，前后对称',
      'bots play 传传爆 across the store': '陪练在整个超市里玩传传爆',
      'bots play 谁是狙神 across the store': '陪练在整个超市里玩谁是狙神',
      'bots play 抢夺帽子 across the store': '陪练在整个超市里玩抢夺帽子',
      'bots use the checkouts, the fresh-food end and the gondola tops': '陪练前面收银区、后面生鲜区、货架顶都会去'}
ok = lambda b: '<span class="ok">通过</span>' if b else '<span class="bad">未通过</span>'
row = lambda label, good, data: f'<tr><td>{html.escape(label)}</td><td>{ok(good)}</td><td>{html.escape(data[:140])}</td></tr>'
table = ''.join(row(ZH.get(r['label'], r['label']), r['ok'], r['data']) for r in res)
c = chk['chase']
table += row('零件穿插 / 悬空 / 地面连通', not chk['interpenetration'] and not chk['unsupported'] and not c['isolated'],
             f"穿插 {len(chk['interpenetration'])}，悬空 {len(chk['unsupported'])}，可走 {c['walkable_cells']} 格，连通 {c['connected_cells']} 格")
fig = lambda p, cap_: f'<figure><img src="{p}" loading="lazy"><figcaption>{cap_}</figcaption></figure>'
page = f'''<!doctype html><html lang="zh"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>超市 V62</title>
<style>:root{{--bg:#141619;--panel:#1d2024;--text:#e7e3d8;--muted:#9a978f;--ok:#8fd19e;--bad:#e88e7a;--line:#2b2f34}}*{{box-sizing:border-box}}body{{margin:0;background:var(--bg);color:var(--text);font:15px/1.65 "Microsoft YaHei",sans-serif}}
main{{max-width:1240px;margin:0 auto;padding:32px 16px 72px}}h2{{margin-top:40px}}.grid{{display:grid;grid-template-columns:1fr 1fr;gap:10px}}figure{{margin:0;background:var(--panel);border-radius:8px;overflow:hidden}}figure img{{width:100%;display:block}}figcaption{{padding:5px 12px 8px;font-size:13px;color:var(--muted)}}
table{{border-collapse:collapse;width:100%}}td,th{{border-bottom:1px solid var(--line);padding:6px 10px;text-align:left;font-size:14px}}.ok{{color:var(--ok)}}.bad{{color:var(--bad)}}@media(max-width:700px){{.grid{{grid-template-columns:1fr}}}}</style></head><body><main>
<h1>V62 — 「小超市」重做</h1>
<p>不再沿用旧版的木头人跑道（横排货架挡在跑道上）和速递台阶（整托矿泉水、纸箱），按真实的社区超市重新规划：入口和收银台在前，两组前后错开的货架，后面是生鲜、冷冻和仓库。货架顶是第二层跑酷路线。</p>
<h2>检查</h2><table><tr><th>项目</th><th>结果</th><th>数据</th></tr>{table}</table>
<h2>截图</h2><div class="grid">{''.join(fig(p, c_) for p, c_ in imgs)}</div></main></body></html>'''
(dst / '报告.html').write_text(page, encoding='utf-8'); print('REPORT_V62', all(r['ok'] for r in res), len(imgs))
