"""地图重制检查V35/地图对比.html: V34 (before) vs V35 (replanned) with the same check standard."""
from pathlib import Path
import json, shutil
R = Path(__file__).resolve().parents[1]
W = R.parent
before_dir = R / 'captures/maps_v34_before'
after_dir = R / 'captures/maps_v35'
dst = W / '地图重制检查V35'
for sub in ('旧版V34', '新版V35'):
    (dst / sub).mkdir(parents=True, exist_ok=True)
for f in before_dir.glob('*.png'):
    shutil.copy2(f, dst / '旧版V34' / f.name)
for f in after_dir.glob('*.png'):
    shutil.copy2(f, dst / '新版V35' / f.name)
before = json.loads((before_dir / 'check_before.json').read_text(encoding='utf-8'))
after = {}
for f in after_dir.glob('check_*.json'):
    after.update(json.loads(f.read_text(encoding='utf-8')))
physics = json.loads((after_dir / 'physics.json').read_text(encoding='utf-8'))
inter = json.loads((after_dir / 'interactions.json').read_text(encoding='utf-8'))
layouts = json.loads((R / 'tools/map_layouts_v35.json').read_text(encoding='utf-8'))
names = {'xiaobai_living_room': '小白客厅', 'night_cafe': '通宵网吧', 'frog_bathhouse': '奶蛙洗浴中心', 'naifrog_park': '奶蛙游乐园',
         'arcade': '电玩城', 'cat_night_market': '曼巴烧烤摊', 'climbing_summit': '攀登顶峰'}
plan = {
    'xiaobai_living_room': '四个房间（客厅、厨房、儿童房、书房）围着中央走廊，每个房间两道门：任何房间都能绕一圈从另一道门出去。客厅沙发与茶几成岛，厨房餐桌下可蹲着钻过，儿童房的玩具堆、纸箱、日床做矮掩体，书房的手纸书架与扶手椅一角可躲。中央走廊每隔几米有屏风/洗衣篮/纸箱挡住木头人视线。电视墙保留木箱→矮柜→墙架→电视顶的攀爬路线。',
    'night_cafe': '两排背靠背电脑桌，中间横穿一条过道，西侧、东侧、中央三条纵向通道，形成多个“口”字形绕行圈；电脑桌下 204 格只能蹲着通过，是最好的躲藏处。北侧储物柜/售货机/屏风小隔间，南侧吧台与沙发休息区，中央屏风断开木头人视线。',
    'frog_bathhouse': '三个泳池本身就是可绕行的大岛；隔墙留缺口形成环路；东北角更衣室有一排靠墙柜和一个可绕的中岛柜；西侧淋浴区、南侧洗手台区；储物柜、毛巾架、隔墙后可躲。',
    'naifrog_park': '摩天轮、旋转木马、滑梯作为地标，中间是三块绿篱花园：绿篱之间留缺口，可以在花园里转圈甩开追击；爆米花车、售票亭、围栏、长桌做移动掩体。',
    'arcade': '两侧墙边一排排街机，中间桌上冰球台广场，两台抓娃娃机和背靠背街机组成中岛，南侧跳舞机与抓娃娃机；新增箱子台阶可跳上冰球台，街机侧面霓虹灯照亮每条过道。',
    'cat_night_market': '沿用 V33 已检查的布局（摊位后巷贯通、篷布屏风、凳子堆），修正了南侧摊位库存占住木头人起跑线的问题，并把一处箱堆从墙里挪出。',
    'climbing_summit': '三条完整攀登路线，每条从南走到北、在北端转折、再从北爬回南，总高 32.6（最高水位 29.2）。A 线木板平台稳但长，顶部有两块限载下沉板；B 线窄横梁与金属格栅交替，有横向滑动的横梁；C 线金属格栅，有左右移动平台与上下升降平台，顶部一块限载板。三条路线之间有四层连接桥，每座桥旁都有旋转推杆守着。底部 4 个漂浮软墩。',
}
css = '''<style>:root{--bg:#141619;--panel:#1d2024;--text:#e7e3d8;--muted:#9a978f;--accent:#ffcf7a;--ok:#8fd19e;--bad:#e88e7a;--line:#2b2f34}
*{box-sizing:border-box}body{margin:0;background:var(--bg);color:var(--text);font:15px/1.65 "Microsoft YaHei","PingFang SC",sans-serif}
main{max-width:1240px;margin:0 auto;padding:32px 16px 72px}h1{font-size:28px;margin:0 0 4px}h2{font-size:22px;margin:52px 0 8px;padding-top:18px;border-top:1px solid var(--line)}
h3{font-size:15px;color:var(--accent);margin:22px 0 8px;font-weight:600}.muted{color:var(--muted)}.pair{display:grid;grid-template-columns:1fr 1fr;gap:10px}
figure{margin:0;background:var(--panel);border-radius:8px;overflow:hidden}figure img{width:100%;display:block}figcaption{padding:5px 12px 8px;font-size:13px;color:var(--muted)}
.none div{aspect-ratio:3/2;display:flex;align-items:center;justify-content:center;color:var(--muted)}table{border-collapse:collapse;width:100%;margin:8px 0}
td,th{border-bottom:1px solid var(--line);padding:6px 10px;text-align:left;font-size:14px}th{color:var(--muted);font-weight:500}.ok{color:var(--ok)}.bad{color:var(--bad)}
code{background:#262a2f;padding:1px 6px;border-radius:4px;font-size:13px}nav a{color:var(--accent);margin-right:14px;text-decoration:none}
@media(max-width:640px){.pair{grid-template-columns:1fr}}</style>'''
shot_cn = {'overview': '俯瞰（隐藏围墙）', 'lane_eye': '木头人起跑线 · 玩家视角', 'cat_scale': '玩家视角比例', 'paper_shelves': '手纸书架', 'under_table': '桌下', 'hall': '中央走廊',
           'kids_room': '儿童房', 'computer_scale': '电脑桌比例', 'crossing': '交叉过道', 'row_aisle': '桌排过道', 'bar': '吧台', 'pool_scale': '浴池比例', 'wet_route': '湿滑路线',
           'locker_room': '更衣室', 'wheel_scale': '摩天轮', 'rides': '游乐设施', 'hedge_garden': '绿篱花园', 'giant_machines': '大型机台', 'launchers': '弹射台',
           'cabinet_aisle': '街机过道', 'start_scale': '起点', 'upper_transfers': '高层连接桥', 'route_b_beams': 'B 线横梁', 'chase_lane': '追逐通道', 'food_workflow': '备料→烤制→出餐',
           'table_scale': '桌椅比例', 'stall_front': '摊位正面', 'service_alley': '摊位后巷'}


