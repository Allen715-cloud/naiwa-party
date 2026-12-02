extends RefCounted
const NAMES=["小白客厅","奶蛙游乐园","通宵网吧","奶蛙洗浴中心","曼巴烧烤摊","攀登顶峰","电玩城","玻璃桥","小超市","雪地冰场","冰湖广场","快递分拣中心","彼岸参道","高原赛道"]
const FILES=["xiaobai_living_room","naifrog_park","night_cafe","frog_bathhouse","cat_night_market","climbing_summit","arcade","glass_bridge","mini_mart","ice_field","ice_plaza","depot","yomi_shrine","rally_track"]
# Modes that always play on their own map (木头人 / 冲冲榜 / 速递 / 玻璃桥 / 踩踩冰 / 除除冰); those maps never host other modes.
const FIXED={0:"彼岸参道",4:"攀登顶峰",5:"快递分拣中心",6:"玻璃桥",7:"雪地冰场",8:"冰湖广场",10:"高原赛道"}  # V108: 车车爆
## V84 训练营 also opens these mode maps, in their own mode (the course traps and the sea / the parcels, belts and
## truck all work) so players can learn them: 冲冲榜 and 速递.
const TRAINING_FIXED={"攀登顶峰":4,"快递分拣中心":5}   # V117 (the user): 车车爆 is in real matches now, so it left 训练营
static func training_maps()->Array:
    var out=MODES_FOR.keys()  # (V89: the depot is in MODES_FOR now too - list each map once)
    for n in TRAINING_FIXED:
        if n not in out:out.append(n)
    return out
static func scene_path(name:String)->String:
    return "res://scenes/maps/%s.tscn"%FILES[maxi(0,NAMES.find(name))]
static func cover_path(name:String)->String:
    var i=NAMES.find(name)
    return "res://assets/covers/%s.png"%(["room","park_bomb","night_cafe","frog_bathhouse","cat_night_market","climbing_summit","arcade","glass_bridge","mini_mart","ice_field","ice_plaza","depot","yomi_shrine","rally_track"][maxi(0,i)])
# V59: which shared maps host which of the remaining modes (传传爆 1 / 谁是狙神 2 / 抢夺帽子 3), as the user assigned them.
# V89: the new mode 9 can be dealt every shared map, and the 速递 depot too (its only other mode).
const MODES_FOR={"小白客厅":[1,3,9],"奶蛙游乐园":[1,2,3,9],"通宵网吧":[2,9],"奶蛙洗浴中心":[1,3,9],"曼巴烧烤摊":[1,2,3,9],"电玩城":[1,2,3,9],"小超市":[1,2,3,9],"快递分拣中心":[9]}
static func maps_for(mode:int)->Array:
    var out=[]
    for n in MODES_FOR:
        if mode in MODES_FOR[n]:out.append(n)
    return out
static func schedule(modes:Array,rng:RandomNumberGenerator)->Array:
    ## Exclusive modes go to their own map. V69: the shared-map rounds get distinct maps that can host their
    ## modes, drawn so that every shared map is equally likely to turn up in a game - a map hosting three
    ## modes no longer comes round more often than one hosting a single mode (see balance_weights).
    var result=[];var shared=[]
    for i in modes.size():
        if FIXED.has(modes[i]):result.append(FIXED[modes[i]])
        else:result.append("");shared.append(i)
    var wanted=shared.map(func(i):return modes[i])
    var picks=draw_maps(wanted,rng)
    for k in shared.size():result[shared[k]]=picks[k]
    return result
