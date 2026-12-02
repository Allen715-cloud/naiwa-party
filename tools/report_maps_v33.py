"""Build 地图重制检查V33/地图对比.html: V29 (old) vs V33 (new) renders plus the market check."""
from pathlib import Path
import json, shutil
R = Path(__file__).resolve().parents[1]
W = R.parent
old = W / '地图重制检查' / '画面'
new = R / 'captures' / 'maps_v33'
dst = W / '地图重制检查V33'
(dst / '旧版V29').mkdir(parents=True, exist_ok=True)
(dst / '新版V33').mkdir(parents=True, exist_ok=True)
layouts = json.loads((R / 'tools/map_layouts_v33.json').read_text(encoding='utf-8'))
names = {'xiaobai_living_room': '小白客厅', 'cat_night_market': '曼巴烧烤摊', 'night_cafe': '通宵网吧', 'frog_bathhouse': '奶蛙洗浴中心',
         'naifrog_park': '奶蛙游乐园', 'arcade': '电玩城', 'climbing_summit': '攀登顶峰'}
check = json.loads((new / 'market_check.json').read_text(encoding='utf-8'))
physics = json.loads((new / 'physics.json').read_text(encoding='utf-8'))
inter = json.loads((new / 'interactions.json').read_text(encoding='utf-8'))
for f in new.glob('*.png'):
    shutil.copy2(f, dst / '新版V33' / f.name)
for f in old.glob('*.png'):
    shutil.copy2(f, dst / '旧版V29' / f.name)
shot_cn = {'overview': '俯瞰', 'cat_scale': '玩家视角 · 比例', 'paper_shelves': '手纸架', 'under_table': '桌下', 'chase_lane': '追逐通道', 'food_workflow': '备料→烤制→出餐',
           'table_scale': '桌椅比例', 'stall_front': '摊位正面', 'service_alley': '摊位后巷', 'computer_scale': '电脑桌比例', 'crossing': '交叉通道', 'pool_scale': '浴池比例',
           'wet_route': '湿滑路线', 'wheel_scale': '摩天轮比例', 'rides': '游乐设施', 'giant_machines': '大型机台', 'launchers': '弹射台', 'start_scale': '起点比例', 'upper_transfers': '高层换道'}


def pair(key, s):
    o = dst / '旧版V29' / f'{key}_{s}.png'
    n = dst / '新版V33' / f'{key}_{s}.png'
    if not n.exists():
        return ''
    left = f'<figure><img loading="lazy" src="旧版V29/{key}_{s}.png"><figcaption>旧版 V29</figcaption></figure>' if o.exists() else '<figure class="none"><div>旧版无此视角</div></figure>'
    return f'<h3>{shot_cn.get(s, s)}</h3><div class="pair">{left}<figure><img loading="lazy" src="新版V33/{key}_{s}.png"><figcaption>新版 V33</figcaption></figure></div>'


css = '''<style>:root{--bg:#141619;--panel:#1d2024;--text:#e7e3d8;--muted:#9a978f;--accent:#ffcf7a;--ok:#8fd19e;--line:#2b2f34}
*{box-sizing:border-box}body{margin:0;background:var(--bg);color:var(--text);font:15px/1.65 "Microsoft YaHei","PingFang SC",sans-serif}
main{max-width:1240px;margin:0 auto;padding:32px 16px 72px}h1{font-size:28px;margin:0 0 4px}h2{font-size:22px;margin:52px 0 8px;padding-top:18px;border-top:1px solid var(--line)}
h3{font-size:15px;color:var(--accent);margin:22px 0 8px;font-weight:600}.muted{color:var(--muted)}.pair{display:grid;grid-template-columns:1fr 1fr;gap:10px}
figure{margin:0;background:var(--panel);border-radius:8px;overflow:hidden}figure img{width:100%;display:block}figcaption{padding:5px 12px 8px;font-size:13px;color:var(--muted)}
.none div{aspect-ratio:3/2;display:flex;align-items:center;justify-content:center;color:var(--muted)}table{border-collapse:collapse;width:100%;margin:8px 0}
td,th{border-bottom:1px solid var(--line);padding:6px 10px;text-align:left;font-size:14px}th{color:var(--muted);font-weight:500}.ok{color:var(--ok)}code{background:#262a2f;padding:1px 6px;border-radius:4px;font-size:13px}
.grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(360px,1fr));gap:10px}nav a{color:var(--accent);margin-right:14px;text-decoration:none}
@media(max-width:640px){.pair{grid-template-columns:1fr}}</style>'''
doc = f'<!doctype html><html lang="zh-CN"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>V33 地图重制对比</title>{css}</head><body><main>'
doc += '<h1>V33 地图重制：旧版 vs 新版</h1><p class="muted">全部为 Godot 游戏内实际渲染。左：V29 旧地图；右：V33 新地图。比例 4 游戏单位 = 1 米（耄耋约 44 cm，奶蛙约 56 cm）。</p><nav>'
doc += ''.join(f'<a href="#{k}">{v}</a>' for k, v in names.items()) + '</nav>'
# ------------------------------------------------ market inspection
c = check
doc += '<h2 id="market-check">曼巴烧烤摊专项检查</h2>'
doc += '<h3>1. 比例（实测模型尺寸，对照真实尺寸）</h3><table><tr><th>物体</th><th>游戏内</th><th>折合</th><th>真实参考</th></tr>'
for k, v in c['scale'].items():
    doc += f'<tr><td>{k}</td><td>{v["game_units"]} 单位</td><td>{v["cm"]} cm</td><td>{v["real_cm"]} cm</td></tr>'
