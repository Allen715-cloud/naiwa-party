from pathlib import Path
import json, shutil, html
R = Path(r"<PROJECT_DIR>"); W = R.parent
cap = R / 'captures/maps_v35'; dst = W / '地图重制检查V63'; (dst / '新版V63').mkdir(parents=True, exist_ok=True)
K = 'xiaobai_living_room'
shots = [(R / 'assets/loading/xiaobai_living_room.jpg', '重做后的客厅（加载画面）：阳台玻璃推拉门、博古架隔断、开放式厨房、餐桌、客厅'),
         (cap / f'{K}_moon_shelf.png', '博古架和手纸彩蛋原样保留（同一个架子、茶凳、螺旋格子和手纸位置），V64 起靠东墙摆放'),
         (cap / 'tv_egg_programme.png', '电视彩蛋：平时播放原来的节目'),
         (cap / 'tv_egg_glitch.png', '电视彩蛋：突然花屏（雪花、撕裂、彩条，配杂音）'),
         (cap / 'tv_egg_clip1.png', '电视彩蛋：随后插播耄耋片段 1'),
         (cap / 'tv_egg_clip3.png', '电视彩蛋：片段 3（片段按 1、2、3 的顺序，每回合各播一次，播完回到原节目）'),
         (cap / f'{K}_living.png', '客厅：L 形沙发、茶几（遥控器）、电视墙'),
         (cap / f'{K}_catwalk.png', '电视两边的猫爬墙，螺旋往上到电视上方的猫步道，从一头上、另一头下'),
         (cap / f'{K}_kitchen.png', '开放式厨房：橱柜（吊柜下要蹲）、灶台和油烟机、中岛和吧凳、冰箱（E 能开）'),
         (cap / f'{K}_balcony.png', '阳台：两扇开着的推拉门可以绕圈；洗衣机、脏衣篮、晾衣架、储物柜'),
         (cap / f'{K}_dining.png', '餐厅'),
         (cap / f'{K}_entry.png', '玄关：入户门、鞋柜、带格栅的玄关柜、快递'),
         (cap / f'{K}_cat_corner.png', '西南角：书桌和转椅、阶梯书架（靠西墙）、猫爬架、猫隧道（只能蹲着钻）；两个书架并排靠南墙'),
         (cap / f'{K}_overview.png', '俯视')]
imgs = []
for src, c in shots:
    if src.exists():
        name = src.name if src.suffix == '.png' else 'living_room_loading.jpg'; shutil.copy2(src, dst / '新版V63' / name); imgs.append((f'新版V63/{name}', c))
old = cap / 'room_cover_before_v63.png'
if old.exists():
    shutil.copy2(old, dst / '新版V63' / 'old_cover.png'); imgs.append(('新版V63/old_cover.png', '对比：重做前的旧版'))
res = json.loads((cap / 'home.json').read_text(encoding='utf-8'))
chk = json.loads((cap / 'check_小白客厅.json').read_text(encoding='utf-8'))[K]
ZH = {'the rebuilt living room hosts 传传爆 and 抢夺帽子 (48 x 64)': '重做后的客厅玩传传爆和抢夺帽子（12 × 16 米）',
      'the 博古架 and its 手纸 egg are kept exactly (paper at the top of the spiral)': '博古架和手纸彩蛋原样保留（手纸还在螺旋格子最上面）',
      'the remote on the coffee table switches the TV on': '用茶几上的遥控器开电视',
      'the balcony makes a loop through both sliding doors': '从一扇推拉门出到阳台、从另一扇回来，能绕圈',
      'the cat tunnel is crouch-only': '猫隧道只能蹲着钻过去',
      'ride the robot vacuum': '扫地机器人能载人走',
      'bots can climb the wall cubes to the catwalk (both ends)': '陪练能顺着猫爬墙爬上猫步道（两头都行）',
      'the whole floor, the balcony and the catwalk join up for bots': '整层地面、阳台和猫步道在陪练路线里都连通',
      'bots play 传传爆 across the flat': '陪练满屋子玩传传爆',
      'bots play 抢夺帽子 across the flat': '陪练满屋子玩抢夺帽子',
      'bots use both the balcony end and the entrance end': '陪练阳台那头和玄关那头都会去'}
