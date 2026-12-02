"""地图重制检查V55/小超市与除除冰.html: the new 小超市 map, the 除除冰 mode and its winter map."""
from pathlib import Path
import json, shutil, html, os
R = Path(__file__).resolve().parents[1]
W = R.parent
cap = R / 'captures/maps_v35'
tmp = Path(os.environ['TEMP'])
dst = W / '地图重制检查V55'
(dst / '新版V55').mkdir(parents=True, exist_ok=True)
shots = [(tmp / 'v55_countdown.png', '除除冰开局：3 秒倒计时，所有人原地不动；右手拿着雪球，右下角「雪球 ∞」'),
         (tmp / 'v55_hand.png', '倒计时结束：可以跑、跳、扔雪球；脚下踩过的冰开始裂'),
         (tmp / 'v55_crack.png', '要碎的冰面：变深蓝、白色裂纹铺开并抖动，两秒后碎掉'),
         (R / 'assets/loading/ice_field.jpg', '冬季专属地图：三层冰面浮在冰湖上，四周雪地、松树、木屋、雪人'),
         (cap / 'ice_field_overview.png', '冬季地图俯视'), (cap / 'ice_field_under.png', '下层冰面'),
         (cap / 'mini_mart_aisles.png', '小超市：三排货架横在跑道上，过道错开'), (cap / 'mini_mart_checkout.png', '收银台和购物篮台阶（速递收货点之一）'),
         (cap / 'mini_mart_coolers.png', '饮料冷柜和冰柜（冷柜下层饮料可以喝）'), (cap / 'mini_mart_overview.png', '小超市俯视'),
         (cap / 'mini_mart_entrance.png', '入口自动门'), (cap / 'mini_mart_freezers.png', '冰柜和纸箱台阶')]
imgs = []
for src, c in shots:
    if src.exists():
        name = src.name if src.suffix == '.png' else 'ice_field_loading.jpg'
        shutil.copy2(src, dst / '新版V55' / name); imgs.append((f'新版V55/{name}', c))
ice = json.loads((cap / 'ice.json').read_text(encoding='utf-8'))
store = json.loads((cap / 'check_小超市.json').read_text(encoding='utf-8'))['mini_mart']
winter = json.loads((cap / 'check_雪地冰场.json').read_text(encoding='utf-8'))['ice_field']
physics = json.loads((cap / 'physics.json').read_text(encoding='utf-8'))
ZH = {'three layers of 10 x 10 ice tiles over the lake': '三层冰面，每层 10 × 10 格', '3-second countdown holds everyone still': '开局 3 秒倒计时：不能动、不能跳、冰不会裂',
      'countdown ends with 开始！': '倒计时结束显示「开始！」', 'a stood-on tile cracks, breaks after two seconds, and the player lands on the next layer': '踩过的冰两秒后碎掉，人掉到下一层',
      'a snowball arcs down: a higher throw lands farther': '雪球会下坠：抬高了扔得更远', 'a snowball cracks the tile it hits, which breaks two seconds later': '雪球砸中冰面，两秒后碎掉',
      'a snowball gives a player a light shove': '雪球砸中人是轻微击退', 'the lake eliminates; the last one standing ends the round and wins': '掉进冰湖淘汰；只剩一人时回合结束、他得最高分',
      'cracking and broken tiles reach peers': '冰裂和碎掉的状态同步给所有联机玩家', 'eight rounds play all eight modes; 除除冰 has its own map': '8 回合覆盖全部 8 种模式，除除冰只在专属地图',
      'bots run about, throw snowballs and break the ice': '陪练会跑动、扔雪球、把冰砸碎'}
ok = lambda b: '<span class="ok">通过</span>' if b else '<span class="bad">未通过</span>'
rows = [(ZH.get(r['label'], r['label']), r['ok'], r['data'][:90]) for r in ice]
st, wc = store['chase'], winter['chase']
seg = [r for r in physics['jump_segments'] if r['map'] == '小超市']
rows += [('小超市：零件穿插 / 地面连通 / 孤立区域', not store['interpenetration'] and st['single_connected_floor'] and not st['isolated'], f"穿插 {len(store['interpenetration'])}，可走 {st['walkable_cells']} 格，孤立 {len(st['isolated'])}"),
         ('小超市：木头人视线外可躲的地方', st['hidden_from_guardian_pct'] >= 40, f"{st['hidden_from_guardian_pct']}%"),
         ('小超市：起跑线 / 出生点', not store['start_line_blocked'], f"遮挡 {len(store['start_line_blocked'])}"),
         ('小超市：三条速递路线真实跳跃（拿大包裹）', bool(seg) and all(r['ok'] for r in seg), f"{sum(r['ok'] for r in seg)}/{len(seg)} 段"),
         ('冬季地图：零件穿插', not winter['interpenetration'], f"{len(winter['interpenetration'])} 处")]
table = ''.join(f'<tr><td>{html.escape(a)}</td><td>{ok(b)}</td><td>{html.escape(str(d))}</td></tr>' for a, b, d in rows)
fig = lambda p, c: f'<figure><img src="{p}" loading="lazy"><figcaption>{c}</figcaption></figure>'
page = f'''<!doctype html><html lang="zh"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>小超市与除除冰 V55</title>
<style>:root{{--bg:#141619;--panel:#1d2024;--text:#e7e3d8;--muted:#9a978f;--ok:#8fd19e;--bad:#e88e7a;--line:#2b2f34}}
*{{box-sizing:border-box}}body{{margin:0;background:var(--bg);color:var(--text);font:15px/1.65 "Microsoft YaHei","PingFang SC",sans-serif}}
main{{max-width:1240px;margin:0 auto;padding:32px 16px 72px}}h1{{font-size:28px;margin:0 0 4px}}h2{{font-size:22px;margin:44px 0 8px;padding-top:18px;border-top:1px solid var(--line)}}
.muted{{color:var(--muted)}}.grid{{display:grid;grid-template-columns:1fr 1fr;gap:10px}}
figure{{margin:0;background:var(--panel);border-radius:8px;overflow:hidden}}figure img{{width:100%;display:block}}figcaption{{padding:5px 12px 8px;font-size:13px;color:var(--muted)}}
table{{border-collapse:collapse;width:100%;margin:8px 0}}td,th{{border-bottom:1px solid var(--line);padding:6px 10px;text-align:left;font-size:14px}}th{{color:var(--muted);font-weight:500}}
.ok{{color:var(--ok)}}.bad{{color:var(--bad)}}@media(max-width:700px){{.grid{{grid-template-columns:1fr}}}}</style></head><body><main>
<h1>V55 — 新地图「小超市」+ 新模式「除除冰」</h1><p class="muted">一局 8 回合现在正好把 8 种模式各玩一次。</p>
<h2>检查</h2><table><tr><th>项目</th><th>结果</th><th>数据</th></tr>{table}</table>
<h2>截图</h2><div class="grid">{''.join(fig(p, c) for p, c in imgs)}</div>
</main></body></html>'''
(dst / '小超市与除除冰.html').write_text(page, encoding='utf-8')
print('REPORT_V55', all(r[1] for r in rows), len(imgs))
