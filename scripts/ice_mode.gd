extends Node3D
# The two ice modes, each on its own winter map. Both start with a 3-second countdown that holds
# everyone still; the lake under the ice is out; the last one standing wins.
#  踩踩冰 (mode 7, V55): three layers of square ice tiles. V69/V70: standing never breaks the ice; a
#   snowball shatters the tile it lands on at once. Everyone holds unlimited snowballs (left click) that
#   arc down, break the tile they land on and shove a player.
#  除除冰 (mode 8, V56): one big layer. Standing does nothing; the ice itself picks tiles in waves
#   that crack and give way 2.5 s later. Early waves are a few scattered tiles far apart in time;
#   later ones come faster and bigger, in irregular patches that close in round players.
# The host owns tiles, waves, falls and snowball hits; every peer draws the flying snowballs.
const Rules=preload("res://scripts/rules.gd")
const MELT_TIME=2.5
const COUNTDOWN=3.0
const THROW_SPEED=24.0
const SNOW_GRAVITY=20.0
const THROW_COOLDOWN=.45
const SHOVE=7.0
var game
var field:Node3D
var tiles={}
var cracks={}
var broken={}
var start_at=-1.0
var ranks={}
var balls=[]
var visuals=[]
var held={}
var held_hidden={}
var throw_at={}
var bot_goal={}
var bot_throw={}
var shaking={}
var snow:CPUParticles3D
var ball_mesh:SphereMesh
var ball_mat:StandardMaterial3D
var fall_y=1.5
var throws=0
var hits={"tile":0,"player":0}
var tile_index={}
var grid_count=0
var tile_size=3.6
var layer_tops=[]
var next_wave=-1.0
var wave_log=[]

func setup(g):
    game=g
    ball_mesh=SphereMesh.new();ball_mesh.radius=.17;ball_mesh.height=.34;ball_mesh.radial_segments=12;ball_mesh.rings=6
    ball_mat=StandardMaterial3D.new();ball_mat.albedo_color=Color("f4f8ff");ball_mat.roughness=.9
func map_changed(room):
    for key in tiles:set_tile(key,true)
    tiles.clear();cracks.clear();broken.clear();shaking.clear();bot_goal.clear();tile_index.clear();grid_count=0
    field=room.find_child("IceField",true,false)
    if field:
        fall_y=float(field.get_meta("fall_y",1.5))
        for n in field.get_children():
            if n.has_meta("ice_tile"):
                var key=str(n.get_meta("key"));tiles[key]=n;var parts=key.split("_");tile_index[key]=Vector2i(int(parts[1]),int(parts[2]))
                grid_count=maxi(grid_count,int(parts[1])+1)
        tile_size=float(field.get_meta("tile",3.6));layer_tops=Array(field.get_meta("layers",[]))
    if field and not is_instance_valid(snow):
        # Gentle snowfall over the arena.
        snow=CPUParticles3D.new();snow.amount=900;snow.lifetime=14.0;snow.preprocess=14.0
        snow.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX;snow.emission_box_extents=Vector3(30,1,30);snow.position=Vector3(0,42,0)
        snow.direction=Vector3(0,-1,0);snow.spread=12;snow.initial_velocity_min=1.5;snow.initial_velocity_max=3.0;snow.gravity=Vector3(.3,-.6,.1)
        var q=SphereMesh.new();q.radius=.05;q.height=.1;q.radial_segments=6;q.rings=3;var m=StandardMaterial3D.new();m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;m.albedo_color=Color(1,1,1);q.material=m;snow.mesh=q
        add_child(snow)
    elif not field and is_instance_valid(snow):
        snow.queue_free();snow=null
func set_tile(key,whole:bool):
    var n=tiles.get(key)
    if not is_instance_valid(n):return
    n.collision_layer=1 if whole else 0
    var mesh=n.get_node_or_null("Ice")
    if mesh:
        mesh.visible=whole;mesh.position=Vector3.ZERO;mesh.set_instance_shader_parameter("crack",0.0)
