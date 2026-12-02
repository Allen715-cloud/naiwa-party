from pathlib import Path
import json, shutil, html
R = Path(r"<PROJECT_DIR>"); W = R.parent
cap = R / 'captures'; v = cap / 'v69'; dst = W / '模式与优化检查V69'; (dst / '图').mkdir(parents=True, exist_ok=True)
shots = [(v / 'race_finish_gate.png', '冲冲榜：山顶的终点门（从赛道走上平台就算到达，按先后计分）'),
         (v / 'race_start.png', '冲冲榜：从沙滩出发，绕山三圈的赛道'),
         (v / 'sheet_naifrog_run_c.png', '奶蛙跑动（上：走，下：快跑）：手臂前后摆动、手肘弯曲，快跑时身体前倾'),
         (v / 'sheet_fp_naifrog_final.png', '第一人称（奶蛙）：炸弹、枪（腰射 / 瞄准）、小包裹、大包裹、雪球、喝饮料（举起 / 喝）'),
         (v / 'sheet_fp_maodie_final.png', '第一人称（耄耋）：同上'),
         (v / 'sheet_fp_naifrog_before.png', '对比：改之前的第一人称（炸弹看不到、枪没有手、包裹和雪球没拿在手里、饮料看不到）'),
         (cap / 'maps_v35/mini_mart_aisle.png', '超市货架：商品改成贴图（薯片、饼干、方便面等）'),
         (cap / 'maps_v35/mini_mart_cross.png', '超市货架：另一个角度'),
         (cap / 'maps_v35/mini_mart_back_aisle.png', '超市货架：纸巾、饮料、酱料')]
imgs = []
for src, c in shots:
    if src.exists():
        shutil.copy2(src, dst / '图' / src.name); imgs.append((f'图/{src.name}', c))
def load(name):
    p = cap / 'maps_v35' / name
    return json.loads(p.read_text(encoding='utf-8')) if p.exists() else []
summit, water, ice = load('summit_v41.json'), load('water_v68.json'), load('ice.json')
bal = json.loads((cap / 'maps_v35/map_balance_v69.json').read_text(encoding='utf-8'))
# The cost lines were saved from the console (wrapped at 120 columns): join them back before reading fields.
before, after = [''.join((v / n).read_text(encoding='utf-8-sig').split()) for n in ('mart_cost_before.txt', 'mart_cost_after.txt')]
def field(line, key):
    import re
    return int(re.search(r'(?<![a-z_])' + key + r'=(\d+)', line).group(1))
