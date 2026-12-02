from pathlib import Path
import json, shutil, html
R = Path(r"<PROJECT_DIR>"); W = R.parent
cap = R / 'captures/maps_v35'; dst = W / '地图重制检查V65'; (dst / '新版V65').mkdir(parents=True, exist_ok=True)
shots = [(R / 'assets/loading/arcade.jpg', '重做后的电玩城（加载画面）：娃娃机通道、中间的巨型娃娃机、右边赛车区'),
         (cap / 'arcade_action_crane.png', '巨型娃娃机在运作：爪子把里面的玩家抓起来，送到出奖口丢出去'),
         (cap / 'arcade_action_moles.png', '打地鼠：按 E 后地鼠从洞里冒出来，站在洞上会被顶飞'),
         (cap / 'arcade_action_boxing.png', '拳击机：按 E 后沙袋连打三下，站在前面会被打飞'),
         (cap / 'arcade_action_hoops.png', '投篮机：按 E 后篮球从篮筐那头顺着球道滚下来，会撞人'),
         (cap / 'arcade_action_coins.png', '推币机：按 E 后硬币从出币口洒出来（推板一直在来回推）'),
         (cap / 'arcade_claw_aisles.png', '娃娃机通道：两排背靠背的娃娃机岛，按 E 会喷出奖品球'),
         (cap / 'arcade_giant_crane.png', '巨型娃娃机：前面有门可以走进去，里面有娃娃堆可以躲；右前角是出奖口'),
         (cap / 'arcade_racing.png', '赛车区：屏幕一直在播，按 E 开一局座椅会颠'),
         (cap / 'arcade_sports.png', '运动区：投篮机、拳击机'),
         (cap / 'arcade_dance_hockey.png', '跳舞机和气垫球'),
         (cap / 'arcade_moles.png', '打地鼠机（能从操作台跳上桌面）'),
         (cap / 'arcade_vr.png', 'VR 转盘（会转，能站上去）和弹射台'),
         (cap / 'arcade_entrance.png', '入口：兑币机、兑奖台（按 E 会弹出娃娃）、大头贴（按 E 闪光拍照）'),
         (cap / 'arcade_fight_row.png', '格斗机（屏幕在播）'),
         (cap / 'arcade_overview.png', '俯视')]
imgs = []
for src, c in shots:
    if src.exists():
        name = src.name if src.suffix == '.png' else 'arcade_loading.jpg'; shutil.copy2(src, dst / '新版V65' / name); imgs.append((f'新版V65/{name}', c))
old = cap / 'arcade_cover_before_v65.png'
if old.exists():
    shutil.copy2(old, dst / '新版V65' / 'old_cover.png'); imgs.append(('新版V65/old_cover.png', '对比：重做前的旧版'))
res = json.loads((cap / 'arcade.json').read_text(encoding='utf-8'))
chk = json.loads((cap / 'check_电玩城.json').read_text(encoding='utf-8'))['arcade']
ZH = {'the rebuilt arcade hosts 传传爆, 谁是狙神 and 抢夺帽子 (56 x 72)': '重做后的电玩城玩传传爆、谁是狙神和抢夺帽子（14 × 18 米）',
      'every machine is wired up': '所有机器都接上了（娃娃机 20、投篮 4、拳击 2、推币 2、兑币 2、兑奖台 1、大头贴 2、赛车 3、格斗 6、打地鼠 2、气垫球 2、跳舞机 2、巨型娃娃机 1）',
      "pressing E at every machine's button starts it": '每台机器按 E 都能启动',
      'claw machine: prize balls fly out': '娃娃机：喷出奖品球',
      'basketball machine: balls roll down the lane to the front': '投篮机：篮球顺着球道滚到前面',
      'coin pusher: coins come out': '推币机：洒出硬币',
      'token machine: coins come out': '兑币机：吐出游戏币',
      'prize counter: plushs come out': '兑奖台：弹出娃娃',
      'boxing machine: the bag swings out and knocks you away': '拳击机：沙袋打出来把人打飞',
      'photo booth: the camera flashes three times': '大头贴：闪光三次',
      'racing simulator: the seats jolt during a race': '赛车：开局后座椅会颠',
      'whack-a-mole: a mole popping up under you launches you': '打地鼠：地鼠从脚下冒出来会把人顶飞',
      'air hockey: the puck sweeps the table': '气垫球：球饼在桌上来回扫',
      'the giant claw grabs a player inside, lifts them and drops them out of the chute': '巨型娃娃机：抓起里面的玩家，提起来，从出奖口丢出去',
      'the VR spinner and three jump pads': 'VR 转盘和三个弹射台',
      "machine cycles and the claw's grabs are in the snapshot": '机器运行状态和抓人状态会同步给联机玩家',
      'the whole hall joins up for bots, inside the giant claw machine too': '整个大厅（包括巨型娃娃机里面）在陪练路线里都连通',
      '谁是狙神 teams start at opposite ends (entrance / sports corner)': '谁是狙神两队分别从入口和运动区出生，前后对称',
      'bots play 传传爆 across the arcade': '陪练满场玩传传爆',
      'bots play 谁是狙神 across the arcade': '陪练玩谁是狙神',
      'bots play 抢夺帽子 across the arcade': '陪练满场玩抢夺帽子'}
