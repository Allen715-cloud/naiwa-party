from pathlib import Path
import json, shutil, html
R = Path(r"<PROJECT_DIR>"); W = R.parent
cap = R / 'captures/maps_v35'; dst = W / '地图重制检查V60'; (dst / '新版V60').mkdir(parents=True, exist_ok=True)
shots = [(R / 'assets/loading/frog_bathhouse.jpg', '重做后的洗浴中心（加载画面）：两层挑空的大池厅，二楼一圈玻璃回廊，滑梯从二楼直通大池'),
         (cap / 'frog_bathhouse_lobby.png', '一楼大堂：双层挑高、水晶吊灯、红地毯、大理石墙裙和金线，正对通往池厅的走廊'),
         (cap / 'frog_bathhouse_stairs.png', '大堂两侧的大理石大楼梯（红地毯、金扶手），上二楼'),
         (cap / 'frog_bathhouse_pool_hall.png', '大池厅：下沉大池和大笑的奶蛙喷泉、罗马柱、天窗；滑梯出口抬高，池里能从下面走过'),
         (cap / 'frog_bathhouse_gallery.png', '从二楼回廊看池厅'),
         (cap / 'frog_bathhouse_hot_pools.png', '东侧热水池（冒蒸汽）和漩涡池（水流会把人带着转）'),
         (cap / 'frog_bathhouse_lockers.png', '更衣室：三个门（大堂、池厅、走廊），柜子之间绕圈追'),
         (cap / 'frog_bathhouse_sauna.png', '汗蒸房：三层木台阶、炉子冒蒸汽，三个门'),
         (cap / 'frog_bathhouse_rest_hall.png', '二楼休息大厅：躺椅对着电视墙'),
         (cap / 'frog_bathhouse_buffet.png', '二楼自助餐'),
         (cap / 'frog_bathhouse_game_room.png', '二楼棋牌和乒乓球'),
         (cap / 'frog_bathhouse_slide.png', '滑梯'),
         (cap / 'frog_bathhouse_overview.png', '俯视（去掉外墙和屋顶）')]
imgs = []
for src, c in shots:
    if src.exists():
        name = src.name if src.suffix == '.png' else 'frog_bathhouse_loading.jpg'; shutil.copy2(src, dst / '新版V60' / name); imgs.append((f'新版V60/{name}', c))
res = json.loads((cap / 'spa.json').read_text(encoding='utf-8'))
ZH = {'the rebuilt bathhouse hosts 传传爆 and 抢夺帽子 (64 x 80, two floors)': '重做后的洗浴中心玩传传爆和抢夺帽子（16 × 20 米，两层）',
      'up one grand staircase, all the way round the first-floor ring, down the other': '从一边大楼梯上二楼、沿回廊绕一整圈、从另一边大楼梯下来',
      'the water slide drops you from the gallery into the big pool': '滑梯几秒钟就把人从二楼送进大池',
      'wading is slow; the pool ramps take you back out': '在池里蹚水变慢；池边的坡道能直接走上来',
      "the swirl pool's current carries you round": '漩涡池的水流会带着人转',
      'locker rooms and the corridor join the lobby and the hall in loops': '更衣室和走廊把大堂和池厅连成可以绕圈的环',
      'bots chase across both floors (传传爆)': '陪练会上下两层追跑（传传爆）',
      'bots chase across both floors (抢夺帽子)': '陪练会上下两层追跑（抢夺帽子）'}
ok = lambda b: '<span class="ok">通过</span>' if b else '<span class="bad">未通过</span>'
table = ''.join(f'<tr><td>{html.escape(ZH.get(r["label"], r["label"]))}</td><td>{ok(r["ok"])}</td><td>{html.escape(r["data"][:140])}</td></tr>' for r in res)
fig = lambda p, c: f'<figure><img src="{p}" loading="lazy"><figcaption>{c}</figcaption></figure>'
page = f'''<!doctype html><html lang="zh"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>洗浴中心 V60</title>
<style>:root{{--bg:#141619;--panel:#1d2024;--text:#e7e3d8;--muted:#9a978f;--ok:#8fd19e;--bad:#e88e7a;--line:#2b2f34}}*{{box-sizing:border-box}}body{{margin:0;background:var(--bg);color:var(--text);font:15px/1.65 "Microsoft YaHei",sans-serif}}
main{{max-width:1240px;margin:0 auto;padding:32px 16px 72px}}h2{{margin-top:40px}}.grid{{display:grid;grid-template-columns:1fr 1fr;gap:10px}}figure{{margin:0;background:var(--panel);border-radius:8px;overflow:hidden}}figure img{{width:100%;display:block}}figcaption{{padding:5px 12px 8px;font-size:13px;color:var(--muted)}}
table{{border-collapse:collapse;width:100%}}td,th{{border-bottom:1px solid var(--line);padding:6px 10px;text-align:left;font-size:14px}}.ok{{color:var(--ok)}}.bad{{color:var(--bad)}}@media(max-width:700px){{.grid{{grid-template-columns:1fr}}}}</style></head><body><main>
<h1>V60 — 「奶蛙洗浴中心」重做</h1>
<p>不再沿用旧地图的单间大厅和木头人跑道、速递台阶，按真实的大型洗浴中心重新规划，专为传传爆和抢夺帽子设计：两层楼、两部大楼梯、二楼回廊绕池厅一圈、滑梯直通大池，各区域都有多个门连成环，方便追和躲。</p>
<h2>检查</h2><table><tr><th>项目</th><th>结果</th><th>数据</th></tr>{table}</table>
<h2>截图</h2><div class="grid">{''.join(fig(p, c) for p, c in imgs)}</div></main></body></html>'''
(dst / '洗浴中心.html').write_text(page, encoding='utf-8'); print('REPORT_V60', all(r['ok'] for r in res), len(imgs))
