"""地图重制检查V38/网吧与电玩城对比.html: V37 (before) vs V38 for 通宵网吧 and 电玩城."""
from pathlib import Path
import json, shutil, html
R = Path(__file__).resolve().parents[1]
W = R.parent
before_dir = W / '地图重制检查V35' / '新版V35'
after_dir = R / 'captures/maps_v35'
dst = W / '地图重制检查V38'
for sub in ('旧版V37', '新版V38'):
    (dst / sub).mkdir(parents=True, exist_ok=True)
keys = {'night_cafe': '通宵网吧', 'arcade': '电玩城'}
for key in keys:
    for f in before_dir.glob(key + '_*.png'):
        shutil.copy2(f, dst / '旧版V37' / f.name)
    for f in after_dir.glob(key + '_*.png'):
        shutil.copy2(f, dst / '新版V38' / f.name)
checks = {key: json.loads((after_dir / f'check_{name}.json').read_text(encoding='utf-8'))[key] for key, name in keys.items()}
physics = json.loads((after_dir / 'physics.json').read_text(encoding='utf-8'))
inter = json.loads((after_dir / 'interactions.json').read_text(encoding='utf-8'))
rides = json.loads((after_dir / 'park_rides.json').read_text(encoding='utf-8'))
fac = json.loads((after_dir / 'arcade_cafe.json').read_text(encoding='utf-8'))
layouts = json.loads((R / 'tools/map_layouts_v35.json').read_text(encoding='utf-8'))
old = {'night_cafe': dict(n=90, walk=1254, guard=78.0), 'arcade': dict(n=58, walk=1187, guard=69.4)}
ZH = {'arcade machines registered': '机器全部注册（4 台娃娃机、2 张气垫球、1 台跳舞机）', 'map size follows the layout': '守卫、终点线按 48×60 放置',
      'claw machine fires prize balls': '娃娃机按 E 后弹出奖品球', 'air-hockey puck moves': '气垫球桌的球会动（撞人）',
      'neon jump pad launches': '霓虹弹射台把人弹起', 'VR pods carry a rider': 'VR 转盘带着人转', 'basketball lane walks up to the hoop': '投篮机球道能走上去到篮筐下',
      'net cafe chiller has twelve drinks': '网吧饮料柜有 12 瓶饮料', 'a drink can be reached and drunk': '饮料能拿到并喝掉'}
ok = lambda b: '<span class="ok">通过</span>' if b else '<span class="bad">未通过</span>'
shots = {
    'night_cafe': [('overview', '俯视'), ('lane_eye', '木头人起跑线视角'), ('pc_rows', '上网区：背靠背机位'), ('under_desk', '桌下可蹲着钻'),
                   ('counter', '收银吧台、零食架、饮料柜'), ('booth', '包间'), ('esports', '电竞区'), ('netadmin', '网管室（速递投递点）')],
    'arcade': [('overview', '俯视'), ('lane_eye', '木头人起跑线视角'), ('claw_wall', '娃娃机墙'), ('vr_hockey', 'VR 转盘与气垫球'),
               ('basketball', '投篮机'), ('dance', '跳舞机'), ('fight_row', '格斗街机、赛车'), ('entrance', '入口：兑币机、大头贴')],
}


def fig(path, cap):
    if (dst / path).exists():
        return f'<figure><img src="{path}" loading="lazy"><figcaption>{cap}</figcaption></figure>'
    return f'<figure class="none"><div>旧版无此视角</div><figcaption>{cap}</figcaption></figure>'


