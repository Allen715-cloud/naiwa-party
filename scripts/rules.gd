extends RefCounted
## Pure functions shared by authority and presentation; covered by tests.
# V89: mode 9 (the dark mode, scripts/dark_mode.gd); V91: named Chaos Crate Brawl (the user's pick, "ccb" like 传传爆 / 冲冲榜).
# V108: mode 10 车车爆 (scripts/rally_mode.gd) on its own map; V110: finished, in the regular rotation.
const MODE_NAMES = ["木头人", "传传爆", "谁是狙神", "抢夺帽子", "冲冲榜", "速递", "玻璃桥", "踩踩冰", "除除冰", "Chaos Crate Brawl", "车车爆"]
const TAGS = ["", "", "", "", "", "", "", "", "", "", ""]
const SCHEDULED=[0,1,2,3,4,5,6,7,8,9,10]   # the modes Rules.schedule deals (8 of these per match)
const MAX_PLAYERS=12
# V57: 速递 teams are red / yellow / blue / green (the trucks left to right). 谁是狙神 keeps red vs blue (slots 0 and 2).
# V108 车车爆 adds purple and orange (up to 6 cars).
const TEAM_NAMES=["红队","黄队","蓝队","绿队","紫队","橙队"]
const TEAM_COLORS=[Color("ff7a66"),Color("ffd34d"),Color("66b8ff"),Color("7fd67a"),Color("b88cff"),Color("ff9a3c")]
static func team_slot(mode:int,team:int)->int:return ([0,2][clampi(team,0,1)] if mode==2 else team)
static func team_name(mode:int,team:int)->String:return TEAM_NAMES[team_slot(mode,team)] if team>=0 and team<TEAM_NAMES.size() else ""
static func team_color(mode:int,team:int)->Color:return TEAM_COLORS[team_slot(mode,team)] if team>=0 and team<TEAM_COLORS.size() else Color("f0ddbc")
const MAP_NAME="小白客厅"
const CONTACT_RANGE=1.22
static func passive_success(roll: float, empowered: bool) -> bool:
    return empowered or roll<.15
static func revive_chance(triggers: int) -> float:
    return minf(.90,.09*(1+triggers))
static func can_revive(roll: float, triggers: int, revivals: int) -> bool:
    return revivals<9 and roll<revive_chance(triggers)
