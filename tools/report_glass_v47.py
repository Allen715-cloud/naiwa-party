"""地图重制检查V47/玻璃桥与耳机.html: the new 玻璃桥 mode and map, and the net cafe headset."""
from pathlib import Path
import json, shutil, html, os
R = Path(__file__).resolve().parents[1]
W = R.parent
after_dir = R / 'captures/maps_v35'
tmp = Path(os.environ['TEMP'])
dst = W / '地图重制检查V47'
(dst / '新版V47').mkdir(parents=True, exist_ok=True)
shots = [(tmp / 'v47_bridge_start.png', '起点平台：16 排玻璃一直通到终点'), (tmp / 'v47_bridge_mid.png', '桥上：空着的钢框是已经被踩碎的普通玻璃'),
         (tmp / 'v47_bridge_finish.png', '终点平台和倒计时屏'), (after_dir / 'glass_bridge_overview.png', '俯视（墙体剖开）'),
         (tmp / 'v47_headset.png', '网吧桌上的耳机：挂在耳机架上的头戴式耳机'), (tmp / 'v47_desk.png', '整张机位')]
imgs = []
for src, cap in shots:
    if src.exists():
        shutil.copy2(src, dst / '新版V47' / src.name); imgs.append((f'新版V47/{src.name}', cap))
glass = json.loads((after_dir / 'glass_bridge.json').read_text(encoding='utf-8'))
physics = json.loads((after_dir / 'physics.json').read_text(encoding='utf-8'))
inter = json.loads((after_dir / 'interactions.json').read_text(encoding='utf-8'))
rides = json.loads((after_dir / 'park_rides.json').read_text(encoding='utf-8'))
fac = json.loads((after_dir / 'arcade_cafe.json').read_text(encoding='utf-8'))
tide = json.loads((after_dir / 'summit_v41.json').read_text(encoding='utf-8'))
ZH = {'bridge has 16 rows of paired panes': '桥上 16 排、每排两块玻璃', 'trap rows follow the player count, one fragile pane each': '藏普通玻璃的排数随人数变化，每排只有一块',
      'trap rows: 4 alone, 11 with twelve players': '1 人时 4 排有陷阱，12 人时 11 排', 'jumps from the start platform onto row 1': '从起点跳上第 1 排',
      'jumps diagonally to the other column of the next row': '斜跳到下一排的另一列', 'cannot skip a row (falls into the gap)': '跳不过两排（会掉进缝里）',
      'a fragile pane shatters and the player falls out': '踩到普通玻璃：玻璃碎、人掉下去淘汰', 'the tempered pane of a trap row holds': '同一排的钢化玻璃站得住',
      'broken panes reach peers through the snapshot': '碎掉的玻璃同步给所有联机玩家', 'reaching the finish platform scores': '走到终点平台得分',
      'schedule covers all seven modes and pairs 玻璃桥 with its map': '一局 8 回合覆盖全部 7 种模式，玻璃桥只在玻璃桥地图',
      'round 1 loads 玻璃桥 and spawns everyone on the start platform': '回合开始时所有人都在起点平台', 'bots work their way across the bridge': '陪练会往前跳、会跟着走过的玻璃走'}
def zh(label):
    for k, v in ZH.items():
        if label.endswith(k):
            return label.replace(k, v).replace('maodie ', '耄耋').replace('naifrog ', '奶蛙')
    return label
ok = lambda b: '<span class="ok">通过</span>' if b else '<span class="bad">未通过</span>'
table = ''.join(f'<tr><td>{html.escape(zh(r["label"]))}</td><td>{ok(r["ok"])}</td><td>{html.escape(r["data"][:90])}</td></tr>' for r in glass)
total_ok = physics['failed_jumps'] == 0 and all(r['ok'] for r in inter + rides + fac + tide + glass)
fig = lambda p, cap: f'<figure><img src="{p}" loading="lazy"><figcaption>{cap}</figcaption></figure>'
page = f'''<!doctype html><html lang="zh"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>玻璃桥 V47</title>
<style>:root{{--bg:#141619;--panel:#1d2024;--text:#e7e3d8;--muted:#9a978f;--ok:#8fd19e;--bad:#e88e7a;--line:#2b2f34}}
*{{box-sizing:border-box}}body{{margin:0;background:var(--bg);color:var(--text);font:15px/1.65 "Microsoft YaHei","PingFang SC",sans-serif}}
main{{max-width:1240px;margin:0 auto;padding:32px 16px 72px}}h1{{font-size:28px;margin:0 0 4px}}h2{{font-size:22px;margin:44px 0 8px;padding-top:18px;border-top:1px solid var(--line)}}
.muted{{color:var(--muted)}}.grid{{display:grid;grid-template-columns:1fr 1fr;gap:10px}}
figure{{margin:0;background:var(--panel);border-radius:8px;overflow:hidden}}figure img{{width:100%;display:block}}figcaption{{padding:5px 12px 8px;font-size:13px;color:var(--muted)}}
table{{border-collapse:collapse;width:100%;margin:8px 0}}td,th{{border-bottom:1px solid var(--line);padding:6px 10px;text-align:left;font-size:14px}}th{{color:var(--muted);font-weight:500}}
.ok{{color:var(--ok)}}.bad{{color:var(--bad)}}@media(max-width:700px){{.grid{{grid-template-columns:1fr}}}}</style></head><body><main>
<h1>V47 — 玻璃桥模式 + 网吧耳机</h1><p class="muted">新增第七种模式和第八张地图。</p>
<ul><li>玻璃桥：起点和终点平台离坑底 3 米，中间 16 排玻璃，每排左右两块。有的排里藏着一块普通玻璃，一踩就碎、人掉下去淘汰；另一块是钢化玻璃。没有排队顺序，所有人自由往前跳，按走完的先后计分（第 1 名 10 分起，乘回合倍率）。</li>
<li>排与排之间的缝 2.6 单位：跑跳能跳到下一排，但跳不过两排；左右两列之间也能斜跳。碎掉的玻璃不会复原，钢框还在，后面的人能看出哪块碎过。</li>
<li>藏普通玻璃的排数随人数变化：1 人 4 排、6 人 7 排、12 人 11 排，人少时也有机会走完。90 秒倒计时显示在终点墙上的屏幕。可以用左键把别人推下去。</li>
<li>一局 8 回合现在覆盖 7 种模式；玻璃桥和涨潮一样只在自己的地图上玩，其他模式不会排到玻璃桥地图。</li>
<li>通宵网吧：桌上那个黑圈原来是平放的耳机，看不出来；现在换成挂在耳机架上的头戴式耳机（头梁、两个耳罩、皮质耳垫、发光圈、麦克风杆）。</li></ul>
<p>全部回归：{len(physics["jump_segments"])} 段真实物理跳跃，失败 {physics["failed_jumps"]}；交互 {sum(r["ok"] for r in inter)}/{len(inter)}；游乐园 {sum(r["ok"] for r in rides)}/{len(rides)}；网吧/电玩城 {sum(r["ok"] for r in fac)}/{len(fac)}；攀登顶峰 {sum(r["ok"] for r in tide)}/{len(tide)}；玻璃桥 {sum(r["ok"] for r in glass)}/{len(glass)}。{ok(total_ok)}</p>
<h2>玻璃桥检查</h2><table><tr><th>项目</th><th>结果</th><th>数据</th></tr>{table}</table>
<h2>截图</h2><div class="grid">{''.join(fig(p, c) for p, c in imgs)}</div>
</main></body></html>'''
(dst / '玻璃桥与耳机.html').write_text(page, encoding='utf-8')
print('REPORT_V47', total_ok, len(imgs))