func reset():
    cracks.clear();broken.clear();ranks.clear();balls.clear();bot_goal.clear();bot_throw.clear();throw_at.clear();held_hidden.clear();shaking.clear()
    for v in visuals:
        if is_instance_valid(v.node):v.node.queue_free()
    visuals.clear()
    for key in tiles:set_tile(key,true)
    start_at=-1.0;throws=0;hits={"tile":0,"player":0};next_wave=-1.0;wave_log.clear()
func ice_mode()->bool:return game.mode in [7,8]
func crack_time()->float:return MELT_TIME
func begin():
    if ice_mode():start_at=game.elapsed+COUNTDOWN
func counting()->bool:
    return ice_mode() and start_at>0 and game.elapsed<start_at
func countdown_text()->String:
    if not ice_mode() or game.phase!="playing" or start_at<0:return ""
    var left=start_at-game.elapsed
    if left>0:return str(int(ceil(left)))
    return "开始！" if left>-.8 else ""
func freeze(p)->bool:
    # Host, from attractions.before_motion: nobody moves or jumps during the countdown.
    if not counting():return false
    p.velocity.x=0;p.velocity.z=0;p.velocity.y=minf(p.velocity.y,0);p.push=Vector3.ZERO;p.jump_queued=false
    return true
func crack(key,loud:bool=true):
    if broken.has(key) or cracks.has(key) or counting() or not tiles.has(key):return
    var at=tiles[key].global_position
    if game.mode==7:
        # 踩踩冰: a snowball shatters the tile on the spot.
        broken[key]=true;set_tile(key,false);game.effect.rpc("ice_break" if loud else "ice_shards",at,at,0);return
    cracks[key]=game.elapsed
    if loud:game.effect.rpc("ice_crack",at,at,0)
func tick(dt):
    if not field or counting():return
    if game.mode==8:melt_waves()
    var loud=0
    for key in cracks.keys():
        if game.elapsed-float(cracks[key])>=crack_time():
            cracks.erase(key);broken[key]=true;set_tile(key,false)
            # A whole wave can give way at once: shards for every tile, the sound for a couple.
            var at=tiles[key].global_position;game.effect.rpc("ice_break" if loud<2 else "ice_shards",at,at,0);loud+=1
    var standing=[]
    for p in game.players.values():
        if not p.alive or p.finished:continue
        if p.position.y<fall_y:fall(p);continue
        standing.append(p)
    for i in range(balls.size()-1,-1,-1):
        var b=balls[i];var next:Vector3=b.p+b.v*dt;b.v.y-=SNOW_GRAVITY*dt;b.t+=dt
        var owner=game.players.get(b.owner)
        var hit=game._ray(b.p,next,[owner.get_rid()] if owner else [])
        if hit:
            var c=hit.collider
            if c.has_meta("ice_tile"):crack(str(c.get_meta("key")));hits.tile+=1
            elif c is CharacterBody3D and c.get("pid")!=null and c.alive:
                var dir=Vector3(b.v.x,0,b.v.z);hits.player+=1
                game.skills.knockback(c,dir if dir.length()>.1 else Vector3.FORWARD,SHOVE,b.owner,3.0)
            game.effect.rpc("snow_hit",hit.position,hit.normal,0)
            balls.remove_at(i)
        elif b.t>3.5 or next.y<-2:balls.remove_at(i)
        else:b.p=next
    if game.players.size()>1 and standing.size()<=1 and game.phase=="playing":
        game._end_round("最后站着的人获胜" if standing.size()==1 else "所有人都掉进了冰湖")
