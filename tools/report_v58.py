from pathlib import Path
import json, shutil, html
R = Path(r"<PROJECT_DIR>"); W = R.parent
cap = R / 'captures/maps_v35'; dst = W / '地图重制检查V58'; (dst / '新版V58').mkdir(parents=True, exist_ok=True)
shots = [(R / 'assets/loading/yomi_shrine.jpg', '木头人专属地图：彼岸参道（加载画面）。千本鸟居长廊尽头是半沉的神社，守卫回头时天上的巨眼睁开、黑水里升起触手'),
         (cap / 'yomi_shrine_start_eye.png', '起点渡口看出去：两条鸟居长廊、鬼火、飘落的纸钱'),
         (cap / 'yomi_shrine_torii.png', '千本鸟居长廊里：贴着柱子躲'),
         (cap / 'yomi_shrine_figures.png', '彼岸花田：孙笑川表情包造型的石像（只用脸和素色立领外套，无勋章、绶带、佩刀）和纸扎人'),
         (cap / 'yomi_shrine_field.png', '彼岸花田的三排掩体：石像、纸扎人、石灯笼、墓碑'),
         (cap / 'yomi_shrine_river.png', '三途川浅滩：两条踏石路，水里的大石头能躲；蹚水只会变慢'),
         (cap / 'yomi_shrine_shrine.png', '终点：大鸟居后、神社石阶下；守卫坐在神座上'),
         (cap / 'yomi_shrine_guardian_view.png', '守卫的视角：能看见整条参道，掩体后面看不见'),
         (cap / 'yomi_shrine_overview.png', '俯视')]
imgs = []
for src, c in shots:
    if src.exists():
        name = src.name if src.suffix == '.png' else 'yomi_shrine_loading.jpg'; shutil.copy2(src, dst / '新版V58' / name); imgs.append((f'新版V58/{name}', c))
res = json.loads((cap / 'shrine.json').read_text(encoding='utf-8'))
ZH = {'木头人 plays only on its own map (and the map hosts nothing else)': '木头人以后只在这张专属地图上玩，这张图也不玩别的模式',
      'the guardian sits in the hall (raised 3.2), the finish line is at the foot of its steps': '守卫坐在神社里（高出地面 0.8 米），终点线在神社石阶下',
      'all twelve start slots are on the ferry landing': '12 个起点位置都在渡口栈桥上',
      "behind cover the guardian can't see you move; in the open it can": '躲在石像、纸扎人、鸟居柱子、石灯笼、河里大石头后面移动不会被发现；空地上会被发现',
      'wading through the shallows is slow (about half speed) and never eliminates': '蹚浅滩只有一半左右的速度，不会淘汰',
      'the banks slope, so you walk straight out of the water': '河岸是斜坡，可以直接走上岸',
      'a hop takes you from stone to stone; walking off one only drops you into the water': '踏石之间跳一下就过去；没跳直接走下去只会掉进浅滩',
      'the sky eye opens and the tentacles rise while it watches, then close and sink; no colliders': '守卫盯人时天上的眼睛睁开、触手升起，转回去就闭眼、沉下；触手没有碰撞，不会伤人',
      'bots get through the torii, the lily field and the shallows to the finish': '陪练能穿过鸟居、花田和浅滩到达终点（真实一回合）'}
ok = lambda b: '<span class="ok">通过</span>' if b else '<span class="bad">未通过</span>'
table = ''.join(f'<tr><td>{html.escape(ZH.get(r["label"], r["label"]))}</td><td>{ok(r["ok"])}</td><td>{html.escape(r["data"][:140])}</td></tr>' for r in res)
fig = lambda p, c: f'<figure><img src="{p}" loading="lazy"><figcaption>{c}</figcaption></figure>'
page = f'''<!doctype html><html lang="zh"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>木头人 V58</title>
<style>:root{{--bg:#141619;--panel:#1d2024;--text:#e7e3d8;--muted:#9a978f;--ok:#8fd19e;--bad:#e88e7a;--line:#2b2f34}}*{{box-sizing:border-box}}body{{margin:0;background:var(--bg);color:var(--text);font:15px/1.65 "Microsoft YaHei",sans-serif}}
main{{max-width:1240px;margin:0 auto;padding:32px 16px 72px}}h2{{margin-top:40px}}.grid{{display:grid;grid-template-columns:1fr 1fr;gap:10px}}figure{{margin:0;background:var(--panel);border-radius:8px;overflow:hidden}}figure img{{width:100%;display:block}}figcaption{{padding:5px 12px 8px;font-size:13px;color:var(--muted)}}
table{{border-collapse:collapse;width:100%}}td,th{{border-bottom:1px solid var(--line);padding:6px 10px;text-align:left;font-size:14px}}.ok{{color:var(--ok)}}.bad{{color:var(--bad)}}@media(max-width:700px){{.grid{{grid-template-columns:1fr}}}}</style></head><body><main>
<h1>V58 — 木头人专属地图「彼岸参道」</h1>
<p>克苏鲁 + 阴间 + 日系：渡口出发，穿过千本鸟居、彼岸花田和三途川浅滩，终点在半沉的神社前。地藏像和纸扎人都换成了你给的孙笑川表情包造型。全图没有任何皇室或军国主义标志。触手和巨眼只是演出，不伤人；纸扎人不会动。</p>
<h2>检查</h2><table><tr><th>项目</th><th>结果</th><th>数据</th></tr>{table}</table>
<h2>截图</h2><div class="grid">{''.join(fig(p, c) for p, c in imgs)}</div></main></body></html>'''
(dst / '木头人.html').write_text(page, encoding='utf-8'); print('REPORT_V58', all(r['ok'] for r in res), len(imgs))