cost = {k: (field(before, k), field(after, k)) for k in ('tris', 'unique_verts', 'mesh_bytes', 'tex_bytes', 'total')}
ok = lambda b: '<span class="ok">通过</span>' if b else '<span class="bad">未通过</span>'
def table(rows): return '<table><tr><th>项目</th><th>结果</th><th>数据</th></tr>' + ''.join(f'<tr><td>{html.escape(r["label"])}</td><td>{ok(r["ok"])}</td><td>{html.escape(r["data"][:150])}</td></tr>' for r in rows) + '</table>'
mb = lambda b: f'{b / 1048576:.2f} MB'
rates = ''.join(f'<tr><td>{n}</td><td>{bal["old_rates"][n]}%</td><td>{bal["rates"][n]}%</td></tr>' for n in bal['rates'])
fig = lambda p, c: f'<figure><img src="{p}" loading="lazy"><figcaption>{c}</figcaption></figure>'
page = f'''<!doctype html><html lang="zh"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>V69 检查</title>
<style>:root{{--bg:#141619;--panel:#1d2024;--text:#e7e3d8;--muted:#9a978f;--ok:#8fd19e;--bad:#e88e7a;--line:#2b2f34}}*{{box-sizing:border-box}}body{{margin:0;background:var(--bg);color:var(--text);font:15px/1.65 "Microsoft YaHei",sans-serif}}
main{{max-width:1240px;margin:0 auto;padding:32px 16px 72px}}h2{{margin-top:40px}}.grid{{display:grid;grid-template-columns:1fr;gap:10px}}figure{{margin:0;background:var(--panel);border-radius:8px;overflow:hidden}}figure img{{width:100%;display:block}}figcaption{{padding:5px 12px 8px;font-size:13px;color:var(--muted)}}
table{{border-collapse:collapse;width:100%;margin:8px 0}}td,th{{border-bottom:1px solid var(--line);padding:6px 10px;text-align:left;font-size:14px}}.ok{{color:var(--ok)}}.bad{{color:var(--bad)}}</style></head><body><main>
<h1>V69 — 模式修改与优化</h1>
<h2>踩踩冰</h2><p>站在冰上不会再碎，只有被雪球砸中的冰两秒后碎掉。陪练照样到处扔雪球、砸碎冰面。</p>{table(ice)}
<h2>涨潮 → 冲冲榜</h2><p>去掉涨水，改成赛跑：从沙滩出发沿赛道绕山三圈冲上山顶，按到达先后计分（第 1 名 10 分起，依次递减，乘回合倍数）；第一个人到达后其他人只剩 30 秒；掉进海里会回到最后站过的平台。陪练重写了爬山的走法（会跳缺口、躲扫杆、跟着移动平台跳、掉下后接着爬），一局里能爬过两三圈，偶尔能冲到山顶；闪烁地砖和大风横梁对陪练仍然很难。</p>{table(summit)}
<h2>水池声音</h2><p>原因：在水里走路时普通脚步声被关掉了，V68 加的划水声又是低频噪声（120–900 Hz），笔记本扬声器几乎放不出来。现在在水里走会按脚步节奏播放新的「哗啦」水中脚步声（4 种，中高频），跳进水里仍是入水声。</p>{table(water)}
<h2>超市商品贴图</h2><p>货架上每格原来是约 18 个低面数商品模型，现在改成一张画好的商品贴图（不同颜色的包装、通用商品名，不是真实品牌），商品之间透明、后面是深色衬底。同一张超市地图的实测（V68 发布包 vs 现在）：</p>
<table><tr><th></th><th>之前</th><th>现在</th></tr>
<tr><td>场景三角形（绘制量）</td><td>{cost["tris"][0]:,}</td><td>{cost["tris"][1]:,}</td></tr>
<tr><td>模型顶点（去重）</td><td>{cost["unique_verts"][0]:,}</td><td>{cost["unique_verts"][1]:,}</td></tr>
<tr><td>模型显存</td><td>{mb(cost["mesh_bytes"][0])}</td><td>{mb(cost["mesh_bytes"][1])}</td></tr>
<tr><td>贴图显存</td><td>{mb(cost["tex_bytes"][0])}</td><td>{mb(cost["tex_bytes"][1])}</td></tr>
<tr><td>合计</td><td>{mb(cost["total"][0])}</td><td>{mb(cost["total"][1])}</td></tr></table>
<p>合计比之前略低（贴图用 GPU 压缩格式，同时把货架隔板、价签这些薄件去掉了不必要的细分），三角形少了约三成。</p>
<h2>电视彩蛋</h2><p>彩蛋本身是正常的（测试里三段视频按顺序播放、每回合各一次）。没出现的原因是概率偏低：原来开电视后要等 8 秒，之后每秒只有 8% 的机会，等 30 秒还有约 16% 的概率一次都不出。现在开电视 4 秒后每秒 20%，并且最晚 16 秒左右一定出现（测试 20 次：4–16 秒，平均 9 秒）；两段之间的间隔也从 10 秒缩到 8 秒。</p>
<h2>通用地图的随机概率</h2><p>原来是每回合在「能玩这个模式的地图」里随便挑，能玩三种模式的地图（乐园、烧烤摊、游戏厅、超市）出现得多，只能玩一种模式的网吧很少出现。现在按整局来抽，保证每张通用地图出现在一局里的概率相同（模拟 40,000 局）：</p>
<table><tr><th>地图</th><th>原来每局出现</th><th>现在每局出现</th></tr>{rates}</table>
<h2>截图</h2><div class="grid">{''.join(fig(p, c) for p, c in imgs)}</div></main></body></html>'''
(dst / '报告.html').write_text(page, encoding='utf-8'); print('REPORT_V69', len(imgs))