func melt_waves():
    # 除除冰: early waves are 3 lone tiles every 3.6 s, far apart; later ones come faster (1.8 s) and bigger
    # (13 tiles), gathered into a few irregular patches of up to ~5 tiles that more and more often start near
    # a player. V69: patches grow tile by tile in random directions and never fill a 2 x 2 block, and they
    # keep apart from each other - no tight square clumps. About 90% of the field is gone by full time.
    if next_wave<0:next_wave=start_at
    if game.elapsed<next_wave:return
    var t=clampf((game.elapsed-start_at)/maxf(game.duration-COUNTDOWN,1.0),0,1)
    next_wave=game.elapsed+lerpf(3.6,1.8,t)
    var intact=[]
    for key in tiles:
        if not broken.has(key) and not cracks.has(key):intact.append(key)
    if intact.is_empty():return
    var count=mini(int(round(lerpf(3.0,13.0,t))),maxi(1,intact.size()/2))
    var patch_size=maxi(1,int(round(lerpf(1.0,4.6,t))))
    var apart=lerpf(6.0,3.5,t)  # cells between patch starts in one wave
    var picked={};var starts=[];var guard=0
    while picked.size()<count and guard<40:
        guard+=1
        var start=melt_start(intact,picked,starts,apart,t)
        if start=="":break
        starts.append(tile_index[start]);picked[start]=true
        var grown=[start]
        while grown.size()<patch_size and picked.size()<count:
            var next=melt_grow(grown,picked)
            if next=="":break
            grown.append(next);picked[next]=true
    var first=true
    for key in picked:crack(key,first);first=false
    wave_log.append({"t":t,"at":game.elapsed,"keys":picked.keys()})
func melt_start(intact:Array,picked:Dictionary,starts:Array,apart:float,t:float)->String:
    ## Where a patch begins: by a player now and then (more often later on), otherwise anywhere - but not
    ## within `apart` cells of this wave's other patches.
    var standing=game.players.values().filter(func(q):return q.alive and not q.finished)
    var tries=0
    while tries<24:
        tries+=1
        var key:String=intact[game.rng.randi_range(0,intact.size()-1)]
        if game.rng.randf()<t*.6 and not standing.is_empty():
            var q=standing[game.rng.randi_range(0,standing.size()-1)];var best=INF
            for k in intact:
                var d=Vector2(tiles[k].global_position.x-q.position.x,tiles[k].global_position.z-q.position.z).length()+game.rng.randf()*tile_size*1.5
                if d<best and not picked.has(k):best=d;key=k
        if picked.has(key):continue
        var c:Vector2i=tile_index[key];var ok=true
        for s in starts:
            if Vector2(c-s).length()<apart:ok=false;break
        if ok:return key
    return ""
func melt_grow(grown:Array,picked:Dictionary)->String:
    ## One more tile next to the patch (sideways more likely than diagonal), skipping any that would close a
    ## 2 x 2 block within this wave.
    var options=[];var total=0.0
    for g in grown:
        var c:Vector2i=tile_index[g]
        for off in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1),Vector2i(1,1),Vector2i(1,-1),Vector2i(-1,1),Vector2i(-1,-1)]:
            var key=key_of(c+off)
            if key=="" or picked.has(key) or broken.has(key) or cracks.has(key) or closes_square(c+off,picked):continue
            var w=1.0 if off.x==0 or off.y==0 else .45
            options.append([w,key]);total+=w
    if options.is_empty():return ""
    var roll=game.rng.randf()*total
    for o in options:
        roll-=o[0]
        if roll<=0:return o[1]
    return options[-1][1]
func closes_square(c:Vector2i,picked:Dictionary)->bool:
    for corner in [Vector2i(0,0),Vector2i(-1,0),Vector2i(0,-1),Vector2i(-1,-1)]:
        var o=c+corner;var full=true
        for d in [Vector2i(0,0),Vector2i(1,0),Vector2i(0,1),Vector2i(1,1)]:
            var cell=o+d
            if cell==c:continue
            var key=key_of(cell)
            if key=="" or not picked.has(key):full=false;break  # only this wave's own tiles shape the patch
        if full:return true
    return false
func key_of(c:Vector2i)->String:
    var key="0_%d_%d"%[c.x,c.y]
    return key if tiles.has(key) else ""
func layer_of(y:float)->int:
    var best=0
    for i in layer_tops.size():
        if absf(float(layer_tops[i])-y)<absf(float(layer_tops[best])-y):best=i
    return best
func key_at(pos:Vector3,layer:int)->String:
    var span=tile_size*grid_count
    return "%d_%d_%d"%[layer,int(floor((pos.x+span/2)/tile_size)),int(floor((pos.z+span/2)/tile_size))]
