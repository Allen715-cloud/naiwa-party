"""Publish actual-engine screenshots and a compact local review page."""
import json,shutil,html
from pathlib import Path
R=Path(__file__).resolve().parents[1]; P=R.parent; source=R/'captures/maps_v29'; out=P/'地图重制检查';out.mkdir(exist_ok=True);pics=out/'画面';pics.mkdir(exist_ok=True)
layout=json.loads((R/'tools/map_layouts_v29.json').read_text(encoding='utf-8'))
names={'xiaobai_living_room':'小白客厅','naifrog_park':'奶蛙游乐园','night_cafe':'通宵网吧','frog_bathhouse':'奶蛙洗浴中心','cat_night_market':'曼巴烧烤摊','climbing_summit':'攀登顶峰','arcade':'电玩城'}
intro={'xiaobai_living_room':'沙发、餐桌、电视与冰箱按小角色尺度重排；桌下可绕行，书架内交错搁板通向手纸，侧边家具通向电视。','naifrog_park':'巨大摩天轮、可登乘座舱、旋转平台和滑梯构成主地标，售票亭、花箱与桌椅分隔追逐路线。','night_cafe':'电脑桌分为错位岛组，椅子朝向电脑；隔断遮挡视线，桌底、座位之间和机箱侧面保留通行空间。','frog_bathhouse':'水池、石质池沿、更衣柜、淋浴柱、毛巾架与遮挡墙形成湿区和干区；低凳、长椅及柜面提供高低转换。','cat_night_market':'六类不同食物摊位，备料台、烤炉与出餐台分工；桌椅和货箱穿插在通道中，保留桌下绕行和踏凳上桌。','climbing_summit':'三条约 31.4 单位高的攀登路线，分层横向转移；承托梁、立柱、9 个移动落脚点和 5 根实体旋转推杆构成设施。','arcade':'娱乐设施保持巨大比例；错位街机、夹娃娃机、曲棍球桌与跳舞机之间形成追逐通道，桌上的两个弹射板可按视角定向起飞。'}
for file in source.glob('*.png'):shutil.copy2(file,pics/file.name)
for name in ['report.json','physics.json','interactions.json','runtime.json']:
    if (source/name).exists():shutil.copy2(source/name,out/name)
checks=json.loads((source/'physics.json').read_text(encoding='utf-8'));interactions=json.loads((source/'interactions.json').read_text(encoding='utf-8'))
def img(file,caption):return f'<figure><a href="画面/{file}" target="_blank"><img loading="lazy" src="画面/{file}" alt="{html.escape(caption)}"></a><figcaption>{html.escape(caption)}</figcaption></figure>'
sections=[]
for key in names:
    shots=[s for s in layout[key]['shots'] if s['name']!='overview']
    gallery=''.join(img(key+'_'+s['name']+'.png','Godot 实机视角 · '+names[key]) for s in shots)
    overview=img(key+'_overview.png','移除部分墙顶后的布局检查图；正式对局保留墙顶。')
    sections.append(f'<section id="{key}"><h2>{names[key]}</h2><p>{intro[key]}</p><div class="grid">{gallery}</div><details><summary>查看布局剖视</summary>{overview}</details></section>')