const DESCRIPTIONS = [
    "穿过场地抵达终点，按到达顺序计分。守卫回头时还在动就会被淘汰，但躲在鸟居柱子、雕像、纸人、灯笼或石头后面它就看不见你。\n河边浅滩走得慢，踏石之间要跳过去，没跳上只会掉进浅滩，不会淘汰。",
    "随机 1—2 人持有炸弹。击中他人即可传递，并刷新引信。\n引信随回合进程从 24 秒缩短至 8 秒。时间到，持弹者爆炸；幸存者得分。",
    "随机分为红蓝两队。一枪淘汰，只有 5 发，射后需 1.8 秒拉栓。\n可收集掉落弹药。人数较多的队伍获胜，全队（含淘汰者）得分。",
    "随机 1—3 人戴帽子，每人最多一顶。有效击打可从戴帽者手中抢走帽子。\n累计持帽时间越长，结算积分越多。已有帽子时不能再抢第二顶。",
    "从沙滩出发，沿着绕山三圈的赛道一路冲上山顶，按冲上山顶的先后顺序计分，越早到分越高。冲上山顶后还能自由走动，可以在山顶看别人爬，也可以跳下去。\n赛道上有扫杆、摆锤、传送带、风扇、会消失的霓虹地砖、来回漂的木筏和转盘，平台之间要真跳过去；带黄色承重标记的平台超员后会慢慢下沉。掉进海里不会淘汰，但会被送回沙滩起点重新爬。",
    "随机分成 1—4 队（红、黄、蓝、绿），每队在月台上有一辆自己颜色的货车，地上同色的线从出发点一直通到车里。\n小包裹在传送带上，2 分；大包裹在货架托盘和二楼，5 分。扛着包裹走进自家货车就记分，全队共享。携带会减速，大包裹不能快跑；被打中或被叉车撞到会掉落。",
    "每排两块玻璃，有的排里藏着一踩就碎的普通玻璃。自由往前跳，掉下去就淘汰。\n碎掉的玻璃不会复原，可以看别人怎么走。按走完玻璃桥的先后顺序计分。",
    "三层冰面一格一格叠在冰湖上，站在冰上不会碎，被雪球砸中的冰会立刻碎掉。左键扔雪球：砸碎冰面，砸中人会把人推开。\n掉进冰湖就淘汰，最后站着的人赢；越晚掉下去分越高。",
    "一大片冰面浮在冰湖上。倒计时后，冰面会一批一批地抖动、发白，2.5 秒后碎掉，站在上面就会掉下去淘汰。\n开始时只是零星几块，越到后面碎得越快、越多，一小片一小片地出现在各处。最后站着的人赢；越晚掉下去分越高。",
    "每个人随机出生在地图各处。3 秒倒计时后整张地图变暗，只能看清自己身边一小圈（越远越暗）；每人手上随机出现一件道具：手枪、木棍、冰红茶、篮球、拉栓步枪、石头、吉他、火箭筒、C4 炸药、巧克力冰棍、大果、大锤或匕首。E 可以捡起地上的道具。\nHP 50，打空就淘汰。每轮 60 秒，中间会打三次雷照亮全图；时间到还有不止一人活着，就换位置、重新发道具再来一轮，直到只剩一人。淘汰别人越多分越高，活到最后的人额外加分；C4 炸响则所有人淘汰，本局无人得分。",
    "两人一队开一辆车，从山脚的草原一路开到湖边营地。走到车旁按 E 上车，自己选坐主驾驶（按 1）还是副驾驶（按 2）；再按 E 下车，可以换位置。主驾驶 WASD 开车，按住 SHIFT 用加速槽加速；副驾驶按 W 从天窗探出半个身子，只有这时才能用道具和技能，按 S 坐回去。\n车身撞到路上的道具箱，副驾驶会拿到一件随机道具（只能拿一件，新的会顶掉旧的）：手枪、冰红茶（8 秒氮气）、篮球、石头、匕首、火箭筒、C4 炸药或震爆弹，左键使用；道具只对车有效，也会伤到自己的车。奶蛙 Q 大笑，会让附近敌队的主驾驶方向盘乱晃；耄耋 Q 哈气，5 秒内挡住敌车和敌人的道具。\n路上有机关：发卡弯山坡会飞快地滚下巨大的落石（砸中扣 5 点耐久并把车撞开）；路面上每局随机出现土堆（开过去加速中断、车速变慢）、油污（车会大幅打滑）和路障（撞上扣 5 点耐久）；山口隧道里只有车灯。出了隧道还要绕两道靠悬崖的盘山路爬上雪山。\n车有 20 点耐久：减到一半会爆胎打滑，停车下车，在冒烟的轮子旁按住左键 3 秒补胎；减到 0 车就开不动了，两人都下车，在车旁按住左键 6 秒修好。从悬崖掉下去会回到上一个检查点并要修车；开出路面太远超过 5 秒会被送回检查点（不用修车）；路边蓝白格子旗就是检查点。翻车 3 秒后自动摆正。两个人都在车上冲线才算，4 分钟到时按名次计分，没到终点的车按跑了多远排名。"
]
# V48 loading screen: three short lines per mode, and the keys that matter in it.
const BRIEFS = [
    ["跑到终点线就算赢", "守卫回头时不许动，转视角也不行", "越早到终点，分越高"],
    ["有人身上带着炸弹", "左键打中别人，就把炸弹传给他", "时间到还拿着炸弹会爆炸，活下来的人得分"],
    ["分成红蓝两队，一枪就淘汰", "只有 5 发子弹，每打一枪要拉栓", "活下来人多的队伍，全队得分"],
    ["有几个人头上戴着帽子", "左键打中戴帽子的人，帽子就归你", "戴帽子的时间越长，分越高"],
    ["沿着赛道一路冲上山顶", "看准机关再跳，掉进海里会被送回沙滩起点", "越早冲上山顶，分越高，到了山顶还能自由走动"],
    ["跟着地上自己队颜色的线，把包裹送进同色货车", "小包裹 2 分（传送带上），大包裹 5 分（货架和二楼）", "小心叉车，被打中或被撞到都会掉包"],
    ["每排有两块玻璃，有的一踩就碎", "往前跳，掉下去就淘汰", "越早走到对面，分越高"],
    ["左键扔雪球：砸中的冰立刻碎掉", "砸碎别人脚下的冰，砸到人会把人推开", "掉进冰湖就淘汰，最后站着的人赢"],
    ["冰面抖动发白，2.5 秒后就碎，赶紧离开", "一开始零星几块，越往后碎得越多、一片一片的", "掉进冰湖就淘汰，最后站着的人赢"],
    ["3 秒后整张地图变暗，只能看清身边一小圈", "左键用手上的道具，E 捡地上的道具，HP 50", "淘汰别人越多分越高，活到最后额外加分"],
    ["两人一辆车：按 E 上车，按 1 开车，按 2 坐副驾驶", "车身撞道具箱，副驾驶拿道具；按 W 从天窗探身才能用道具和技能", "两人都在车上冲线才算，按名次计分"]
]
const KEYS = [
    [["WASD", "移动"], ["SHIFT", "快跑"]],
    [["左键", "传炸弹"], ["SHIFT", "快跑"]],
    [["左键", "开枪"], ["右键", "开镜"], ["E", "捡弹药"]],
    [["左键", "抢帽子"], ["SHIFT", "快跑"]],
    [["空格", "跳跃"], ["SHIFT", "快跑"]],
    [["E", "拿起 / 放下"], ["左键", "击打"]],
    [["空格", "跳跃"], ["SHIFT", "快跑"]],
    [["左键", "扔雪球"], ["SHIFT", "快跑"], ["空格", "跳跃"]],
    [["WASD", "移动"], ["SHIFT", "快跑"], ["空格", "跳跃"]],
    [["左键", "用道具"], ["E", "捡道具"], ["右键", "步枪开镜"]],
    [["E", "上车 / 下车"], ["SHIFT", "加速"], ["W / S", "探身 / 坐下"], ["左键", "用道具 · 长按修车"], ["Q", "技能"]]
]
static func multiplier(round_number: int) -> float:
    return 1.0 + (round_number - 1) * 0.25
