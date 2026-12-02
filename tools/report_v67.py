from pathlib import Path
import json, shutil, html
R = Path(r"<PROJECT_DIR>"); W = R.parent
cap = R / 'captures/maps_v35'; dst = W / '地图重制检查V67'; (dst / '新版V67').mkdir(parents=True, exist_ok=True)
K = 'night_cafe'
shots = [(R / 'assets/loading/night_cafe.jpg', '重做后的网吧（加载画面）：中间大厅的电脑排、柱子，远处电竞区'),
         (cap / f'{K}_lobby.png', '大堂（红队出生）：收银台、零食架、饮料冷柜（能喝），三道门进大厅'),
         (cap / f'{K}_hall.png', '电脑大厅：两边背靠背的电脑排，中间过道有三根柱子挡视线'),
         (cap / f'{K}_rows.png', '电脑排（桌子底下可以蹲着钻）'),
         (cap / f'{K}_corridor.png', '西边包间走廊：四个包间，中间有门进大厅；两块易拉宝错开挡住长直线'),
         (cap / f'{K}_booth.png', '包间'),
         (cap / f'{K}_smoking.png', '东边：玻璃吸烟室（一道门）'),
         (cap / f'{K}_toilets.png', '东边：卫生间走廊、沙发、自动售货机'),
         (cap / f'{K}_esports.png', '电竞区（蓝队出生）：舞台和大屏'),
         (cap / f'{K}_team_desk.png', '电竞区的五连座战队桌'),
         (cap / f'{K}_overview.png', '俯视')]
imgs = []
for src, c in shots:
    if src.exists():
        name = src.name if src.suffix == '.png' else 'cafe_loading.jpg'; shutil.copy2(src, dst / '新版V67' / name); imgs.append((f'新版V67/{name}', c))
old = cap / 'cafe_cover_before_v67.png'
if old.exists():
    shutil.copy2(old, dst / '新版V67' / 'old_cover.png'); imgs.append(('新版V67/old_cover.png', '对比：重做前的旧版'))
res = json.loads((cap / 'cafe.json').read_text(encoding='utf-8'))
chk = json.loads((cap / 'check_通宵网吧.json').read_text(encoding='utf-8'))[K]
ZH = {'the rebuilt net cafe hosts 谁是狙神 (56 x 72)': '重做后的网吧玩谁是狙神（14 × 18 米）',
      'the west corridor runs from the lobby to the esports area': '西边包间走廊从大堂通到电竞区',
      'the centre aisle runs from the lobby to the esports area': '中间过道从大堂通到电竞区',
      'the east lane runs from the lobby to the esports area': '东边（吸烟室、卫生间那条路）从大堂通到电竞区',
      'doorways join the corridor and the east lane to the hall': '包间走廊和东边都有门通进大厅',
      'no red spawn can see a blue spawn': '红队任何出生点都看不到蓝队出生点（不会开局对狙）',
      'teams start at opposite ends (lobby / esports area)': '两队分别从大堂和电竞区出生，前后对称',
      'the drinks fridge still holds 12 drinkable bottles': '饮料冷柜还是 12 瓶能喝',
      'lobby, hall, corridor, east lane and esports area join up for bots': '大堂、大厅、走廊、东边和电竞区在陪练路线里都连通',
      'bots play 谁是狙神 rounds in the net cafe': '陪练在网吧里打了 3 局谁是狙神'}
ok = lambda b: '<span class="ok">通过</span>' if b else '<span class="bad">未通过</span>'
row = lambda label, good, data: f'<tr><td>{html.escape(label)}</td><td>{ok(good)}</td><td>{html.escape(data[:160])}</td></tr>'
table = ''.join(row(ZH.get(r['label'], r['label']), r['ok'], r['data']) for r in res)
c = chk['chase']
table += row('零件穿插 / 悬空 / 地面连通', not chk['interpenetration'] and not chk['unsupported'] and not c['isolated'],
             f"穿插 {len(chk['interpenetration'])}，悬空 {len(chk['unsupported'])}，可走 {c['walkable_cells']} 格，连通 {c['connected_cells']} 格")
fig = lambda p, cap_: f'<figure><img src="{p}" loading="lazy"><figcaption>{cap_}</figcaption></figure>'
page = f'''<!doctype html><html lang="zh"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>网吧 V67</title>
<style>:root{{--bg:#141619;--panel:#1d2024;--text:#e7e3d8;--muted:#9a978f;--ok:#8fd19e;--bad:#e88e7a;--line:#2b2f34}}*{{box-sizing:border-box}}body{{margin:0;background:var(--bg);color:var(--text);font:15px/1.65 "Microsoft YaHei",sans-serif}}
main{{max-width:1240px;margin:0 auto;padding:32px 16px 72px}}h2{{margin-top:40px}}.grid{{display:grid;grid-template-columns:1fr 1fr;gap:10px}}figure{{margin:0;background:var(--panel);border-radius:8px;overflow:hidden}}figure img{{width:100%;display:block}}figcaption{{padding:5px 12px 8px;font-size:13px;color:var(--muted)}}
table{{border-collapse:collapse;width:100%}}td,th{{border-bottom:1px solid var(--line);padding:6px 10px;text-align:left;font-size:14px}}.ok{{color:var(--ok)}}.bad{{color:var(--bad)}}@media(max-width:700px){{.grid{{grid-template-columns:1fr}}}}</style></head><body><main>
<h1>V67 — 「通宵网吧」重做</h1>
<p>这张图只玩谁是狙神，所以按真实的网咖布局、照团队对战地图的思路规划：两头是两队出生的大堂和电竞区，中间三条路（包间走廊、电脑大厅中间过道、吸烟室和卫生间那一侧），掩体多，出生点之间互相看不到。</p>
<h2>检查</h2><table><tr><th>项目</th><th>结果</th><th>数据</th></tr>{table}</table>
<h2>截图</h2><div class="grid">{''.join(fig(p, c_) for p, c_ in imgs)}</div></main></body></html>'''
(dst / '报告.html').write_text(page, encoding='utf-8'); print('REPORT_V67', all(r['ok'] for r in res), len(imgs))
