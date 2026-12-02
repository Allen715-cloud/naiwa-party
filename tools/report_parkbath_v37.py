"""地图重制检查V37/奶蛙乐园与洗浴中心对比.html: V36 (before) vs V37 for 奶蛙游乐园 and 奶蛙洗浴中心."""
from pathlib import Path
import json, shutil, html
R = Path(__file__).resolve().parents[1]
W = R.parent
before_dir = W / '地图重制检查V35' / '新版V35'
after_dir = R / 'captures/maps_v35'
dst = W / '地图重制检查V37'
for sub in ('旧版V36', '新版V37'):
    (dst / sub).mkdir(parents=True, exist_ok=True)
keys = {'naifrog_park': '奶蛙游乐园', 'frog_bathhouse': '奶蛙洗浴中心'}
for key in keys:
    for f in before_dir.glob(key + '_*.png'):
        shutil.copy2(f, dst / '旧版V36' / f.name)
    for f in after_dir.glob(key + '_*.png'):
        shutil.copy2(f, dst / '新版V37' / f.name)
checks = {}
for key, name in keys.items():
    checks[key] = json.loads((after_dir / f'check_{name}.json').read_text(encoding='utf-8'))[key]
physics = json.loads((after_dir / 'physics.json').read_text(encoding='utf-8'))
inter = json.loads((after_dir / 'interactions.json').read_text(encoding='utf-8'))
rides = json.loads((after_dir / 'park_rides.json').read_text(encoding='utf-8'))
layouts = json.loads((R / 'tools/map_layouts_v35.json').read_text(encoding='utf-8'))
# V36 module counts from the V36 pack smoke test (PACK_MAP output).
old_counts = {'naifrog_park': 53, 'frog_bathhouse': 36}
before_metrics = {'naifrog_park': dict(walk='约 1,500', guard=57.7), 'frog_bathhouse': dict(walk='约 1,500', guard=33.4)}

ZH = {'rides registered': '设施全部注册（1 滑梯、3 转盘、1 海盗船、1 摩天轮、3 蹦床）', 'map size follows the layout': '守卫、终点线按地图大小放置',
      'walks up the slide stairs to the 1.5 m deck': '走楼梯上到 1.5 m 滑梯平台', 'slides down the chute to the run-out': '从滑道滑到底',
      'trampoline bounces higher than a jump': '蹦床弹得比跳跃高', 'teacups carries a rider': '咖啡杯转盘带着人转', 'bumper_cars carries a rider': '碰碰车带着人走',
      'pirate ship swings with a rider aboard': '海盗船载人摆动'}


def zh(label):
    for en, cn in ZH.items():
        if label.endswith(en):
            who = label[:-len(en)].strip()
            return ({'maodie': '耄耋', 'naifrog': '奶蛙'}.get(who, who) + cn) if who else cn
    return label


ok = lambda b: '<span class="ok">通过</span>' if b else '<span class="bad">未通过</span>'
shots = {
    'naifrog_park': [('overview', '俯视'), ('lane_eye', '木头人起跑线视角'), ('wheel_scale', '摩天轮'), ('slide', '新滑梯：楼梯可上、滑道可滑'),
                     ('teacups', '新：旋转咖啡杯'), ('pirate', '新：海盗船'), ('bumper', '新：碰碰车'), ('entrance', '入口：拱门、售票亭、气球车'), ('centre', '中央：小吃亭、野餐桌、套圈摊')],
    'frog_bathhouse': [('overview', '俯视'), ('lane_eye', '木头人起跑线视角'), ('pool_scale', '大浴池与奶蛙喷泉'), ('sauna', '汗蒸房'),
                       ('locker_room', '更衣区'), ('lounge', '休息大厅'), ('scrub_room', '搓澡间'), ('entrance', '入口与前台')],
}


def fig(path, cap):
    if (dst / path).exists():
        return f'<figure><img src="{path}" loading="lazy"><figcaption>{cap}</figcaption></figure>'
    return f'<figure class="none"><div>旧版无此视角</div><figcaption>{cap}</figcaption></figure>'