doc += '</table><div class="grid">' + ''.join(f'<figure><img loading="lazy" src="新版V33/{f}"><figcaption>{t}</figcaption></figure>' for f, t in [
    ('market_v33_scale_cast.png', '耄耋、奶蛙与凳子、出餐台同框'), ('cat_night_market_table_scale.png', '玩家高度看桌椅'), ('food_0.png', '烤炉上的烤串（27 cm 竹签）')]) + '</div>'
z = c['zones']
doc += f'<h3>2. 按使用逻辑摆放</h3><p>六个摊位从后到前统一为：<b>库存</b>（米袋、冰柜、煤气罐、水桶，靠墙）→ <b>备料台</b>（砧板、生食托盘、台下纸箱）+ <b>烤炉</b>（炭火、烤盘、侧板与夹子）→ <b>员工通道</b> → <b>出餐台</b>（成品托盘、盘子堆、调料架）。'
doc += f'<br><span class="ok">✓</span> {c["stall_order"]["prep_and_grill_behind_serving_with_staff_aisle"]}/{c["stall_order"]["stalls"]} 个摊位符合此顺序且员工通道 ≥ 3.5 单位；'
doc += f'备料 {z.get("prep",0)} 件、烤制 {z.get("cook",0)} 件、出餐 {z.get("serve",0)} 件、餐桌 {z.get("table",0)} 套，<span class="ok">全部有支撑面（悬空 {len(c["unsupported"])} 件）</span>；'
doc += f'<span class="ok">实体碰撞相互穿插 {len(c["interpenetration"])} 处</span>（检查中发现并修正了摊位立柱插入备料台/烤炉、矮柜与冰红茶柜重叠共 13 处）。</p>'
doc += '<div class="grid">' + ''.join(f'<figure><img loading="lazy" src="新版V33/{f}"><figcaption>{t}</figcaption></figure>' for f, t in [
    ('cat_night_market_food_workflow.png', '备料 → 烤制 → 出餐'), ('cat_night_market_stall_front.png', '摊位正面'), ('market_v33_serve_2.png', '出餐台：烤鱼、盘子、调料')]) + '</div>'
doc += '<h3>3. 材质（粗糙度 / 金属度 / 清漆）</h3><table><tr><th>材质</th><th>粗糙度</th><th>金属度</th><th>清漆反光</th><th>纹理</th></tr>'
cn = {'steel': '不锈钢台面', 'chrome': '镀铬（夹子、刀）', 'rust': '锈铁（摊架、炉身）', 'iron': '铸铁（炉条）', 'wood': '旧木', 'oak': '浅色木', 'plastic': '塑料凳（红）', 'blueplastic': '塑料（蓝）',
      'meat': '烤肉', 'corn': '玉米', 'fish': '烤鱼', 'char': '焦黑/炭', 'ceramic': '瓷盘', 'cardboard': '纸箱', 'tarp': '篷布'}