func path_clear(a:Vector3,b:Vector3)->bool:
    # Bots only head for a tile they can reach in a straight line over whole, uncracked ice
    # (their own tile may be cracking: that is what they are running from).
    var layer=layer_of(a.y);var start=key_at(a,layer);var steps=int(ceil(Vector2(b.x-a.x,b.z-a.z).length()/.9))
    for s in range(1,steps+1):
        var k=key_at(a.lerp(b,float(s)/steps),layer)
        if k==start:continue
        if not tiles.has(k) or broken.has(k) or cracks.has(k):return false
    return true
func fall(p):
    var others=0
    for q in game.players.values():
        if q!=p and q.alive and not q.finished:others+=1
    ranks[p.pid]=maxi(2,others+1)
    game.eliminate(p.pid,p.nickname+" 掉进了冰湖","fall")
func throw(p):
    if not game.is_host() or counting() or not p.alive or p.finished:return
    if game.elapsed-float(throw_at.get(p.pid,-9.0))<THROW_COOLDOWN:return
    throw_at[p.pid]=game.elapsed;throws+=1
    var pitch=p.pitch+.06
    var dir=Vector3(-sin(p.yaw)*cos(pitch),sin(pitch),-cos(p.yaw)*cos(pitch))
    var right=Vector3(cos(p.yaw),0,-sin(p.yaw))
    var origin=p.position+Vector3.UP*(p.eye_height()-.2)+right*.25+dir*.5
    var v=dir*THROW_SPEED
    balls.append({"p":origin,"v":v,"owner":p.pid,"t":0.0})
    game.effect.rpc("snowball",origin,v,p.pid)
func spawn_visual(from:Vector3,v:Vector3,id:int):
    var n=MeshInstance3D.new();n.mesh=ball_mesh;n.material_override=ball_mat;n.position=from;add_child(n)
    visuals.append({"node":n,"p":from,"v":v,"t":0.0})
    held_hidden[id]=game.elapsed+.35
func settle()->String:
    for p in game.players.values():
        var rank=1 if p.alive and not p.finished else int(ranks.get(p.pid,maxi(2,game.players.size())))
        p.score+=Rules.ice_points(rank,game.round_number)
    var left=game.players.values().filter(func(q):return q.alive and not q.finished).size()
    return "最后站着的人获胜" if left==1 else ("%d 人坚持到最后"%left if left>1 else "所有人都掉进了冰湖")
func removed(id):
    if held.has(id):
        if is_instance_valid(held[id]):held[id].queue_free()
        held.erase(id)
func state()->Dictionary:return {"ice_cracks":cracks,"ice_broken":broken,"ice_start":start_at}
func apply_state(s:Dictionary):
    cracks=s.get("ice_cracks",{});start_at=float(s.get("ice_start",-1.0))
    var b:Dictionary=s.get("ice_broken",{})
    if b.size()!=broken.size():
        broken=b
        for key in tiles:set_tile(key,not broken.has(key))
func hud_text()->String:
    var left=game.players.values().filter(func(q):return q.alive and not q.finished).size()
    return "还剩 %d 人站在冰上"%left
