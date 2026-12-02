from pathlib import Path
import json, shutil, html
R = Path(r"<PROJECT_DIR>"); W = R.parent
cap = R / 'captures'; dst = W / '冰面模式检查V70'; (dst / '图').mkdir(parents=True, exist_ok=True)
shutil.copy2(cap / 'v70/melt_waves.png', dst / '图/melt_waves.png')
load = lambda n: json.loads((cap / 'maps_v35' / n).read_text(encoding='utf-8'))
ok = lambda b: '<span class="ok">通过</span>' if b else '<span class="bad">未通过</span>'
table = lambda rows: '<table><tr><th>项目</th><th>结果</th><th>数据</th></tr>' + ''.join(f'<tr><td>{html.escape(r["label"])}</td><td>{ok(r["ok"])}</td><td>{html.escape(r["data"][:170])}</td></tr>' for r in rows) + '</table>'
page = f'''<!doctype html><html lang="zh"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>V70 冰面模式</title>
<style>:root{{--bg:#141619;--panel:#1d2024;--text:#e7e3d8;--muted:#9a978f;--ok:#8fd19e;--bad:#e88e7a;--line:#2b2f34}}*{{box-sizing:border-box}}body{{margin:0;background:var(--bg);color:var(--text);font:15px/1.65 "Microsoft YaHei",sans-serif}}
main{{max-width:1200px;margin:0 auto;padding:32px 16px 72px}}h2{{margin-top:36px}}figure{{margin:0;background:var(--panel);border-radius:8px;overflow:hidden}}figure img{{width:100%;display:block}}figcaption{{padding:5px 12px 8px;font-size:13px;color:var(--muted)}}
table{{border-collapse:collapse;width:100%}}td,th{{border-bottom:1px solid var(--line);padding:6px 10px;text-align:left;font-size:14px}}.ok{{color:var(--ok)}}.bad{{color:var(--bad)}}</style></head><body><main>
<h1>V70 — 除除冰 / 踩踩冰</h1>
<h2>除除冰：后期不再挤成方块</h2>
<p>原来每一波是选一个中心，把周围一圈（正方形范围）全部弄碎，所以后期是一整块规则的方形。现在每一波分成几小片，每片从一块冰开始、随机往旁边长（左右前后比斜角更容易），一片里不允许出现 2×2 的整块；同一波的几片之间至少隔开几格，后期有时会从玩家脚边开始。整体还是从「少而分散」到「多而成片」：开局每波约 3 块单独的冰，最后每波约 12 块、分成 3～4 小片，每片最多 4～5 块。</p>
<figure><img src="图/melt_waves.png"><figcaption>同一局里四个时间点的一波（俯视）：浅色 = 冰，深色 = 已经碎了，橙色 = 这一波要碎的冰。从左到右：开局、1/3、2/3、快结束。</figcaption></figure>
{table(load('ice_melt.json'))}
<h2>踩踩冰：雪球砸中立刻碎</h2><p>被雪球砸中的冰当场碎掉，没有两秒延迟（站在上面不会碎，这一点不变）。冰面大小：踩踩冰一层是 10×10 = 100 块，除除冰是 284 块，一层只有除除冰的约 35%，已经比除除冰小很多，这次没改动大小，加了测试保证以后也一直更小。</p>
{table(load('ice.json'))}
</main></body></html>'''
(dst / '报告.html').write_text(page, encoding='utf-8'); print('REPORT_V70')
