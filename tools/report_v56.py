from pathlib import Path
import json, shutil, html
R = Path(r"<PROJECT_DIR>"); W = R.parent
cap = R / 'captures/maps_v35'; dst = W / '地图重制检查V56'; (dst / '新版V56').mkdir(parents=True, exist_ok=True)
shots = [(R / 'assets/loading/ice_plaza.jpg', '除除冰专属地图：一整片八角形冰面浮在冰湖上'), (cap / 'ice_plaza_field_eye.png', '站在冰面上的视角'),
         (cap / 'ice_plaza_overview.png', '俯视'), (cap / 'ice_plaza_corner.png', '切掉的冰面四角')]
imgs = []
for src, c in shots:
    if src.exists():
        name = src.name if src.suffix == '.png' else 'ice_plaza_loading.jpg'; shutil.copy2(src, dst / '新版V56' / name); imgs.append((f'新版V56/{name}', c))
melt = json.loads((cap / 'ice_melt.json').read_text(encoding='utf-8'))
ZH = {'one big octagonal layer of ice (284 tiles)': '一整层八角形冰面（284 块）', 'mode 7 is now 踩踩冰; 除除冰 is mode 8 on its own map': '原「除除冰」改名「踩踩冰」；新「除除冰」有专属地图',
      '3-second countdown holds everyone still': '开局 3 秒倒计时，不能动、冰不碎', 'after the countdown a first wave of a few tiles cracks; standing does not': '倒计时后第一批只有几块冰开始裂；站着不会让冰裂',
      'a cracking tile holds for 2.5 s, then gives way': '开始裂的冰 2.5 秒后才碎', 'a player on breaking ice falls into the lake and is out (spectating)': '站在要碎的冰上会掉进冰湖、本轮淘汰观战',
      'waves grow from a few scattered tiles to big clumps, coming faster': '前期零星分散、后期又多又集中，间隔越来越短', 'cracking and broken tiles reach peers': '冰裂和碎冰同步给联机玩家',
      'bots dodge the cracking ice through a real round': '陪练会躲开要碎的冰'}
ok = lambda b: '<span class="ok">通过</span>' if b else '<span class="bad">未通过</span>'
table = ''.join(f'<tr><td>{html.escape(ZH.get(r["label"], r["label"]))}</td><td>{ok(r["ok"])}</td><td>{html.escape(r["data"][:120])}</td></tr>' for r in melt)
fig = lambda p, c: f'<figure><img src="{p}" loading="lazy"><figcaption>{c}</figcaption></figure>'
page = f'''<!doctype html><html lang="zh"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>除除冰 V56</title>
<style>:root{{--bg:#141619;--panel:#1d2024;--text:#e7e3d8;--muted:#9a978f;--ok:#8fd19e;--bad:#e88e7a;--line:#2b2f34}}*{{box-sizing:border-box}}body{{margin:0;background:var(--bg);color:var(--text);font:15px/1.65 "Microsoft YaHei",sans-serif}}
main{{max-width:1240px;margin:0 auto;padding:32px 16px 72px}}h2{{margin-top:40px}}.grid{{display:grid;grid-template-columns:1fr 1fr;gap:10px}}figure{{margin:0;background:var(--panel);border-radius:8px;overflow:hidden}}figure img{{width:100%;display:block}}figcaption{{padding:5px 12px 8px;font-size:13px;color:var(--muted)}}
table{{border-collapse:collapse;width:100%}}td,th{{border-bottom:1px solid var(--line);padding:6px 10px;text-align:left;font-size:14px}}.ok{{color:var(--ok)}}.bad{{color:var(--bad)}}@media(max-width:700px){{.grid{{grid-template-columns:1fr}}}}</style></head><body><main>
<h1>V56 — 「除除冰」改名「踩踩冰」，新模式「除除冰」</h1>
<h2>检查</h2><table><tr><th>项目</th><th>结果</th><th>数据</th></tr>{table}</table>
<h2>截图</h2><div class="grid">{''.join(fig(p, c) for p, c in imgs)}</div></main></body></html>'''
(dst / '除除冰.html').write_text(page, encoding='utf-8'); print('REPORT_V56', all(r['ok'] for r in melt), len(imgs))