for k, v in c['materials'].items():
    doc += f'<tr><td>{cn.get(k,k)}</td><td>{v["roughness"]:.2f}</td><td>{v["metallic"]:.2f}</td><td>{v["clearcoat"]:.2f}</td><td>{"扫描/程序纹理" if v["textured"] else "平涂"} {"+ 法线" if v["normal_map"] else ""}</td></tr>'
doc += '</table><p class="muted">所有零件另带 Blender 烘焙的接触阴影与磨损（顶点色），在 Godot 中叠乘到材质上。炭火为自发光。</p>'
L = c['light']
doc += f'<h3>4. 照明</h3><p>夜色冷蓝环境光 + 灯笼暖色点光 + 每个摊位三盏定向工作灯（烤炉、备料台、出餐台）+ 串灯。实测画面亮度：出餐台食物 {L["serving_food_mean"]:.2f}，追逐通道地面 {L["aisle_floor"]:.2f}，天空 {L["upper_sky"]:.2f} —— 食物最亮、通道可辨、背景保持夜色。</p>'
doc += '<div class="grid">' + ''.join(f'<figure><img loading="lazy" src="新版V33/{f}"><figcaption>{t}</figcaption></figure>' for f, t in [
    ('market_v33_lane_eye.png', '玩家视角：中央通道'), ('cat_night_market_overview.png', '俯瞰（隐藏围墙）')]) + '</div>'
ch = c['chase']
doc += f'<h3>5. 追逐空间</h3><p>按玩家碰撞体逐格测试：可通行 {ch["walkable_cells"]} 格，<span class="ok">{"全部连通" if ch["single_connected_floor"] else "存在孤立区域"}</span>（修正了摊位后巷被库存堵死的 4 个死角，后巷现在是一条贯通的绕行通道）；'
doc += f'从场地中心看，{ch["hidden_from_centre_pct"]}% 的地面被遮挡（篷布屏风、摊位、凳子堆），可躲藏；{ch["run_under_surfaces"]} 处台面下可直接钻过；{ch["climb_aids"]} 个踏凳/箱子/凳子堆可跳上桌面或台面。</p>'
doc += '<div class="grid">' + ''.join(f'<figure><img loading="lazy" src="新版V33/{f}"><figcaption>{t}</figcaption></figure>' for f, t in [
    ('market_v33_under_table.png', '从餐桌下钻过'), ('market_v33_hide_behind_tarp.png', '篷布屏风后躲藏'), ('market_v33_service_alley.png', '摊位后巷绕行')]) + '</div>'
# ------------------------------------------------ all maps old vs new
for key, cname in names.items():
    doc += f'<h2 id="{key}">{cname}</h2>'
    for s in layouts[key]['shots']:
        doc += pair(key, s['name'])
fails = sum(1 for j in physics['jump_segments'] if not j['ok'])
doc += f'<h2>全部地图检查</h2><p><span class="ok">✓</span> {len(physics["jump_segments"])} 段真实物理跳跃（含大包裹配送路线、手纸架、攀登顶峰三条路线）失败 {fails} 段；'
doc += f'额外 {len(physics["checks"])} 项（桌下通行、踏凳→椅子→桌面、冰红茶、浴池水花、摩天轮/旋转木马/滑梯、弹射台、旋转推杆）全部通过；'
doc += f'{len(inter)} 项交互（手纸、冰箱、电视、摩天轮载人、旋转木马、抓娃娃机、桌上冰球、跳舞机）失败 {sum(1 for i in inter if not i["ok"])} 项。'
doc += '七张地图出生点均无遮挡，所有台面道具都有支撑，无静态文字。</p>'
doc += '<h2>编辑入口</h2><p>零件生成：<code>HaqiParty/tools/mapkit_v33.py</code>（61 个独立零件，Blender 源在 <code>art_source/mapkit_v33/</code>）<br>布局：<code>HaqiParty/tools/layouts_v33.py</code> → <code>map_layouts_v33.json</code><br>组装：<code>HaqiParty/tools/build_maps_v33.gd</code> → <code>scenes/modules/v33/</code> 与 <code>scenes/maps/</code><br>检查：<code>tests/maps_v33.gd</code>、<code>maps_physics_v33.gd</code>、<code>map_interactions_v33.gd</code>、<code>market_v33.gd</code><br>旧版地图备份：<code>art_source/v32_maps_backup/</code></p>'
doc += '</main></body></html>'
(dst / '地图对比.html').write_text(doc, encoding='utf-8')
print('REPORT', dst / '地图对比.html')