func bot_target(p)->Vector3:
    if counting() or not field:return p.position
    if game.mode==7 and game.elapsed>=float(bot_throw.get(p.pid,0.0)):
        bot_throw[p.pid]=game.elapsed+game.rng.randf_range(1.4,3.2)
        var best=null;var dist=22.0
        for q in game.players.values():
            if q==p or not q.alive or q.finished:continue
            var d=p.position.distance_to(q.position)
            if d<dist:best=q;dist=d
        if best:
            var origin=p.position+Vector3.UP*(p.eye_height()-.2)
            var to=best.position+Vector3.UP*.4-origin;var flat=Vector2(to.x,to.z).length()
            var t=flat/THROW_SPEED
            p.yaw=atan2(-to.x,-to.z);p.pitch=clampf(atan2(to.y+.5*SNOW_GRAVITY*t*t,flat)-.06,-1.2,1.2);throw(p)
    var key=str(bot_goal.get(p.pid,""))
    var goal:Node3D=tiles.get(key)
    var reached=goal!=null and Vector2(goal.global_position.x-p.position.x,goal.global_position.z-p.position.z).length()<.9
    if goal!=null and not path_clear(p.position,goal.global_position):goal=null
    var under=game._ray(p.position+Vector3.UP*.25,p.position-Vector3.UP*.6,[p.get_rid()])
    # Standing on cracking ice with nowhere far to go: pick a fresh tile now.
    if under and under.collider.has_meta("ice_tile") and cracks.has(str(under.collider.get_meta("key"))) and goal!=null and Vector2(goal.global_position.x-p.position.x,goal.global_position.z-p.position.z).length()<2.0:goal=null
    if goal==null or reached or broken.has(key) or cracks.has(key) or absf(goal.global_position.y-p.position.y)>2.0:
        # Next tile: intact, not cracking, on this layer, a few tiles away, away from others.
        var choices=[]
        for k in tiles:
            if broken.has(k) or cracks.has(k):continue
            var n:Node3D=tiles[k];var d=Vector2(n.global_position.x-p.position.x,n.global_position.z-p.position.z).length()
            if absf(n.global_position.y-p.position.y)>2.0 or d<2.5 or d>10.0 or not path_clear(p.position,n.global_position):continue
            var crowd=0.0
            for q in game.players.values():
                if q!=p and q.alive:crowd+=maxf(0,4.0-n.global_position.distance_to(q.position))
            if game.mode==8:
                # Keep away from ice that is already cracking.
                var c:Vector2i=tile_index[k]
                for ck in cracks:
                    var off:Vector2i=tile_index.get(ck,Vector2i(99,99))-c
                    if maxi(absi(off.x),absi(off.y))<=1:crowd+=3.0
            choices.append([crowd+game.rng.randf()*2.0,k])
        if choices.is_empty():return p.position
        choices.sort_custom(func(a,b):return a[0]<b[0])
        key=choices[0][1];bot_goal[p.pid]=key;goal=tiles[key]
    return Vector3(goal.global_position.x,p.position.y,goal.global_position.z)
func _process(dt):
    for i in range(visuals.size()-1,-1,-1):
        var v=visuals[i];var next:Vector3=v.p+v.v*dt;v.v.y-=SNOW_GRAVITY*dt;v.t+=dt
        var hit=game._ray(v.p,next,[]) if is_instance_valid(game) else {}
        if not is_instance_valid(v.node) or hit or v.t>3.5 or next.y<-2:
            if is_instance_valid(v.node):v.node.queue_free()
            visuals.remove_at(i);continue
        v.p=next;v.node.position=next
    # Cracking tiles shake harder and whiten as the two seconds run out.
    for key in shaking.keys():
        if not cracks.has(key):
            if is_instance_valid(tiles.get(key)) and not broken.has(key):set_tile(key,true)
            shaking.erase(key)
    for key in cracks:
        var n=tiles.get(key)
        if not is_instance_valid(n):continue
        var mesh=n.get_node_or_null("Ice")
        if not mesh:continue
        var k=clampf((game.elapsed-float(cracks[key]))/crack_time(),0,1);shaking[key]=true
        mesh.set_instance_shader_parameter("crack",k)
        var amp=.015+.07*k*k;var t=game.elapsed
        mesh.position=Vector3(sin(t*61+n.position.x)*amp,-k*.05,cos(t*53+n.position.z)*amp)
    sync_held()
func sync_held():
    var active=game.mode==7 and game.phase in ["playing","loading"] and field!=null
    for p in game.players.values():
        var show=active and p.alive and not p.finished and p.laugh_left<=0 and game.elapsed>=float(held_hidden.get(p.pid,0.0))
        if not show:
            if held.has(p.pid) and is_instance_valid(held[p.pid]):held[p.pid].hide()
            continue
        if not held.has(p.pid) or not is_instance_valid(held[p.pid]):
            var n=MeshInstance3D.new();n.mesh=ball_mesh;n.material_override=ball_mat;add_child(n);held[p.pid]=n
        var ball:MeshInstance3D=held[p.pid];ball.show()
        if p.pid==game.local_id() and not game.third_person:
            ball.hide()  # V69: the first-person view hand holds its own snowball (cat_feedback.gd)
        else:
            var s=p.body_scale() if p.has_method("body_scale") else 1.0
            ball.global_transform=Transform3D(Basis.IDENTITY,p.position+(Vector3(.42,p.body_height()*.52,-.32)*Vector3(s,1,s)).rotated(Vector3.UP,p.yaw))