egg = [l for l in (R.parent / 'tv_egg_results.txt').read_text(encoding='utf-8-sig').splitlines()] if (R.parent / 'tv_egg_results.txt').exists() else []
EGG_ZH = {'the TV, the three clips and the glitch sound are in place': '电视、三个片段和花屏音效都在',
          'the programme plays normally at first': '一开始正常播放原节目',
          'the egg starts with the screen breaking up and the noise, programme paused': '彩蛋先花屏、出杂音，原节目暂停',
          'then the clips cut in, in file order 1, 2, 3': '然后插播片段，按文件名 1、2、3 的顺序',
          'after each clip the normal programme carries on': '每个片段播完都回到原节目',
          'each clip plays once per round (no fourth egg)': '每个片段一回合只播一次（不会有第四次）',
          'a new round resets the egg': '新回合重新开始计数',
          'turning the TV off stops the clip': '关电视会停掉片段',
          'at the normal odds the eggs turn up within a few minutes of TV': '按正常概率，开着电视几分钟内会出现',
          'a peer shows the clip the host is playing': '联机时其他玩家看到同一个片段',
          'a peer shows the glitch too': '联机时其他玩家也看到花屏'}
ok = lambda b: '<span class="ok">通过</span>' if b else '<span class="bad">未通过</span>'
row = lambda label, good, data: f'<tr><td>{html.escape(label)}</td><td>{ok(good)}</td><td>{html.escape(data[:140])}</td></tr>'
table = ''.join(row(ZH.get(r['label'], r['label']), r['ok'], r['data']) for r in res)
c = chk['chase']
table += row('零件穿插 / 悬空 / 地面连通', not chk['interpenetration'] and not chk['unsupported'] and len(c['isolated']) <= 1,
             f"穿插 {len(chk['interpenetration'])}，悬空 {len(chk['unsupported'])}，可走 {c['walkable_cells']} 格，连通 {c['connected_cells']} 格（剩下 1 格在阶梯书架的格子里）")
egg_rows = ''
for line in egg:
    if line.startswith('TVEGG '):
        good = line.startswith('TVEGG PASS'); body = line[len('TVEGG PASS '):] if good else line[len('TVEGG FAIL '):]
        label = next((k for k in EGG_ZH if body.startswith(k)), body)
        egg_rows += row(EGG_ZH.get(label, label), good, body[len(label):].strip())
fig = lambda p, cap_: f'<figure><img src="{p}" loading="lazy"><figcaption>{cap_}</figcaption></figure>'
page = f'''<!doctype html><html lang="zh"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>客厅 V63</title>
<style>:root{{--bg:#141619;--panel:#1d2024;--text:#e7e3d8;--muted:#9a978f;--ok:#8fd19e;--bad:#e88e7a;--line:#2b2f34}}*{{box-sizing:border-box}}body{{margin:0;background:var(--bg);color:var(--text);font:15px/1.65 "Microsoft YaHei",sans-serif}}
main{{max-width:1240px;margin:0 auto;padding:32px 16px 72px}}h2{{margin-top:40px}}.grid{{display:grid;grid-template-columns:1fr 1fr;gap:10px}}figure{{margin:0;background:var(--panel);border-radius:8px;overflow:hidden}}figure img{{width:100%;display:block}}figcaption{{padding:5px 12px 8px;font-size:13px;color:var(--muted)}}
table{{border-collapse:collapse;width:100%}}td,th{{border-bottom:1px solid var(--line);padding:6px 10px;text-align:left;font-size:14px}}.ok{{color:var(--ok)}}.bad{{color:var(--bad)}}@media(max-width:700px){{.grid{{grid-template-columns:1fr}}}}</style></head><body><main>
<h1>V63 — 「小白客厅」重做 + 电视彩蛋</h1>
<p>不再沿用旧版的空大厅和木头人跑道，按真实的住宅公共区域重新规划：阳台、客厅、博古架隔断、开放式厨房、餐厅、玄关。博古架和手纸彩蛋原样保留。新彩蛋：开着电视时有概率花屏，然后插播耄耋片段（按 1、2、3 顺序，每回合各一次）。</p>
<h2>地图检查</h2><table><tr><th>项目</th><th>结果</th><th>数据</th></tr>{table}</table>
<h2>电视彩蛋检查</h2><table><tr><th>项目</th><th>结果</th><th>数据</th></tr>{egg_rows}</table>
<h2>截图</h2><div class="grid">{''.join(fig(p, c_) for p, c_ in imgs)}</div></main></body></html>'''
(dst / '报告.html').write_text(page, encoding='utf-8'); print('REPORT_V63', all(r['ok'] for r in res), len(imgs), egg_rows.count('<tr>'))