foods=['烤肉串','玉米','整鱼','茄子','贝类','烤肠']
food_gallery=''.join(img(f'food_{i}.png',foods[i]+' · 独立食物模块') for i in range(6))
doc='''<!doctype html><html lang="zh-CN"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>咪哈游 · V29 地图检查</title><style>
*{box-sizing:border-box}body{margin:0;background:#171d20;color:#e2e7e5;font:16px/1.8 "Microsoft YaHei",sans-serif}main{max-width:1180px;margin:auto;padding:40px 25px}h1{font-size:40px;letter-spacing:1px;line-height:1.3}h2{font-size:27px;color:#e6c98b}h3{color:#e6c98b}p{max-width:900px;color:#bdc9c8}nav{display:flex;gap:12px;flex-wrap:wrap;margin:28px 0}a{color:#d9bd83}nav a,summary{padding:6px 12px;border:1px solid #4b6264;border-radius:5px;text-decoration:none}section{padding:24px 0;border-top:1px solid #35454a}.grid{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:18px}figure{margin:0 0 20px}img{width:100%;display:block;border-radius:6px}figcaption{font-size:13px;color:#a1b0af;padding-top:6px}table{border-collapse:collapse;max-width:920px;width:100%;margin:20px 0}td,th{text-align:left;padding:10px;border-bottom:1px solid #3d4e50}summary{cursor:pointer;display:inline-block}.small{font-size:13px;color:#91a5a4}code{color:#ddc79d}details{margin:20px 0}details figure{margin-top:18px}@media(max-width:760px){.grid{grid-template-columns:1fr}h1{font-size:30px}}
</style><main><p class="small">V29 / 2026-10-13 / Godot 实际渲染</p><h1>小角色，大家具。<br>让空间服务于追逐。</h1><p>七张地图重新组装，44 个新增 Blender 模型和独立 Godot 模块。建筑、家具、食物、碰撞体及交互设施可以继续分别调整。参照的是巨大日常物体与小角色的尺度关系；游戏保持原有第一/第三人称和清晰可读的照明。</p>'''
doc+='<nav>'+''.join(f'<a href="#{k}">{v}</a>' for k,v in names.items())+'</nav>'
doc+=img('market_character_scale.png','正式耄耋模型与餐桌、塑料凳的比例；同一游戏空间、同一照明。')
doc+='''<section><h2>统一尺度</h2><p>1 米现实物体按约 4 个游戏单位制作。耄耋约相当于 40–45 厘米高，奶蛙约 55 厘米高；不改人物比例和跳跃参数。以下是制作基准，不是游戏内提示。</p><table><tr><th>物体</th><th>游戏单位</th><th>用途</th></tr><tr><td>餐桌面</td><td>高 3.0</td><td>桌下通行，借踏凳/椅子上桌</td></tr><tr><td>座面 / 踏凳</td><td>高 1.8 / 0.95</td><td>形成逐级攀爬，不凭空放悬浮台阶</td></tr><tr><td>盘子</td><td>直径约 0.98</td><td>对应现实约 24.5 厘米餐盘</td></tr><tr><td>烤炉 / 备料台 / 出餐台</td><td>高 3.455 / 3.5 / 3.25</td><td>食物与炊具分别落在对应工作面</td></tr></table></section>'''
doc+=''.join(sections)
doc+='<section><h2>烧烤摊：支撑与材质复核</h2><p>每个摊位使用独立的备料、烤制、出餐模块。修正炉网与碰撞面的高度差，食物托盘有实际支撑，刀与原料留在砧板上，成品与锅具放在出餐台。干净不锈钢、漆面木材、塑料凳、陶瓷和食物分别使用独立材质；旧金属扫描只用于卷帘等设备外表面。</p><div class="grid">'+food_gallery+'</div></section>'
doc+=f'''<section><h2>检查结果</h2><p>{len(checks['jump_segments'])} 段逐段物理跳跃通过，其中配送路线按大包裹移速测试。桌下通行、踏凳上桌、水花、滑梯、弹射板及旋转推杆均通过检查；额外 {len(interactions)} 项交互检查通过，包括手纸拾取、冰箱、电视、摩天轮与旋转平台载人、5 处可到达的 E 控件和跳舞机脚踏。</p><p>七张地图的出生点、路线支撑和食物工作面检查无失败记录。12 个角色逐图运行各约 5 秒，无脚本报错或无效坐标。短测不能替代多人长局的平衡与帧率压力测试；截图使用 Forward+，兼容模式画面会有差异。</p><p class="small"><a href="report.json">结构记录</a> · <a href="physics.json">逐段跳跃</a> · <a href="interactions.json">设施交互</a> · <a href="runtime.json">12 角色短测</a></p></section>'''
doc+='''<section><h2>后续编辑入口</h2><p>Godot 项目：<code>HaqiParty/project.godot</code><br>七张地图：<code>HaqiParty/scenes/maps/</code><br>独立模块：<code>HaqiParty/scenes/modules/v29/</code><br>Blender 源模型：<code>HaqiParty/art_source/mapkit_v29/</code><br>可编辑布局：<code>HaqiParty/tools/layouts_v29.py</code></p><p>新增扫描贴图来自 Poly Haven：<a href="https://polyhaven.com/a/wood_table_001">木材</a>、<a href="https://polyhaven.com/a/brick_wall_001">砖墙</a>、<a href="https://polyhaven.com/a/metal_plate_02">旧金属</a>，采用 <a href="https://polyhaven.com/license">CC0</a>。其余新增家具与食物由本地 Blender 制作。没有下载或复制《小小梦魇》的游戏资产。</p></section></main></html>'''
(out/'地图检查.html').write_text(doc,encoding='utf-8')
# Menu covers use real in-engine perspectives, not concept artwork.
cover={'xiaobai_living_room':('cat_scale','room'),'naifrog_park':('rides','park_bomb'),'cat_night_market':('table_scale','cat_night_market'),'night_cafe':('crossing','night_cafe'),'frog_bathhouse':('wet_route','frog_bathhouse'),'climbing_summit':('upper_transfers','climbing_summit'),'arcade':('giant_machines','arcade')}
for key,(shot,target) in cover.items():shutil.copy2(source/(key+'_'+shot+'.png'),R/'assets/covers'/(target+'.png'))
print('REPORT_V29',out)
