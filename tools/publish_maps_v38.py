"""Publish V38 (通宵网吧 and 电玩城 rebuilt with their own sets) into 咪哈游_Play after the pending pack passed its smoke test."""
from pathlib import Path
import shutil, hashlib, zipfile, json

R = Path(__file__).resolve().parents[1]
W = R.parent.resolve()
release = (W / '咪哈游_Play').resolve()
backup = (R / 'art_source' / 'v37_release_backup').resolve()
assert release.is_relative_to(W) and backup.is_relative_to(W)

pending = release / '咪哈游_v38_pending.pck'
official = release / '咪哈游.pck'
assert pending.exists() and pending.stat().st_size > 150_000_000
backup.mkdir(exist_ok=True)
saved = backup / '咪哈游_v37.pck'
if not saved.exists():
    shutil.copy2(official, saved)
pending.replace(official)

guide = '''咪哈游 V38 · 通宵网吧与电玩城重做

通宵网吧（40×52）：按真实网吧重新布局。南侧玻璃门、收银吧台、零食货架、饮料柜（饮料能喝）；
大厅是背靠背的电脑机位，可以从桌下蹲着钻过去；东墙两间玻璃包间（能走进去躲）；东北电竞台，西北网管室。
电玩城（扩大到 48×60）：全新设计。娃娃机（按 E 弹出奖品球）、气垫球桌、跳舞机、霓虹弹射台、
VR 体验转盘（站上去跟着转）、投篮机（能沿球道跑到篮筐下）、赛车模拟器、格斗街机、推币机、拳击机、
兑币机、大头贴机（能躲进去）、两个兑奖台（速递投递点）。
修正：没有冰箱的地图里，看不见的冰箱门碰撞体会挡路（已移除）；玻璃材质改为透明。
各模式：两张地图都能玩木头人、传递炸弹、拉栓会友、抢夺帽子、速递；涨潮仍只在攀登顶峰。
对比：「地图重制检查V38/网吧与电玩城对比.html」。

—— 以下为 V37 说明 ——
咪哈游 V37 · 奶蛙游乐园与奶蛙洗浴中心扩建重做

奶蛙游乐园：面积从 40×52 扩大到 56×68。新增旋转咖啡杯、海盗船、碰碰车、三个蹦床，都可以站上去跟着动；
滑梯换成带楼梯的滑梯塔，从楼梯走上平台就能滑下来。新的入口拱门、售票亭、小吃亭、野餐桌、冰淇淋车、气球车、
花坛、排队栏杆、路灯、长椅都是游乐园专用模型；速递投递点是两个套圈奖品摊。
奶蛙洗浴中心：面积从 40×52 扩大到 52×62。按中式洗浴中心重新布局：前台、拖鞋架、三个浴池（大浴池有奶蛙喷泉）、
淋浴区、搓澡间（床下能蹲着钻过）、汗蒸房（能走进去躲）、木质更衣柜、休息大厅（躺椅、按摩椅、茶水台）。
木头人守卫、终点线和各模式出生点会按地图大小自动放置。
各模式：两张地图都能玩木头人、传递炸弹、拉栓会友、抢夺帽子、速递；涨潮仍只在攀登顶峰。
对比：「地图重制检查V37/奶蛙乐园与洗浴中心对比.html」。

—— 以下为 V36 说明 ——
咪哈游 V36 · 小白客厅重做 + 跳跃加强

跳跃加强：起跳高度从 35 cm 提到 54 cm，空中移动快 12%。耄耋和奶蛙都能从地面直接跳上烧烤摊的椅子（45 cm）。
小白客厅重做为开放式客餐厅，去掉隔墙，家具自己划分区域：窗帘与飘窗，沙发对着电视，猫爬架和猫砂盆，
餐桌（蹲下可钻）与餐边柜、冰箱，玄关有鞋柜、衣帽架和快递箱。全部换成 25 个家居专用新零件，不再使用烧烤摊的桌子和烤串。
手纸彩蛋架改成圆形月洞门博古架（双面，红木抽屉底座，两侧台阶矮柜）。耄耋从茶凳起跳，沿博古架的格子螺旋往上取手纸。
修正：冰箱交互改为读取地图里的 FridgeAnchor，不会再找错位置。网吧东侧送货箱堆与售货机微调，消除一处走不进去的小角落。
各模式：木头人、传递炸弹、拉栓会友、抢夺帽子、速递都可在小白客厅进行；涨潮仍只在攀登顶峰。
检查：零件穿插 0、地面全连通、起跑线清空；152 段真实物理跳跃全部通过；14 项交互全部通过。
对比：「地图重制检查V36/小白客厅对比.html」。

—— 以下为 V35 说明 ——
咪哈游 V35 · 全部地图重新规划绕行与躲藏

小白客厅、通宵网吧、奶蛙洗浴中心、奶蛙游乐园、电玩城按烧烤摊的标准重新规划：每张图都有多条可绕圈的路线、
可躲藏的角落和下蹲才能钻过的桌底，中央木头人通道每隔几米有掩体。新增厨房台面、扶手椅、落地灯、售货机、
绿篱、围栏、爆米花车、洗手台等零件。攀登顶峰重做为三条完整攀登路线（南→北→南折返，高 32.6，最高水位 29.2），
路线各有特色：木板稳但长、窄横梁与滑动横梁、移动与升降平台；四层连接桥由旋转推杆守着，顶部有限载下沉板。
修正：木头人起跑位不再压在家具上（每张图自动为 12 人找空地）；电玩城与网吧照明提亮。
检查：七图零件穿插 0、地面全连通、起跑线清空；166 段真实物理跳跃全部通过；14 项交互全部通过。
对比：项目目录「地图重制检查V35/地图对比.html」。

—— 以下为 V34 说明 ——
咪哈游 V34 · 角色体型放大 + 下蹲

角色在游戏内的体型改为：耄耋 66 cm、奶蛙 76 cm（餐桌 75 cm）。模型、碰撞体、视角高度、名字/帽子/炸弹位置一起调整。
新增下蹲：按住 C 下蹲，可移动但速度减半；桌底只有 63 cm 高，站着进不去，蹲下才能钻过。
在桌下松开 C 时，若头顶有遮挡会保持下蹲，出来后自动站起。陪练遇到只能蹲着通过的低处会自动下蹲。
小白客厅的手纸架改为四个位置螺旋上升的搁板，放大后的耄耋仍能一路跳到顶端取得手纸。
检查：158 段真实物理跳跃全部通过；两名角色站立钻不过桌底、下蹲可以通过、松键保持下蹲、钻出后自动站起均通过；12 项交互全部通过。

—— 以下为 V33 说明 ——


双击“开始游戏.cmd”。显卡兼容问题使用“兼容模式启动.cmd”。联机时所有玩家需使用同一版本的完整文件夹。

七张地图全部用新的模块化零件重做：61 个独立零件（桌椅、烤炉、摊位、食物、纸箱堆、米袋、冰柜、煤气罐、
凳子堆、篷布屏风、灯笼、调料架、盘子堆等），每件带手工感的木板缝、歪斜、磨损与烘焙接触阴影。
比例统一为 4 游戏单位 = 1 米：耄耋约 44 cm、奶蛙约 56 cm，桌子 75 cm、烤炉 86 cm、盘子 24 cm、烤串 27 cm。
曼巴烧烤摊每个摊位从后到前为库存→备料台/烤炉→员工通道→出餐台；摊位后巷贯通可绕行，
篷布屏风与凳子堆遮挡视线，桌下可钻、踏凳可跳上桌。金属、木、塑料、食物、纸箱分别设置纹理与反光；
夜市照明为冷蓝夜色 + 灯笼 + 每摊三盏工作灯。奶蛙游乐园与电玩城设施交互保持可用。

检查：159 段真实物理跳跃全部通过；12 项交互全部通过；烧烤摊零穿插、零悬空、地面全部连通。
旧版与新版对比：项目目录“地图重制检查V33/地图对比.html”。
'''
(release / '先读我.txt').write_text(guide, encoding='utf-8-sig')
(release / '验证记录_v38.txt').write_text(guide, encoding='utf-8-sig')

zip_pending = W / '咪哈游_测试版_v38_pending.zip'
zip_final = W / '咪哈游_测试版.zip'
with zipfile.ZipFile(zip_pending, 'w', zipfile.ZIP_DEFLATED, compresslevel=6) as z:
    for file in sorted(release.rglob('*')):
        if file.is_file():
            z.write(file, Path(release.name) / file.relative_to(release))
with zipfile.ZipFile(zip_pending) as z:
    assert z.testzip() is None
    assert hashlib.sha256(z.read('咪哈游_Play/咪哈游.pck')).digest() == hashlib.sha256(official.read_bytes()).digest()
zip_pending.replace(zip_final)

manifest = dict(version=38, pack_bytes=official.stat().st_size,
                pack_sha256=hashlib.sha256(official.read_bytes()).hexdigest(),
                zip_bytes=zip_final.stat().st_size, previous_pack_backup=str(saved.relative_to(R)))
(R / 'tests' / 'release_v38.json').write_text(json.dumps(manifest, indent=2, ensure_ascii=False), encoding='utf-8')
print(json.dumps(manifest, ensure_ascii=False))
