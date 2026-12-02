"""地图重制检查V36/小白客厅对比.html: V35 小白客厅 (before) vs V36 (home set, open-plan living room)."""
from pathlib import Path
import json, shutil, html
R = Path(__file__).resolve().parents[1]
W = R.parent
before_dir = W / '地图重制检查V35' / '新版V35'
after_dir = R / 'captures/maps_v35'
dst = W / '地图重制检查V36'
for sub in ('旧版V35', '新版V36'):
    (dst / sub).mkdir(parents=True, exist_ok=True)
key = 'xiaobai_living_room'
for f in before_dir.glob(key + '_*.png'):
    shutil.copy2(f, dst / '旧版V35' / f.name)
for f in after_dir.glob(key + '_*.png'):
    shutil.copy2(f, dst / '新版V36' / f.name)
check = json.loads((after_dir / 'check_小白客厅.json').read_text(encoding='utf-8'))[key]
physics = json.loads((after_dir / 'physics.json').read_text(encoding='utf-8'))
inter = json.loads((after_dir / 'interactions.json').read_text(encoding='utf-8'))
layout = json.loads((R / 'tools/map_layouts_v35.json').read_text(encoding='utf-8'))[key]

shots = [('overview', '俯视（隐藏墙壁）'), ('lane_eye', '木头人起跑线视角'), ('paper_shelves', '手纸彩蛋架：博古架'),
         ('under_table', '餐桌下（下蹲钻过）'), ('cat_scale', '餐区'), ('living', '客厅区：沙发对电视'),
         ('cat_corner', '猫角：猫爬架、猫砂盆、猫窝'), ('entrance', '玄关：门、鞋柜、衣帽架、快递')]


def fig(path, cap):
    if (dst / path).exists():
        return f'<figure><img src="{path}" loading="lazy"><figcaption>{cap}</figcaption></figure>'
    return f'<figure class="none"><div>旧版无此视角</div><figcaption>{cap}</figcaption></figure>'


rows = ''.join(f'<h3>{c}</h3><div class="pair">{fig(f"旧版V35/{key}_{s}.png", "旧版 V35")}{fig(f"新版V36/{key}_{s}.png", "新版 V36")}</div>' for s, c in shots)
ch = check['chase']
paper = [r for r in physics['jump_segments'] if r['map'] == '小白客厅']
seat = [c for c in physics['checks'] if 'market seat' in c['label']]
ok = lambda b: '<span class="ok">通过</span>' if b else '<span class="bad">未通过</span>'
used = {}
for m in layout['modules']:
    used[m['key']] = used.get(m['key'], 0) + 1
v36_set = ['home_sofa', 'home_coffee_table', 'home_armchair', 'home_pouf', 'tea_stool', 'home_side_table', 'home_dining_table', 'home_dining_chair',
           'home_tableware', 'sideboard', 'shoe_cabinet', 'coat_rack', 'clothes_rack', 'curtain', 'home_plant', 'divider_shelf', 'cat_corner', 'cat_tree',
           'cat_bed', 'home_parcel', 'wall_art', 'home_window', 'home_door', 'ceiling_lamp', 'moon_shelf']