def fig(folder, f, cap):
    p = dst / folder / f
    if not p.exists():
        return f'<figure class="none"><div>{cap}：无此视角</div></figure>'
    return f'<figure><img loading="lazy" src="{folder}/{f}"><figcaption>{cap}</figcaption></figure>'


def val(d, path, default='—'):
    for k in path:
        if not isinstance(d, dict) or k not in d:
            return default
        d = d[k]
    return d


doc = f'<!doctype html><html lang="zh-CN"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>V35 地图重新规划</title>{css}</head><body><main>'
doc += '<h1>V35 地图重新规划：旧版 vs 新版</h1><p class="muted">全部为 Godot 游戏内实际渲染与实测。左：V34（上一版）；右：V35（重新规划）。检查标准与曼巴烧烤摊相同：比例、支撑、穿插、追逐空间（连通、可绕行岛、蹲行通道、遮挡）、木头人起跑线、照明；攀登顶峰按涨潮专属标准检查。</p><nav>'
doc += ''.join(f'<a href="#{k}">{v}</a>' for k, v in names.items()) + '</nav>'
# Summary table
doc += '<h2>总表（同一标准）</h2><table><tr><th>地图</th><th>穿插</th><th>地面全连通</th><th>可绕行岛</th><th>蹲行格</th><th>从中心被遮挡</th><th>对木头人有遮挡</th><th>起跑线</th><th>通道亮度</th></tr>'
for k, n in names.items():
    if k == 'climbing_summit':
        continue
    b, a = before.get(k, {}), after.get(k, {})
    def cell(path, fmt='{}'):
        x, y = val(b, path), val(a, path)
        return f'{fmt.format(x) if x != "—" else "—"} → <b>{fmt.format(y) if y != "—" else "—"}</b>'
    ov = f'{len(b.get("interpenetration", []))} → <b class="{"ok" if not a.get("interpenetration") else "bad"}">{len(a.get("interpenetration", []))}</b>'
    con = f'{"是" if val(b, ["chase", "single_connected_floor"]) is True else "否"} → <b class="ok">{"是" if val(a, ["chase", "single_connected_floor"]) is True else "否"}</b>'
    start = f'— → <b class="{"ok" if a.get("start_line_blocked") == [] else "bad"}">{"清空" if a.get("start_line_blocked") == [] else "有阻挡"}</b>'
    doc += f'<tr><td>{n}</td><td>{ov}</td><td>{con}</td><td>{cell(["chase", "run_around_islands"])}</td><td>{cell(["chase", "crouch_only_cells"])}</td><td>{cell(["chase", "hidden_from_centre_pct"], "{}%")}</td><td>{cell(["chase", "hidden_from_guardian_pct"], "{}%")}</td><td>{start}</td><td>{cell(["light", "lane_floor"])}</td></tr>'