ok = lambda b: '<span class="ok">通过</span>' if b else '<span class="bad">未通过</span>'
row = lambda label, good, data: f'<tr><td>{html.escape(label)}</td><td>{ok(good)}</td><td>{html.escape(data[:160])}</td></tr>'
table = ''.join(row(ZH.get(r['label'], r['label']), r['ok'], r['data']) for r in res)
c = chk['chase']
table += row('零件穿插 / 悬空 / 地面连通', not chk['interpenetration'] and not chk['unsupported'] and not c['isolated'],
             f"穿插 {len(chk['interpenetration'])}，悬空 {len(chk['unsupported'])}，可走 {c['walkable_cells']} 格，连通 {c['connected_cells']} 格")
fig = lambda p, cap_: f'<figure><img src="{p}" loading="lazy"><figcaption>{cap_}</figcaption></figure>'
page = f'''<!doctype html><html lang="zh"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>电玩城 V65</title>
<style>:root{{--bg:#141619;--panel:#1d2024;--text:#e7e3d8;--muted:#9a978f;--ok:#8fd19e;--bad:#e88e7a;--line:#2b2f34}}*{{box-sizing:border-box}}body{{margin:0;background:var(--bg);color:var(--text);font:15px/1.65 "Microsoft YaHei",sans-serif}}
main{{max-width:1240px;margin:0 auto;padding:32px 16px 72px}}h2{{margin-top:40px}}.grid{{display:grid;grid-template-columns:1fr 1fr;gap:10px}}figure{{margin:0;background:var(--panel);border-radius:8px;overflow:hidden}}figure img{{width:100%;display:block}}figcaption{{padding:5px 12px 8px;font-size:13px;color:var(--muted)}}
table{{border-collapse:collapse;width:100%}}td,th{{border-bottom:1px solid var(--line);padding:6px 10px;text-align:left;font-size:14px}}.ok{{color:var(--ok)}}.bad{{color:var(--bad)}}@media(max-width:700px){{.grid{{grid-template-columns:1fr}}}}</style></head><body><main>
<h1>V65 — 「电玩城」重做：每台机器都能玩</h1>
<p>按真实的大型电玩城重新规划（入口兑币兑奖区、娃娃机通道、中间巨型娃娃机、赛车区、运动区），并且像乐园一样让设施都能运作和互动：走到机器的按钮前按 E 就会启动，大多数机器启动后会影响附近的人。巨型娃娃机自己一直在运作。</p>
<h2>检查</h2><table><tr><th>项目</th><th>结果</th><th>数据</th></tr>{table}</table>
<h2>截图</h2><div class="grid">{''.join(fig(p, c_) for p, c_ in imgs)}</div></main></body></html>'''
(dst / '报告.html').write_text(page, encoding='utf-8'); print('REPORT_V65', all(r['ok'] for r in res), len(imgs))