legacy = sorted(k for k in used if k not in v36_set)
checks = [
    ('零件穿插', len(check['interpenetration']) == 0, f"{len(check['interpenetration'])} 处"),
    ('悬空道具', len(check['unsupported']) == 0, f"{len(check['unsupported'])} 件"),
    ('木头人起跑线 12 人位', len(check['start_line_blocked']) == 0, '全部空地'),
    ('地面全连通', ch['single_connected_floor'] and not ch['isolated'], f"{ch['walkable_cells']} 格可走，孤立 {len(ch['isolated'])} 格"),
    ('只能下蹲通过的格子', ch['crouch_only_cells'] > 0, f"{ch['crouch_only_cells']} 格（餐桌下）"),
    ('可绕圈的障碍岛', ch['run_around_islands'] >= 8, f"{ch['run_around_islands']} 个"),
    ('木头人视线被遮挡', ch['hidden_from_guardian_pct'] >= 40, f"{ch['hidden_from_guardian_pct']}%（旧版 V35 为 39.4%）"),
    ('小白客厅跳跃路线（手纸 + 速递）', all(r['ok'] for r in paper), f"{sum(r['ok'] for r in paper)}/{len(paper)} 段"),
    ('全部地图真实物理跳跃', physics['failed_jumps'] == 0, f"{len(physics['jump_segments'])} 段，失败 {physics['failed_jumps']}"),
    ('地面直接跳上烧烤摊椅子（耄耋/奶蛙）', all(c['ok'] for c in seat), ' / '.join('通过' if c['ok'] else '失败' for c in seat)),
    ('交互（冰箱、电视、手纸等）', all(c['ok'] for c in inter), f"{sum(c['ok'] for c in inter)}/{len(inter)} 项"),
]
table = ''.join(f'<tr><td>{a}</td><td>{ok(b)}</td><td>{html.escape(c)}</td></tr>' for a, b, c in checks)
scale = ''.join(f'<tr><td>{k}</td><td>{v["cm"]} cm</td><td>{v["real_cm"]} cm</td></tr>' for k, v in sorted(check['scale'].items()))
modes = [
    ('木头人', '适用', '起跑线在玄关（南），守卫站在北侧飘窗前；中间通道有晾衣架、隔断书架、绿植、快递箱遮挡视线。'),
    ('传递炸弹', '适用', '沙发/茶几、餐桌、博古架、猫爬架、隔断书架都可以绕圈，餐桌下可以蹲着钻过去甩开对手。'),
    ('拉栓会友', '适用', '空间全连通，没有死角口袋。'),
    ('抢夺帽子', '适用', '同上；博古架和猫爬架提供高处路线。'),
    ('速递', '适用', '两个投递点：猫爬架顶层、餐边柜顶（从餐椅跳上）。'),
    ('涨潮', '不适用', '涨潮是「攀登顶峰」专属模式，客厅最高只有 2.8 m 的博古架，不足以做持续上升的攀登路线。'),
]
mode_rows = ''.join(f'<tr><td>{a}</td><td class="{"ok" if b == "适用" else "bad"}">{b}</td><td>{c}</td></tr>' for a, b, c in modes)
page = f'''<!doctype html><html lang="zh"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>小白客厅 V36 对比</title>
<style>:root{{--bg:#141619;--panel:#1d2024;--text:#e7e3d8;--muted:#9a978f;--accent:#ffcf7a;--ok:#8fd19e;--bad:#e88e7a;--line:#2b2f34}}
*{{box-sizing:border-box}}body{{margin:0;background:var(--bg);color:var(--text);font:15px/1.65 "Microsoft YaHei","PingFang SC",sans-serif}}
main{{max-width:1240px;margin:0 auto;padding:32px 16px 72px}}h1{{font-size:28px;margin:0 0 4px}}h2{{font-size:22px;margin:44px 0 8px;padding-top:18px;border-top:1px solid var(--line)}}
h3{{font-size:15px;color:var(--accent);margin:22px 0 8px;font-weight:600}}.muted{{color:var(--muted)}}.pair{{display:grid;grid-template-columns:1fr 1fr;gap:10px}}
figure{{margin:0;background:var(--panel);border-radius:8px;overflow:hidden}}figure img{{width:100%;display:block}}figcaption{{padding:5px 12px 8px;font-size:13px;color:var(--muted)}}
.none div{{aspect-ratio:3/2;display:flex;align-items:center;justify-content:center;color:var(--muted)}}table{{border-collapse:collapse;width:100%;margin:8px 0}}
td,th{{border-bottom:1px solid var(--line);padding:6px 10px;text-align:left;font-size:14px;vertical-align:top}}th{{color:var(--muted);font-weight:500}}.ok{{color:var(--ok)}}.bad{{color:var(--bad)}}
@media(max-width:700px){{.pair{{grid-template-columns:1fr}}}}</style></head><body><main>
<h1>小白客厅 · V35 → V36</h1><p class="muted">从「四个房间 + 走廊、混用烧烤摊零件」改为一个开放式客餐厅，所有零件都换成家居专用的新模型。</p>
<h2>改了什么</h2><ul>
<li>去掉莫名其妙的隔墙。家具自己划分区域：北面是窗户和落地窗帘（中间是飘窗），东北是客厅（布艺沙发对着电视、茶几、单人沙发、边几、落地灯），西北是猫角（猫爬架、猫砂盆、猫窝），西面是博古架，西南是餐区（方餐桌、餐椅、餐边柜、冰箱），南面是玄关（入户门、鞋柜、衣帽架、快递箱）。</li>
<li>餐桌上的烧烤串和夜市餐具换成家常菜：米饭、炒菜、汤碗、筷子。</li>
<li>手纸彩蛋架按概念图改成圆形月洞门博古架：红木抽屉底座、两侧低矮的台阶柜，圆框里错落的格子摆着花瓶和招财猫。博古架两面都能用，背后留出走道可以躲人。耄耋从茶凳跳上底座后，沿 4 个格位螺旋往上 6 级拿到手纸。</li>
<li>新增 25 个家居零件：{len(used)} 种零件，共 {sum(used.values())} 件。仍沿用的旧零件只有：{"、".join(legacy) or "无"}（电视、冰箱、落地灯是交互/通用件）。</li>
<li>跳跃加强：起跳速度从 8.0 提到 10，最高能跳 54 cm（2.17 单位），空中速度 ×1.12，所以能从地面直接跳上 45 cm 高的烧烤摊椅子。</li></ul>
<h2>各模式适用性</h2><table><tr><th>模式</th><th>结论</th><th>说明</th></tr>{mode_rows}</table>
<h2>检查</h2><table><tr><th>项目</th><th>结果</th><th>数据</th></tr>{table}</table>
<h3>比例（4 单位 = 1 米）</h3><table><tr><th>物件</th><th>游戏内</th><th>现实参考</th></tr>{scale}</table>
<h2>画面对比</h2>{rows}
</main></body></html>'''
(dst / '小白客厅对比.html').write_text(page, encoding='utf-8')
print('REPORT_HOME_V36', dst / '小白客厅对比.html')
