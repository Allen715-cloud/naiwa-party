from pathlib import Path
import json, shutil, html
R = Path(r"<PROJECT_DIR>"); W = R.parent
cap = R / 'captures'; dst = W / '冲冲榜检查V73'; (dst / '图').mkdir(parents=True, exist_ok=True)
shots = [('race_11_blink.png', '会消失的霓虹砖：两块之间、到对面木板都隔开约 3 个身位，站在第一块上跳不到对面'),
         ('race_15_double.png', '两根扫杆：拉开到约 8.8，中间有一段扫不到的空当'),
         ('race_00_pillars.png', '出发的石柱：上下浮动 1.3、互相错开，石柱之间要跳'),
         ('race_02_shuttle.png', '木筏：左右漂 3.6（原来 2.6），两只方向相反，对齐时才好跳'),
         ('race_04_spinner.png', '转盘：离两头的平台各 2.6，必须跳上去搭一段'),
         ('race_10_swing.png', '秋千：离两头各 3.0，要等它荡过来再跳'),
         ('race_overview_west.png', '整体：小旗和平台四角的小柱子都删了；下面有路的平台改成斜撑钉进山体')]
for f, _ in shots:
    shutil.copy2(cap / 'v73' / f, dst / '图' / f)
load = lambda n: json.loads((cap / 'maps_v35' / n).read_text(encoding='utf-8'))
ok = lambda b: '<span class="ok">通过</span>' if b else '<span class="bad">未通过</span>'
table = lambda rows: '<table><tr><th>项目</th><th>结果</th><th>数据</th></tr>' + ''.join(f'<tr><td>{html.escape(r["label"])}</td><td>{ok(r["ok"])}</td><td>{html.escape(r["data"][:220])}</td></tr>' for r in rows) + '</table>'
figs = ''.join(f'<figure><img src="图/{f}"><figcaption>{html.escape(c)}</figcaption></figure>' for f, c in shots)
page = f'''<!doctype html><html lang="zh"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>V73 冲冲榜</title>
<style>:root{{--bg:#141619;--panel:#1d2024;--text:#e7e3d8;--muted:#9a978f;--ok:#8fd19e;--bad:#e88e7a;--line:#2b2f34}}*{{box-sizing:border-box}}body{{margin:0;background:var(--bg);color:var(--text);font:15px/1.65 "Microsoft YaHei",sans-serif}}
main{{max-width:1200px;margin:0 auto;padding:32px 16px 72px}}h2{{margin-top:36px}}.grid{{display:grid;grid-template-columns:repeat(auto-fit,minmax(340px,1fr));gap:14px}}figure{{margin:0;background:var(--panel);border-radius:8px;overflow:hidden}}figure img{{width:100%;display:block}}figcaption{{padding:5px 12px 8px;font-size:13px;color:var(--muted)}}
table{{border-collapse:collapse;width:100%}}td,th{{border-bottom:1px solid var(--line);padding:6px 10px;text-align:left;font-size:14px;vertical-align:top}}.ok{{color:var(--ok)}}.bad{{color:var(--bad)}}</style></head><body><main>
<h1>V73 — 冲冲榜赛道重做</h1>
<h2>规则</h2>
<ul><li>删掉「第一个人冲上山顶后其他人只剩 30 秒」：一回合跑满 3 分钟，所有人都上山顶时提前结束。</li>
<li>删掉「掉进海里回到最后站过的平台」：海变成浅水（约 22 厘米，没过猫的半个身子），掉下去不淘汰也不传送，要蹚水走回沙滩从头爬；沙滩三面加了缓坡，可以直接走上岸。掉水有水花和蹚水脚步声。</li>
<li>到达山顶后不再观战，照常自由走动，可以在山顶看，也可以跳下去；再上来不会重复计分。</li></ul>
<h2>赛道</h2>
<p>判断标准（按角色真实的跑跳参数）：距离单位是游戏单位（4 单位 = 1 米，耄耋身高 2.64）。冲刺跳最远约 7.8（起跳和落地各留一个身位的余量），所以每个要跳的机关：跳过一块平台的距离（两个间隔加一块平台）都在 8.4 以上，单跳的间隔在 2.5～3.3 之间，走着跳就能过。每段赛道按机关需要的长度来排（不再每段都是 45°），多出来的长度做成两头的木板引桥。</p>
<ul><li>删掉沿途所有小旗（山顶终点那面旗是山顶的一部分，保留）和平台四角的小柱子。</li>
<li>支撑柱：平台、扫杆、转盘的立柱只在正下方没有路的地方才一直通到海底，否则改成斜撑钉进山体，不会再有柱子穿过下层的路。</li>
<li>顺带修好：最后一段斜坡比山顶低 0.17，只能跳上去，以前到这里就算到达、直接观战所以没发现；现在可以直接走上山顶。</li></ul>
<div class="grid">{figs}</div>
<h2>赛道测试（真实角色物理）</h2>{table(load('race_course_v73.json'))}
<h2>冲冲榜规则与机关</h2>{table(load('summit_v41.json'))}
</main></body></html>'''
(dst / '报告.html').write_text(page, encoding='utf-8'); print('REPORT_V73')