static func finish_points(rank: int, total: int, round_number: int) -> int:
    return int(round(maxi(3, 10 - (rank - 1)) * multiplier(round_number)))
static func survival_points(round_number: int) -> int:
    return int(round(10 * multiplier(round_number)))
static func fuse(remaining: float, duration: float) -> float:
    return lerpf(8.0, 24.0, clampf(remaining / duration, 0, 1))
static func team_result(red: int, blue: int) -> int:
    if red == blue: return -1
    return 0 if red > blue else 1
static func schedule(rng: RandomNumberGenerator) -> Array:
    var result: Array = []
    while result.size() < 8:
        var bag = SCHEDULED.duplicate()
        for i in range(bag.size()-1, 0, -1):
            var j = rng.randi_range(0, i)
            var tmp = bag[i]; bag[i] = bag[j]; bag[j] = tmp
        if not result.is_empty() and result.back() == bag[0]:
            var tmp = bag[0]; bag[0] = bag[1]; bag[1] = tmp
        for mode in bag:
            if result.size() < 8: result.append(mode)
    return result
static func hat_count(count:int)->int:return clampi(int(ceil(count/4.0)),1,3)
static func courier_teams(count:int)->int:return clampi(int(ceil(count/3.0)),1,4)
# 玻璃桥: how many of the rows hide a fragile pane, so a short-handed room can still get across
# (V49, 6 rows: 2 alone, 4 with six players, every row from ten players).
static func glass_traps(count:int,rows:int)->int:return clampi(int(round(count*.5))+1,2,rows)
# V55 踩踩冰 / V56 除除冰: rank 1 for everyone still standing; a player who falls takes the rank after everyone
# still up (at least 2nd), so the last to fall scores most among the fallen and the first may score 0.
static func ice_points(rank:int,round_number:int)->int:return int(round(maxi(0,11-rank)*multiplier(round_number)))
# V89 mode 9: points per player eliminated, and a bonus for the last one standing.
static func dark_kill_points(kills:int,round_number:int)->int:return int(round(4*kills*multiplier(round_number)))
static func dark_last_points(round_number:int)->int:return int(round(10*multiplier(round_number)))
static func held_points(seconds:float,round_number:int)->int:return int(floor(seconds/6.0*multiplier(round_number)))