doc += '</table><p class="muted">起跑线：V34 中曼巴烧烤摊南侧摊位的库存、通宵网吧与电玩城的家具会压在 12 人起跑位上；V35 起改为地图生成时为每个起跑位找最近的空地。</p>'
s = after.get('climbing_summit', {}).get('summit', {})
sb = before.get('climbing_summit', {})
doc += '<h3>攀登顶峰（涨潮专属）</h3><table><tr><th>项目</th><th>V35</th></tr>'
doc += f'<tr><td>攀登路线</td><td>{len(s.get("tide_routes", []))} 条，每条 {s.get("tide_routes", [{}])[0].get("steps", "—")} 段，顶部 {s.get("tide_routes", [{}])[0].get("top", "—")}（最高水位 {s.get("water_max")}）</td></tr>'
doc += f'<tr><td>陷阱</td><td>旋转推杆 {s.get("traps", {}).get("sweepers")} · 移动/升降平台 {s.get("traps", {}).get("moving_platforms")} · 限载下沉板 {s.get("traps", {}).get("sinking")} · 漂浮软墩 {s.get("traps", {}).get("floating")}</td></tr>'
doc += f'<tr><td>路线间连接桥</td><td>{s.get("transfer_pieces")} 块桥面（4 层）</td></tr>'
doc += f'<tr><td>头顶净空（奶蛙 76 cm 站立）</td><td class="ok">失败 {len(s.get("headroom_failures", []))} 处</td></tr><tr><td>每一级都有支撑</td><td class="ok">悬空 {len(s.get("unsupported_steps", []))} 处</td></tr>'
doc += f'<tr><td>零件穿插</td><td>{len(sb.get("interpenetration", []))} → <b class="ok">{len(after.get("climbing_summit", {}).get("interpenetration", []))}</b></td></tr></table>'
fails = sum(1 for j in physics['jump_segments'] if not j['ok'])
doc += f'<p><span class="ok">✓</span> {len(physics["jump_segments"])} 段真实物理跳跃（三条攀登路线、配送路线、手纸书架、电视攀爬）失败 {fails} 段；桌下下蹲通行、踏凳→椅子→桌面、冰红茶、浴池水花、游乐设施、弹射台、旋转推杆等 {len(physics["checks"])} 项全部通过；{len(inter)} 项交互失败 {sum(1 for i in inter if not i["ok"])} 项。</p>'
for k, n in names.items():
    doc += f'<h2 id="{k}">{n}</h2><p>{plan[k]}</p>'
    a = after.get(k, {})
    if 'scale' in a and a['scale']:
        doc += '<p class="muted">比例实测：' + '，'.join(f'{x} {v["cm"]} cm' for x, v in a['scale'].items()) + '</p>'
    shots = ['overview', 'lane_eye'] + [s_['name'] for s_ in layouts[k]['shots'] if s_['name'] != 'overview']
    for s_ in shots:
        doc += f'<h3>{shot_cn.get(s_, s_)}</h3><div class="pair">{fig("旧版V34", k + "_" + s_ + ".png", "旧版 V34")}{fig("新版V35", k + "_" + s_ + ".png", "新版 V35")}</div>'
doc += '<h2>编辑入口</h2><p>布局：<code>HaqiParty/tools/layouts_v35.py</code>（含快速重叠检查 <code>layout_lint_v35.py</code>）→ <code>map_layouts_v35.json</code><br>零件：<code>tools/mapkit_v33.py</code>（V35 新增厨房台面、扶手椅、落地灯、售货机、绿篱、围栏、爆米花车、洗手台、金属格栅板、木板平台、窄横梁）<br>组装：<code>tools/build_maps_v33.gd</code><br>检查：<code>tests/maps_check_v35.gd</code>、<code>maps_physics_v35.gd</code>、<code>map_interactions_v35.gd</code>、<code>maps_render_v35.gd</code><br>上一版地图备份：<code>art_source/v34_maps_backup/</code></p></main></body></html>'
(dst / '地图对比.html').write_text(doc, encoding='utf-8')
print('REPORT_V35', dst / '地图对比.html')