modes = {
    'naifrog_park': [
        ('木头人', '适用', '起跑线在南侧入口拱门前，守卫在北端。场地纵深从 44 增加到 60，途中有摊位、花坛、野餐伞、树和游乐设施可以躲。'),
        ('传递炸弹', '适用', '咖啡杯、碰碰车场、海盗船、旋转木马、树篱花园都能绕圈；场地变大后追人更难，炸弹回合会更偏向躲。'),
        ('拉栓会友', '适用', '地面全连通；排队栏杆、售票亭、小吃亭都是掩体。'),
        ('抢夺帽子', '适用', '滑梯塔、蹦床、旋转平台和海盗船可以用来甩开追的人。'),
        ('速递', '适用', '两个套圈奖品摊是投递点（篮子→礼品箱→礼盒→柜台，四级台阶）。'),
        ('涨潮', '不适用', '涨潮是「攀登顶峰」专属模式。'),
    ],
    'frog_bathhouse': [
        ('木头人', '适用', '起跑线在南侧入口（暖帘）前，守卫在北墙前；屏风、竹子、毛巾车、三个浴池挡住视线。'),
        ('传递炸弹', '适用', '三个浴池、更衣柜岛、休息厅躺椅可以绕圈；汗蒸房和搓澡床下可以躲。'),
        ('拉栓会友', '适用', '地面全连通。'),
        ('抢夺帽子', '适用', '更衣柜、汗蒸房、喷泉台都能利用。'),
        ('速递', '适用', '两个毛巾架是投递点（木桶→盆箱→脏衣篮→毛巾柜台）。'),
        ('涨潮', '不适用', '涨潮是「攀登顶峰」专属模式。'),
    ],
}
summary = {
    'naifrog_park': [
        '面积从 40×52 扩大到 56×68，约 1.8 倍。',
        '新增游乐设施：旋转咖啡杯（转盘带着人转）、海盗船（来回摆动，人可以站上去）、碰碰车（车绕场转，可以骑上去）、三个蹦床（弹到约 1.5 m 高）。',
        '滑梯换成带楼梯的滑梯塔：从楼梯走上 1.5 m 平台，再从滑道滑下去。',
        '摩天轮和旋转木马按新场地放大。',
        '烧烤摊的木箱、凳子堆、餐桌、灯笼全部换掉，改用游乐园专用的新模型：入口拱门、公园长椅、垃圾桶、路灯、花坛、排队栏杆、小吃亭、野餐桌（带遮阳伞）、冰淇淋车、气球车、套圈奖品摊。',
    ],
    'frog_bathhouse': [
        '面积从 40×52 扩大到 52×62，约 1.55 倍。',
        '按中式洗浴中心重新布局：入口暖帘、前台（钥匙手牌墙和招财奶蛙）、拖鞋架；大浴池（中间是玉色奶蛙喷泉）、热水池、冷水池；西墙是淋浴区（隔板和小板凳），西北是搓澡间（搓澡床下能蹲着钻过），东北是汗蒸房（可以走进去，有两层木凳和石头炉），东侧是木质更衣柜和长凳，东南是休息大厅（躺椅、按摩椅、茶水台）。',
        '木箱、通用长凳、铁皮柜和烧烤摊的水桶全部换掉，改用洗浴专用的新模型。',
    ],
}
sections = ''
for key, name in keys.items():
    c = checks[key]; ch = c['chase']
    old_n = old_counts[key]; new_n = len(layouts[key]['modules'])
    rows = [
        ('零件穿插', not c['interpenetration'], f"{len(c['interpenetration'])} 处"),
        ('悬空道具', not c['unsupported'], f"{len(c['unsupported'])} 件"),
        ('木头人起跑线 12 人位', not c['start_line_blocked'], '全部空地'),
        ('地面全连通', ch['single_connected_floor'] and not ch['isolated'], f"{ch['walkable_cells']} 格可走（旧版{before_metrics[key]['walk']}），孤立 {len(ch['isolated'])} 格"),
        ('只能下蹲通过的格子', ch['crouch_only_cells'] > 0, f"{ch['crouch_only_cells']} 格"),
        ('可绕圈的障碍岛', ch['run_around_islands'] >= 8, f"{ch['run_around_islands']} 个"),
        ('木头人视线被遮挡', ch['hidden_from_guardian_pct'] >= 40, f"{ch['hidden_from_guardian_pct']}%（旧版 {before_metrics[key]['guard']}%）"),
    ]
    seg = [r for r in physics['jump_segments'] if r['map'] == name]
    rows.append(('速递投递路线真实跳跃', bool(seg) and all(r['ok'] for r in seg), f"{sum(r['ok'] for r in seg)}/{len(seg)} 段"))
    if key == 'naifrog_park':
        for r in rides:
            rows.append(('设施：' + zh(r['label']), r['ok'], r['data']))
    table = ''.join(f'<tr><td>{html.escape(a)}</td><td>{ok(b)}</td><td>{html.escape(str(d))}</td></tr>' for a, b, d in rows)
    mode_rows = ''.join(f'<tr><td>{a}</td><td class="{"ok" if b == "适用" else "bad"}">{b}</td><td>{d}</td></tr>' for a, b, d in modes[key])
    imgs = ''.join(f'<h3>{cap}</h3><div class="pair">{fig(f"旧版V36/{key}_{s}.png", "旧版 V36")}{fig(f"新版V37/{key}_{s}.png", "新版 V37")}</div>' for s, cap in shots[key])
    items = ''.join(f'<li>{t}</li>' for t in summary[key])
    sections += f'''<h2 id="{key}">{name}</h2><ul>{items}<li>零件 {old_n} → {new_n} 件，{c["module_types"]} 种。</li></ul>
<h3>各模式适用性</h3><table><tr><th>模式</th><th>结论</th><th>说明</th></tr>{mode_rows}</table>
<h3>检查</h3><table><tr><th>项目</th><th>结果</th><th>数据</th></tr>{table}</table>{imgs}'''
total_ok = physics['failed_jumps'] == 0 and all(r['ok'] for r in inter) and all(r['ok'] for r in rides)
page = f'''<!doctype html><html lang="zh"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>乐园与洗浴 V37</title>
<style>:root{{--bg:#141619;--panel:#1d2024;--text:#e7e3d8;--muted:#9a978f;--accent:#ffcf7a;--ok:#8fd19e;--bad:#e88e7a;--line:#2b2f34}}
*{{box-sizing:border-box}}body{{margin:0;background:var(--bg);color:var(--text);font:15px/1.65 "Microsoft YaHei","PingFang SC",sans-serif}}
main{{max-width:1240px;margin:0 auto;padding:32px 16px 72px}}h1{{font-size:28px;margin:0 0 4px}}h2{{font-size:24px;margin:52px 0 8px;padding-top:18px;border-top:1px solid var(--line)}}
h3{{font-size:15px;color:var(--accent);margin:22px 0 8px;font-weight:600}}.muted{{color:var(--muted)}}.pair{{display:grid;grid-template-columns:1fr 1fr;gap:10px}}
figure{{margin:0;background:var(--panel);border-radius:8px;overflow:hidden}}figure img{{width:100%;display:block}}figcaption{{padding:5px 12px 8px;font-size:13px;color:var(--muted)}}
.none div{{aspect-ratio:3/2;display:flex;align-items:center;justify-content:center;color:var(--muted)}}table{{border-collapse:collapse;width:100%;margin:8px 0}}
td,th{{border-bottom:1px solid var(--line);padding:6px 10px;text-align:left;font-size:14px;vertical-align:top}}th{{color:var(--muted);font-weight:500}}.ok{{color:var(--ok)}}.bad{{color:var(--bad)}}
nav a{{color:var(--accent);margin-right:14px;text-decoration:none}}@media(max-width:700px){{.pair{{grid-template-columns:1fr}}}}</style></head><body><main>
<h1>奶蛙游乐园 · 奶蛙洗浴中心 — V37</h1><p class="muted">两张地图都扩大了面积，改用各自主题的专用模型，并重新规划了布局。木头人守卫、终点线和出生点会自动按地图大小调整。</p>
<nav><a href="#naifrog_park">奶蛙游乐园</a><a href="#frog_bathhouse">奶蛙洗浴中心</a></nav>
<p>全部地图回归：{len(physics["jump_segments"])} 段真实物理跳跃，失败 {physics["failed_jumps"]}；交互 {sum(r["ok"] for r in inter)}/{len(inter)}；游乐设施 {sum(r["ok"] for r in rides)}/{len(rides)}。{ok(total_ok)}</p>
{sections}</main></body></html>'''
(dst / '奶蛙乐园与洗浴中心对比.html').write_text(page, encoding='utf-8')
print('REPORT_V37', dst / '奶蛙乐园与洗浴中心对比.html')