static func draw_maps(wanted:Array,rng:RandomNumberGenerator)->Array:
    ## Distinct maps for these shared modes: a whole set drawn with the balancing weights, then a random
    ## valid order. Falls back to one pick per round (repeats allowed) if no distinct set fits.
    var sets=valid_sets(wanted);var weights=balance_weights()
    if sets.is_empty():
        var picks=[]
        for m in wanted:
            var pool=maps_for(m)
            if pool.is_empty():pool=MODES_FOR.keys()
            picks.append(pool[rng.randi_range(0,pool.size()-1)])
        return picks
    var total=0.0;var scores=[]
    for s in sets:
        var w=1.0
        for n in s:w*=float(weights.get(n,1.0))
        scores.append(w);total+=w
    var roll=rng.randf()*total;var chosen:Array=sets[-1]
    for i in sets.size():
        roll-=scores[i]
        if roll<=0:chosen=sets[i];break
    var orders=assignments(wanted,chosen)
    return orders[rng.randi_range(0,orders.size()-1)]
static func valid_sets(wanted:Array)->Array:
    ## Every set of len(wanted) distinct shared maps that can host those modes one each (in some order).
    var names=MODES_FOR.keys();var out=[]
    for combo in combinations(names,wanted.size()):
        if not assignments(wanted,combo).is_empty():out.append(combo)
    return out
static func combinations(items:Array,k:int)->Array:
    if k==0:return [[]]
    if items.size()<k:return []
    var out=[]
    for c in combinations(items.slice(1),k-1):out.append([items[0]]+c)
    out.append_array(combinations(items.slice(1),k))
    return out
static func assignments(wanted:Array,maps:Array)->Array:
    ## Orders of these maps in which map i hosts wanted[i].
    if wanted.is_empty():return [[]]
    var out=[]
    for i in maps.size():
        if wanted[0] in MODES_FOR[maps[i]]:
            var rest=maps.duplicate();rest.remove_at(i)
            for tail in assignments(wanted.slice(1),rest):out.append([maps[i]]+tail)
    return out
static var _balance={}
static func balance_weights()->Dictionary:
    ## Per-map weights so that, over the games Rules.schedule deals (8 of the 10 modes, two left out at random),
    ## every shared map turns up equally often. Iterative scaling over the possible sets of shared modes.
    ## V89: the depot only hosts the new mode 9 - it isn't balanced with the rest (that would put mode 9 there
    ## nearly every time); it is scaled instead to get its fair share of mode 9's games (one in 8 maps).
    if not _balance.is_empty():return _balance
    var Rules=load("res://scripts/rules.gd");var dealt:Array=Rules.SCHEDULED;var cases=[];var with_mode={}   # V108: only the dealt modes
    # V110: every way of leaving out (dealt - 8) modes (3 of 11 now 车车爆 is dealt; it was 2 of 10)
    for out in combinations(dealt,dealt.size()-8):
        var wanted=[]
        for m in dealt:
            if m not in out and not FIXED.has(m):wanted.append(m);with_mode[m]=int(with_mode.get(m,0))+1
        cases.append(valid_sets(wanted))
    var target={}
    for n in BALANCE_EXEMPT:
        var t=0.0
        for m in MODES_FOR.get(n,[]):t+=float(with_mode.get(m,0))/cases.size()/maxf(maps_for(m).size(),1)
        target[n]=t
    var weights={}
    for n in MODES_FOR:weights[n]=1.0
    for it in 150:
        var seen=shares(cases,weights);var mean=0.0;var balanced=0
        for n in seen:
            if n not in BALANCE_EXEMPT:mean+=seen[n];balanced+=1
        mean/=maxi(balanced,1)
        for n in weights:
            var goal=float(target[n]) if n in BALANCE_EXEMPT else mean
            weights[n]*=sqrt(goal/maxf(seen[n],.000001))
    _balance=weights;return weights
const BALANCE_EXEMPT=["快递分拣中心"]
static func shares(cases:Array,weights:Dictionary)->Dictionary:
    ## Expected appearances per game of each shared map under these weights (cases equally likely).
    var seen={}
    for n in MODES_FOR:seen[n]=0.0
    for sets in cases:
        var total=0.0;var ws=[]
        for s in sets:
            var w=1.0
            for n in s:w*=float(weights[n])
            ws.append(w);total+=w
        for i in sets.size():
            for n in sets[i]:seen[n]+=ws[i]/total/cases.size()
    return seen