modes = {
    'night_cafe': [
        ('木头人', '适用', '起跑线在南侧玻璃门前，守卫在北墙前；成排的电脑、空调柜、易拉宝挡住视线，也可以从桌下蹲着钻过一排排机位。'),
        ('传递炸弹', '适用', '机位排、包间、吧台都能绕圈；包间可以躲进去。'),
        ('拉栓会友', '适用', '地面全连通；机位排之间的过道是交火通道。'),
        ('抢夺帽子', '适用', '桌底、包间、电竞台都能用来甩人。'),
        ('速递', '适用', '两个网管室货架是投递点（主机箱→显示器箱→机箱堆→钢货架）。'),
        ('涨潮', '不适用', '涨潮是「攀登顶峰」专属模式。'),
    ],
    'arcade': [
        ('木头人', '适用', '起跑线在南侧入口，守卫在北端；VR 转盘、霓虹柱、气垫球桌挡住视线。'),
        ('传递炸弹', '适用', 'VR 转盘、气垫球桌、兑奖台都能绕圈；大头贴机可以躲进去，弹射台能快速脱身。'),
        ('拉栓会友', '适用', '地面全连通；娃娃机弹出的球和气垫球都会把人撞开。'),
        ('抢夺帽子', '适用', '投篮机球道、跳舞机、弹射台提供高处和机关。'),
        ('速递', '适用', '两个兑奖台是投递点（娃娃筐→奖品箱→礼盒→柜台）。'),
        ('涨潮', '不适用', '涨潮是「攀登顶峰」专属模式。'),
    ],
}
summary = {
    'night_cafe': [
        '面积保持 40×52（和小白客厅一样只改内容和布局）。',
        '按真实网吧重新布局：南侧玻璃门、收银吧台（会员卡机、零食）、零食货架、开放式饮料柜（饮料能喝）、饮水机；大厅是背靠背的电脑机位（显示器、键盘、主机、泡面、电竞椅），中间过道有空调柜和易拉宝；东墙两间玻璃包间；东北是电竞台和大屏幕；西北是网管室（服务器机柜、备用硬件货架）。',
        '原来借用的木箱、纸箱、凳子堆、吧台、冰柜、沙发茶几全部换成网吧专用的新模型。',
    ],
    'arcade': [
        '面积从 40×52 扩大到 48×60，按新设计重做（不沿用旧版设施）。',
        '可互动：娃娃机（按 E 弹出奖品球撞人）、气垫球桌（球在桌面来回撞人）、跳舞机（踩踏板，节奏波会把人弹飞）、霓虹弹射台。',
        '新设施：VR 体验转盘（蛋形座椅，站上去跟着转）、投篮机（可以沿球道跑到篮筐下）、赛车模拟器、格斗街机、推币机、拳击机、兑币机、大头贴机（能躲进去）、兑奖台、霓虹柱、休息长凳。',
    ],
}
sections = ''
for key, name in keys.items():
    c = checks[key]; ch = c['chase']
    rows = [
        ('零件穿插', not c['interpenetration'], f"{len(c['interpenetration'])} 处"),
        ('悬空道具', not c['unsupported'], f"{len(c['unsupported'])} 件"),
        ('木头人起跑线 12 人位', not c['start_line_blocked'], '全部空地'),
        ('地面全连通', ch['single_connected_floor'] and not ch['isolated'], f"{ch['walkable_cells']} 格可走（旧版 {old[key]['walk']}），孤立 {len(ch['isolated'])} 格"),
        ('只能下蹲通过的格子', True, f"{ch['crouch_only_cells']} 格"),
        ('可绕圈的障碍岛', ch['run_around_islands'] >= 8, f"{ch['run_around_islands']} 个"),
        ('木头人视线被遮挡', ch['hidden_from_guardian_pct'] >= 40, f"{ch['hidden_from_guardian_pct']}%（旧版 {old[key]['guard']}%）"),
    ]
    seg = [r for r in physics['jump_segments'] if r['map'] == name]
    rows.append(('速递投递路线真实跳跃', bool(seg) and all(r['ok'] for r in seg), f"{sum(r['ok'] for r in seg)}/{len(seg)} 段"))
    if key == 'arcade':
        rows += [('交互：' + r['label'].replace('reachable E control: ', 'E 键可用：'), r['ok'], '') for r in inter if 'control' in r['label'] or 'dance' in r['label']]
    for r in fac:
        if (key == 'night_cafe') == ('drink' in r['label']):
            rows.append(('设施：' + ZH.get(r['label'], r['label']), r['ok'], r['data']))
    table = ''.join(f'<tr><td>{html.escape(a)}</td><td>{ok(b)}</td><td>{html.escape(str(d))}</td></tr>' for a, b, d in rows)
    mode_rows = ''.join(f'<tr><td>{a}</td><td class="{"ok" if b == "适用" else "bad"}">{b}</td><td>{d}</td></tr>' for a, b, d in modes[key])
    imgs = ''.join(f'<h3>{cap}</h3><div class="pair">{fig(f"旧版V37/{key}_{s}.png", "旧版 V37")}{fig(f"新版V38/{key}_{s}.png", "新版 V38")}</div>' for s, cap in shots[key])
    items = ''.join(f'<li>{t}</li>' for t in summary[key])
    sections += f'''<h2 id="{key}">{name}</h2><ul>{items}<li>零件 {old[key]["n"]} → {len(layouts[key]["modules"])} 件，{c["module_types"]} 种。</li></ul>
<h3>各模式适用性</h3><table><tr><th>模式</th><th>结论</th><th>说明</th></tr>{mode_rows}</table>
<h3>检查</h3><table><tr><th>项目</th><th>结果</th><th>数据</th></tr>{table}</table>{imgs}'''
total_ok = physics['failed_jumps'] == 0 and all(r['ok'] for r in inter + rides + fac)
page = f'''<!doctype html><html lang="zh"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>网吧与电玩城 V38</title>
<style>:root{{--bg:#141619;--panel:#1d2024;--text:#e7e3d8;--muted:#9a978f;--accent:#ffcf7a;--ok:#8fd19e;--bad:#e88e7a;--line:#2b2f34}}
*{{box-sizing:border-box}}body{{margin:0;background:var(--bg);color:var(--text);font:15px/1.65 "Microsoft YaHei","PingFang SC",sans-serif}}
main{{max-width:1240px;margin:0 auto;padding:32px 16px 72px}}h1{{font-size:28px;margin:0 0 4px}}h2{{font-size:24px;margin:52px 0 8px;padding-top:18px;border-top:1px solid var(--line)}}
h3{{font-size:15px;color:var(--accent);margin:22px 0 8px;font-weight:600}}.muted{{color:var(--muted)}}.pair{{display:grid;grid-template-columns:1fr 1fr;gap:10px}}
figure{{margin:0;background:var(--panel);border-radius:8px;overflow:hidden}}figure img{{width:100%;display:block}}figcaption{{padding:5px 12px 8px;font-size:13px;color:var(--muted)}}
.none div{{aspect-ratio:3/2;display:flex;align-items:center;justify-content:center;color:var(--muted)}}table{{border-collapse:collapse;width:100%;margin:8px 0}}
td,th{{border-bottom:1px solid var(--line);padding:6px 10px;text-align:left;font-size:14px;vertical-align:top}}th{{color:var(--muted);font-weight:500}}.ok{{color:var(--ok)}}.bad{{color:var(--bad)}}
nav a{{color:var(--accent);margin-right:14px;text-decoration:none}}@media(max-width:700px){{.pair{{grid-template-columns:1fr}}}}</style></head><body><main>
<h1>通宵网吧 · 电玩城 — V38</h1><p class="muted">两张地图都改用各自主题的专用模型并重新布局；电玩城是全新设计。</p>
<nav><a href="#night_cafe">通宵网吧</a><a href="#arcade">电玩城</a></nav>
<p>全部地图回归：{len(physics["jump_segments"])} 段真实物理跳跃，失败 {physics["failed_jumps"]}；交互 {sum(r["ok"] for r in inter)}/{len(inter)}；游乐园设施 {sum(r["ok"] for r in rides)}/{len(rides)}；网吧/电玩城设施 {sum(r["ok"] for r in fac)}/{len(fac)}。{ok(total_ok)}</p>
{sections}</main></body></html>'''
(dst / '网吧与电玩城对比.html').write_text(page, encoding='utf-8')
print('REPORT_V38', dst / '网吧与电玩城对比.html')
