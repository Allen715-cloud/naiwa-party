extends Node3D
## V89 new mode (mode 9, its name not shown yet): everyone starts somewhere random on the map; after a 3-second
## countdown (normal light, free to move) the whole map goes dark - each player sees only a circle around
## themselves (3 ice tiles = 10.8 units, light fading with distance) - and a random item appears in everyone's
## hands. 50 HP each, shown on the left. A round is 60 s with three lightning flashes; while more than one player is
## left a new round starts (fresh spots, fresh items); the eliminated watch. Points per elimination, a bonus for the
## last one standing; a C4 going off eliminates everybody and nobody scores in this mode.
## Host: items, damage, rockets, C4, rounds. Every peer: the darkness, the lightning, the item models, the sounds.
const Rules=preload("res://scripts/rules.gd")
const MODE=9
const HP_MAX=50
const COUNTDOWN=3.0
const ROUND_TIME=60.0
const FORCED_C4_ROUND=8   # V90: from round 8 on, a C4 is planted somewhere as each round starts (no endless hiding)
const TILE=3.6            # an ice tile (踩踩冰 / 除除冰)
const VIEW_R=TILE*3       # how far you can see in the dark
const BLAST_R=TILE*1.5    # the rocket's blast: a circle 3 tiles across
const C4_TIME=40.0
## V90: 1.5 % an item (was 6.7 %): every player draws one, so with 8 players a round had a C4 43 % of the time; now ~11 %.
const C4_CHANCE=.015
const ROCKET_SPEED=30.0
const KINDS=["pistol","stick","tea","basketball","rifle","rock","guitar","bazooka","c4","popsicle","betel","hammer","dagger"]
const NAMES={"pistol":"手枪","stick":"木棍","tea":"冰红茶","basketball":"篮球","rifle":"拉栓步枪","rock":"石头","guitar":"吉他","bazooka":"火箭筒","c4":"C4 炸药","popsicle":"巧克力冰棍","betel":"大果","hammer":"大锤","dagger":"匕首"}
const AMMO={"pistol":20,"rifle":5,"bazooka":1,"betel":5}
## Melee: damage, cooldown (attack speed), reach, knock-back, lift, the moment the blow lands, the swing's length,
## the hit sound and how wide the arc is (dot product of facing and the target direction).
const MELEE={
	"stick":{"dmg":8,"cd":.6,"reach":2.5,"push":8.0,"lift":1.5,"delay":.14,"len":.45,"sfx":"dk_hit_wood","arc":.35},
	"rock":{"dmg":8,"cd":.6,"reach":1.7,"push":0.0,"lift":0.0,"delay":.12,"len":.40,"sfx":"dk_hit_rock","arc":.45},
	"guitar":{"dmg":7,"cd":.36,"reach":3.0,"push":8.0,"lift":1.5,"delay":.10,"len":.34,"sfx":"dk_hit_wood","arc":.25},
	"hammer":{"dmg":15,"cd":1.15,"reach":3.0,"push":15.0,"lift":4.0,"delay":.32,"len":.85,"sfx":"dk_hit_heavy","arc":.25},
	"dagger":{"dmg":9,"cd":.3,"reach":1.7,"push":0.0,"lift":0.0,"delay":.08,"len":.28,"sfx":"dk_hit_slash","arc":.45}}
## The guitar riff, one note per swing (string / fret from the tab), V94: 1-11 D#5, 2-14 C#5, 2-12 B4, 2-14 C#5, 1-11 D#5,
## 3-11 F#4, 1-11 D#5, 2-14 C#5 - then round again. (The notes are recorded from 吉他谱播放器.html: tools/guitar_record_v92.py.)
const RIFF=["gtr_ds5","gtr_cs5","gtr_b4","gtr_cs5","gtr_ds5","gtr_fs4","gtr_ds5","gtr_cs5"]
const MODELS={"pistol":"res://assets/models/dark/pistol.glb","stick":"res://assets/models/dark/stick.glb","tea":"res://assets/models/iced_tea_v24.glb",
	"rifle":"res://assets/models/rifle_v89.glb","rock":"res://assets/models/dark/rock.glb","guitar":"res://assets/models/dark/guitar.glb",
	"bazooka":"res://assets/models/dark/bazooka.glb","c4":"res://assets/models/dark/c4.glb","popsicle":"res://assets/models/dark/popsicle.glb",
	"betel":"res://assets/models/dark/betel.glb","hammer":"res://assets/models/dark/hammer.glb","dagger":"res://assets/models/dark/dagger.glb"}
var game
# ---- synced (host -> everyone)
var hp={}
var items={}           # id -> {"k": kind, "h": holder pid (0 = on the ground), "p": ground position, "a": ammo / uses / riff step}
var tea_used={}        # pid -> true: the iced tea works once per player
var revive={}          # pid -> true: ate a chocolate popsicle this round
var kills={}
var c4s={}             # id -> {"p": where, "at": when it goes off, "o": who planted it}
var bolts=[]           # this round's lightning times
var dark_at=-1.0       # when the lights go out (the end of the countdown)
var given=false
var sub_round=1
var c4_end=false
# ---- host only
var next_item=0
var next_c4=0
var pending=[]         # melee blows about to land
var rockets=[]
var spawns=[]
var bot_next={}
var bot_c4={}
var shots=0
var hits=0
# ---- presentation (every peer)
var anim={}            # pid -> [start, length]: a swing
var use_anim={}        # pid -> [start, kind]: drinking / eating / chewing
var ground_nodes={}
var held_nodes={}
var c4_nodes={}
var rocket_visuals=[]
var beep_next={}
var thunder_heard={}
var count_beeped=-1
var torch:OmniLight3D
var lightning:DirectionalLight3D
var level=0.0          # 0 = normal light, 1 = full dark
var darkened=false
var saved_room=0
var saved={}
var saved_lights=[]
var saved_murals=[]
var black:StandardMaterial3D
var ring_mat:StandardMaterial3D

func setup(g):
	game=g
	torch=OmniLight3D.new();torch.name="DarkTorch";torch.omni_range=VIEW_R+1.0;torch.omni_attenuation=1.25;torch.light_color=Color(1,.93,.82);torch.shadow_enabled=false;torch.visible=false;add_child(torch)
	lightning=DirectionalLight3D.new();lightning.rotation_degrees=Vector3(-62,28,0);lightning.light_color=Color(.78,.86,1);lightning.shadow_enabled=false;lightning.visible=false;add_child(lightning)
	black=StandardMaterial3D.new();black.albedo_color=Color(.012,.012,.016);black.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_mat=StandardMaterial3D.new();ring_mat.albedo_color=Color(1,.86,.45);ring_mat.emission_enabled=true;ring_mat.emission=Color(1,.78,.3);ring_mat.emission_energy_multiplier=1.6
func active()->bool:return game.mode==MODE
func counting()->bool:return active() and (dark_at<0 or game.elapsed<dark_at)
## V92: presentation clock = frames' delta added up (was the wall clock): swings / drinking keep their pace when
## frames come slow (a hitch, a recording at a fixed frame rate).
var clock=0.0
func now()->float:return clock
var lights_on=false   # demo / recording only (tools/hold_demo_v95.gd): keep the lights up

# ================================================================ items
func held_id(pid:int)->int:
	for id in items:
		if int(items[id].h)==pid:return int(id)
	return -1
func item_of(pid:int)->String:
	## What this player has in hand ("" for nothing); the basketball is the arcade's (scripts/arcade.gd held).
	if game.mode==10 and is_instance_valid(game.party) and game.party.rally:return game.party.rally.items.hand_kind(pid)   # V109: 车车爆 (standing passenger)
	if not active():return ""
	var id=held_id(pid)
	if id>=0:return str(items[id].k)
	if is_instance_valid(game.arcade) and game.arcade.held.has(pid):return "basketball"
	return ""
func item_name(pid:int)->String:return NAMES.get(item_of(pid),"")
func hp_of(pid:int)->int:return int(hp.get(pid,HP_MAX))
func pick_kind(counts:Dictionary)->String:
	## Every item equally likely except the C4 (6.7 %); at most two of a kind per hand-out.
	var pool=[];var total=0.0
	for k in KINDS:
		if int(counts.get(k,0))>=2:continue
		var w=C4_CHANCE if k=="c4" else (1.0-C4_CHANCE)/(KINDS.size()-1)
		pool.append([k,w]);total+=w
	var roll=game.rng.randf()*total
	for e in pool:
		roll-=e[1]
		if roll<=0:return e[0]
	return pool.back()[0] if not pool.is_empty() else "stick"
func give_items():
	var ids=game._active_ids();game.party.shuffle(ids);var counts={}
	for pid in ids:
		var old=held_id(pid)   # one item per hand: anything still held goes
		if old>=0:items.erase(old)
		game.arcade.held.erase(pid)
		var k=pick_kind(counts);counts[k]=int(counts.get(k,0))+1
		if k=="basketball":game.arcade.held[pid]=true
		else:
			next_item+=1;items[next_item]={"k":k,"h":pid,"p":Vector3.ZERO,"a":int(AMMO.get(k,0))}
	given=true
	game.effect.rpc("dk_lights_out",Vector3.ZERO,Vector3.ZERO,0)
	game.announce("灯灭了！手上多了点东西……")
	game._broadcast_snapshot(true)
func ground_at(pos:Vector3)->Vector3:
	var hit=game._ray(pos+Vector3.UP*1.2,pos-Vector3.UP*4.0)
	return (hit.position if hit and not hit.collider is CharacterBody3D else pos)+Vector3.UP*.06
func drop_held(pid:int,at:Vector3):
	var id=held_id(pid)
	if id>=0:items[id].h=0;items[id].p=ground_at(at)
	if is_instance_valid(game.arcade) and game.arcade.held.has(pid):
		game.arcade.held.erase(pid);game.arcade.next_ball+=1
		game.arcade.new_ball(game.arcade.next_ball,ground_at(at)+Vector3.UP*.5,Vector3.ZERO,pid,"basket");game.arcade.balls[game.arcade.next_ball].life=999.0
func removed(pid:int):
	## Eliminated: whatever was in their hands falls where they were.
	if not active() or not game.players.has(pid):return
	drop_held(pid,game.players[pid].position)
func pickup(p)->bool:
	## E near something lying on the ground: take it (and put down what you had).
	if not active() or counting() or not p.alive or p.finished:return false
	var best=-1;var reach=2.3;var ball=-1
	for id in items:
		var it=items[id]
		if int(it.h)!=0:continue
		var at:Vector3=it.p;var d=Vector2(at.x-p.position.x,at.z-p.position.z).length()
		if d<reach and at.y>p.position.y-1.2 and at.y<p.position.y+p.body_height():reach=d;best=int(id)
	# V90: a basketball lying there swaps in too (with empty hands the arcade's own pick-up takes it).
	if held_id(p.pid)>=0:
		for id in game.arcade.balls:
			var b=game.arcade.balls[id]
			if b.kind!="basket":continue
			var at:Vector3=b.node.position;var d=Vector2(at.x-p.position.x,at.z-p.position.z).length()
			if d<reach and at.y>p.position.y-1.2 and at.y<p.position.y+p.body_height()+.5:reach=d;ball=int(id);best=-1
	if best<0 and ball<0:return false
	drop_held(p.pid,p.position+Vector3.FORWARD.rotated(Vector3.UP,p.yaw)*.6)
	if ball>=0:
		game.arcade.balls[ball].node.queue_free();game.arcade.balls.erase(ball);game.arcade.held[p.pid]=true
	else:items[best].h=p.pid
	game.effect.rpc("dk_pickup",p.position+Vector3.UP,Vector3.ZERO,p.pid);game._broadcast_snapshot(true)
	return true
func remove_item(id:int):items.erase(id)

# ================================================================ using things (host)
func primary(p)->bool:
	## Left click. True when handled here (an item in hand, or the countdown); false = the usual bare paw swipe.
	if not active():return false
	if counting():return true
	var id=held_id(p.pid)
	if id<0:return false
	var it=items[id];var k=str(it.k)
	match k:
		"pistol":fire_gun(p,it,10,.3,"dk_gun",.014)
		"rifle":fire_gun(p,it,40,1.6,"dk_rifle",.006)
		"bazooka":fire_rocket(p,it)
		"tea":drink(p,id)
		"popsicle":eat(p,id)
		"betel":chew(p,id)
		"c4":plant(p,id)
		_:swing(p,it)
	return true
func aim_of(p,spread:=0.0)->Vector3:
	var aim=Vector3(0,sin(p.pitch),-cos(p.pitch)).rotated(Vector3.UP,p.yaw)
	if spread>0:aim=aim.rotated(Vector3.UP,game.rng.randf_range(-spread,spread)).rotated(Vector3(cos(p.yaw),0,-sin(p.yaw)),game.rng.randf_range(-spread,spread)*.6)
	return aim.normalized()
func fire_gun(p,it,dmg:int,cd:float,fx:String,spread:float):
	if int(it.a)<=0:
		p.action_cd=.35;game.effect.rpc("dk_dry",p.position+Vector3.UP*p.eye_height(),Vector3.ZERO,p.pid);return
	it.a=int(it.a)-1;p.action_cd=cd;shots+=1
	var aim=aim_of(p,0.0 if p.steady else spread);var origin=p.position+Vector3(0,p.eye_height(),0)   # (V101: through the scope, no spread)
	var hit=game._ray(origin,origin+aim*80,[p.get_rid()])
	var end:Vector3=hit.position if hit else origin+aim*60
	game.effect.rpc(fx,origin,end,p.pid)
	if hit and hit.collider is CharacterBody3D and hit.collider.has_method("body_scale") and hit.collider!=p:
		damage(hit.collider,dmg,p.pid,"rifle" if fx=="dk_rifle" else "pistol")
func fire_rocket(p,it):
	if int(it.a)<=0:
		p.action_cd=.35;game.effect.rpc("dk_dry",p.position+Vector3.UP*p.eye_height(),Vector3.ZERO,p.pid);return
	it.a=0;p.action_cd=1.0;shots+=1
	var aim=aim_of(p);var origin=p.position+Vector3(0,p.eye_height()-.1,0)+aim*1.1
	rockets.append({"p":origin,"v":aim*ROCKET_SPEED,"o":p.pid,"t":0.0})
	game.effect.rpc("dk_rocket",origin,aim*ROCKET_SPEED,p.pid)
func swing(p,it):
	var k=str(it.k);var m=MELEE[k];p.action_cd=float(m.cd)
	game.effect.rpc("dk_swing",p.position+Vector3.UP,Vector3(float(m.len),1.0 if k=="hammer" else 0.0,0),p.pid)
	if k=="guitar":
		var note=RIFF[int(it.a)%RIFF.size()];it.a=int(it.a)+1   # the riff carries on, whoever holds the guitar
		game.effect.rpc(note,p.position+Vector3.UP*1.4,Vector3.ZERO,p.pid)
	pending.append({"id":p.pid,"k":k,"left":float(m.delay)})
func land(p,k:String):
	var m=MELEE[k];var forward=Vector3.FORWARD.rotated(Vector3.UP,p.yaw)
	var origin=p.position+Vector3(0,p.body_height()*.5,0);var target=null;var nearest=float(m.reach)+.5
	for q in game.players.values():
		if q==p or not q.alive or q.finished:continue
		var off=q.position-p.position;off.y=0
		var d=off.length()
		if d<nearest and (d<.6 or forward.dot(off.normalized())>float(m.arc)) and absf(q.position.y-p.position.y)<2.2:
			var hit=game._ray(origin,q.position+Vector3(0,q.body_height()*.5,0),[p.get_rid()])
			if hit and hit.collider==q:target=q;nearest=d
	if target:
		hits+=1
		game.effect.rpc(str(m.sfx),target.position+Vector3.UP*target.body_height()*.6,forward,target.pid)
		damage(target,int(m.dmg),p.pid,k,forward,float(m.push),float(m.lift))
func drink(p,id:int):
	if tea_used.has(p.pid):
		p.action_cd=.5;game.effect.rpc("arcade_busy",p.position+Vector3.UP,Vector3.ZERO,p.pid);return
	tea_used[p.pid]=true;remove_item(id);p.action_cd=1.1
	hp[p.pid]=mini(HP_MAX,hp_of(p.pid)+24)
	game.effect.rpc("dk_drink",p.position+Vector3.UP*p.eye_height(),Vector3.ZERO,p.pid)
	game.effect.rpc("dk_heal",p.position+Vector3.UP,Vector3.ZERO,p.pid);game._broadcast_snapshot(true)
func eat(p,id:int):
	revive[p.pid]=true;remove_item(id);p.action_cd=1.1
	game.effect.rpc("dk_eat",p.position+Vector3.UP*p.eye_height(),Vector3.ZERO,p.pid);game._broadcast_snapshot(true)
func chew(p,id:int):
	var it=items[id];it.a=int(it.a)-1;p.action_cd=1.0
	if int(it.a)<=0:remove_item(id)
	game.effect.rpc("dk_chew",p.position+Vector3.UP*p.eye_height(),Vector3.ZERO,p.pid)
	hp[p.pid]=hp_of(p.pid)-5
	if hp_of(p.pid)<=0:kill(p,0,"betel")
	game._broadcast_snapshot(true)
func plant(p,id:int):
	remove_item(id);p.action_cd=.8;next_c4+=1
	var at=ground_at(p.position+Vector3.FORWARD.rotated(Vector3.UP,p.yaw)*.7)
	c4s[next_c4]={"p":at,"at":game.elapsed+C4_TIME,"o":p.pid}
	game.effect.rpc("dk_c4_plant",at,Vector3.ZERO,p.pid)
	game.announce("有人装好了 C4！%d 秒后爆炸"%int(C4_TIME));game._broadcast_snapshot(true)

# ================================================================ damage (host)
func damage(victim,amount:int,attacker:int,kind:String,dir:=Vector3.ZERO,push:=0.0,lift:=0.0):
	if not active() or counting() or not victim.alive or victim.finished:return
	hp[victim.pid]=hp_of(victim.pid)-amount
	if push>0 and dir.length_squared()>.001:game.skills.knockback(victim,Vector3(dir.x,0,dir.z),push,attacker,lift)
	victim.hit_react=.2
	game.effect.rpc("dk_hurt",victim.position+Vector3.UP,Vector3.ZERO,victim.pid)
	if attacker>0 and attacker!=victim.pid:game.effect.rpc("confirm",victim.position,victim.position,attacker)
	if hp_of(victim.pid)<=0:kill(victim,attacker,kind)
func kill(victim,attacker:int,kind:String):
	if revive.has(victim.pid):
		# The chocolate popsicle: up again with full health somewhere else.
		revive.erase(victim.pid);hp[victim.pid]=HP_MAX
		game.effect.rpc("dk_revive",victim.position+Vector3.UP,Vector3.ZERO,victim.pid)
		var away=victim.position;var who=game.players.get(attacker)
		if who:away=who.position
		victim.position=far_spot(away);victim.target_pos=victim.position;victim.velocity=Vector3.ZERO;victim.push=Vector3.ZERO
		game.effect.rpc("dk_revive",victim.position+Vector3.UP,Vector3.ZERO,victim.pid)
		game.announce("%s 吃过巧克力冰棍，又站起来了！"%victim.nickname);game._broadcast_snapshot(true);return
	hp[victim.pid]=0
	var killer=game.players.get(attacker)
	var reason=""
	if killer and attacker!=victim.pid:
		kills[attacker]=int(kills.get(attacker,0))+1
		reason="%s 用%s淘汰了 %s"%[killer.nickname,NAMES.get(kind,NAMES.get({"rocket":"bazooka","ball":"basketball"}.get(kind,""),"")),victim.nickname]
	else:reason={"betel":"%s 嚼大果把自己嚼倒了","rocket":"%s 被自己的火箭炸飞了"}.get(kind,"%s 被淘汰了")%victim.nickname
	game.eliminate(victim.pid,reason,"bomb" if kind in ["rocket","c4"] else "dark",attacker)
func far_spot(away:Vector3)->Vector3:
	var pts=spawn_points()
	if pts.is_empty():return away
	pts.sort_custom(func(a,b):return a.distance_to(away)>b.distance_to(away))
	return pts[game.rng.randi_range(0,mini(3,pts.size()-1))]

# ================================================================ explosions (host)
func explode(at:Vector3,owner:int):
	game.effect.rpc("dk_blast",at,Vector3.ZERO,owner)
	var space=game.room.get_world_3d().direct_space_state
	for q in game.players.values():
		if not q.alive or q.finished:continue
		var chest=q.position+Vector3.UP*q.body_height()*.5
		if at.distance_to(chest)>BLAST_R:continue
		var ray=PhysicsRayQueryParameters3D.create(at,chest,1)   # walls shelter; players don't
		if not space.intersect_ray(ray).is_empty():continue
		damage(q,50,owner,"rocket",chest-at,12.0,6.0)
func c4_explode():
	c4_end=true
	for id in c4s:game.effect.rpc("dk_c4_boom",c4s[id].p,Vector3.ZERO,int(c4s[id].o))
	c4s.clear();revive.clear()
	for q in game.players.values():
		if q.alive and not q.finished:hp[q.pid]=0;game.eliminate(q.pid,"%s 被 C4 炸飞了"%q.nickname,"bomb",0)
	game._end_round("C4 爆炸了 · 本局无人得分")

# ================================================================ rounds (host)
func reset():
	hp.clear();items.clear();tea_used.clear();revive.clear();kills.clear();c4s.clear();bolts.clear();pending.clear();rockets.clear()
	bot_next.clear();bot_c4.clear();dark_at=-1.0;given=false;sub_round=1;c4_end=false;shots=0;hits=0
	for p in game.players.values():hp[p.pid]=HP_MAX
func begin():
	if not active():return
	dark_at=game.elapsed+COUNTDOWN;given=false;plan_bolts()
func plan_bolts():
	## Three lightning flashes at random through the round, at least 9 s apart.
	bolts.clear()
	var span=ROUND_TIME-10.0
	for attempt in 40:
		var t=dark_at+5.0+game.rng.randf()*span
		if bolts.all(func(b):return absf(float(b)-t)>9.0):bolts.append(t)
		if bolts.size()==3:break
	bolts.sort()
func spawn_points()->Array:
	## Walkable spots all over the map: the bots' waypoints (both floors), each with room for a body.
	var out=[]
	if not game.bot_nav.ready():return out
	var space=game.room.get_world_3d().direct_space_state;var shape=CapsuleShape3D.new();shape.radius=.5;shape.height=3.0
	for q in game.bot_nav.nav:
		var t=PhysicsShapeQueryParameters3D.new();t.shape=shape;t.collision_mask=1;t.transform=Transform3D(Basis.IDENTITY,q+Vector3.UP*1.65)
		if space.intersect_shape(t,1).is_empty():out.append(q+Vector3.UP*.08)
	return out
func plan_spawns(count:int):
	## Random spots, spread out: as far apart as the map allows.
	spawns.clear()
	var pts=spawn_points();game.party.shuffle(pts)
	for apart in [9.0,6.0,3.5,0.0]:
		for q in pts:
			if spawns.size()>=count:break
			if spawns.all(func(s):return s.distance_to(q)>=apart):spawns.append(q)
		if spawns.size()>=count:break
	var i=0
	while spawns.size()<count:spawns.append(game.spawn_at(i,-1));i+=1
func spawn_for(index:int)->Vector3:return spawns[index] if index<spawns.size() else game.spawn_at(index,-1)
func new_round():
	sub_round+=1;given=false;dark_at=game.elapsed+COUNTDOWN;game.time_left=game.duration
	items.clear();revive.clear();pending.clear();rockets.clear();bot_next.clear();bot_c4.clear()
	for pid in game.arcade.held.keys():game.arcade.held.erase(pid)
	for id in game.arcade.balls.keys():
		if game.arcade.balls[id].kind=="basket":game.arcade.balls[id].node.queue_free();game.arcade.balls.erase(id)
	var alive=game._active_ids();plan_spawns(alive.size());plan_bolts()
	for i in alive.size():
		var p=game.players[alive[i]];hp[p.pid]=HP_MAX
		p.position=spawn_for(i);p.target_pos=p.position;p.velocity=Vector3.ZERO;p.push=Vector3.ZERO
	game.announce("第 %d 轮：还剩 %d 人，换个地方再来"%[sub_round,alive.size()])
	if sub_round>=FORCED_C4_ROUND:force_c4()
	game._broadcast_snapshot(true)
func force_c4():
	## V90: round 8 on - the round starts with a C4 already planted somewhere on the map (40 s, as usual).
	var pts=spawn_points()
	var at=pts[game.rng.randi_range(0,pts.size()-1)] if not pts.is_empty() else Vector3(0,.08,0)
	next_c4+=1;c4s[next_c4]={"p":ground_at(at),"at":game.elapsed+C4_TIME,"o":0}
	game.effect.rpc("dk_c4_plant",c4s[next_c4].p,Vector3.ZERO,0)
	game.announce("第 %d 轮：地图上某处已经装好了 C4！%d 秒后爆炸"%[sub_round,int(C4_TIME)])
func tick(dt:float):
	if not active() or game.phase!="playing":return
	if not given and game.elapsed>=dark_at and dark_at>0:give_items()
	for i in range(pending.size()-1,-1,-1):
		var b=pending[i];b.left-=dt
		if b.left>0:continue
		pending.remove_at(i)
		var p=game.players.get(b.id)
		if p and p.alive and not p.finished:land(p,b.k)
	for i in range(rockets.size()-1,-1,-1):
		var r=rockets[i];var next:Vector3=r.p+r.v*dt;r.t+=dt
		var ex=[]
		if r.t<.25 and game.players.has(r.o):ex=[game.players[r.o].get_rid()]
		var hit=game._ray(r.p,next,ex)
		if hit or r.t>3.0:
			rockets.remove_at(i);explode((hit.position-r.v.normalized()*.2) if hit else next,int(r.o));continue
		r.p=next
	for id in c4s:
		if game.elapsed>=float(c4s[id].at):c4_explode();return
	var alive=game._active_ids()
	if game.players.size()>1 and alive.size()<=1 and not game.skills.pending():
		game._end_round("只剩最后一人" if alive.size()==1 else "所有人都倒下了");return
	if game.time_left<=0 and alive.size()>1 and not game.fast_test:new_round()
func settle()->String:
	if c4_end:return "C4 爆炸了 · 本局无人得分"
	var alive=game.players.values().filter(func(q):return q.alive and not q.finished)
	for p in game.players.values():p.score+=Rules.dark_kill_points(int(kills.get(p.pid,0)),game.round_number)
	if alive.size()==1:
		alive[0].score+=Rules.dark_last_points(game.round_number);return "%s 活到了最后"%alive[0].nickname
	return "%d 人撑到了最后"%alive.size() if alive.size()>1 else "没有人活下来"
func state()->Dictionary:
	return {"dk_hp":hp,"dk_items":items,"dk_tea":tea_used,"dk_rev":revive,"dk_kills":kills,"dk_c4":c4s,"dk_bolts":bolts,"dk_at":dark_at,"dk_given":given,"dk_round":sub_round,"dk_end":c4_end}
func apply_state(s:Dictionary):
	hp=s.get("dk_hp",{});items=s.get("dk_items",{});tea_used=s.get("dk_tea",{});revive=s.get("dk_rev",{});kills=s.get("dk_kills",{});c4s=s.get("dk_c4",{})
	bolts=s.get("dk_bolts",[]);dark_at=float(s.get("dk_at",-1.0));given=s.get("dk_given",false);sub_round=int(s.get("dk_round",1));c4_end=s.get("dk_end",false)
func hud_text()->String:
	var left=game._active_ids().size()
	if counting():return "第 %d 轮 · %d 秒后关灯"%[sub_round,maxi(1,int(ceil(dark_at-game.elapsed)))]
	return "第 %d 轮 · 还剩 %d 人"%[sub_round,left]
func countdown_text()->String:
	if not active() or game.phase!="playing" or dark_at<0:return ""
	var left=dark_at-game.elapsed
	if left>COUNTDOWN+1.0:return ""
	if left>0:return str(int(ceil(left)))
	return ""   # V95: nothing once the lights go out (the user asked to drop the 关灯！ banner)

# ================================================================ bots (host)
func bot_target(p)->Vector3:
	var nav=game.bot_nav.ready()
	if counting():return game.bot_nav.wander(p) if nav else p.position
	var kind=item_of(p.pid)
	var t=game.elapsed
	if kind=="popsicle" or (kind=="tea" and hp_of(p.pid)<34 and not tea_used.has(p.pid)):
		if t>=float(bot_next.get(p.pid,0)):bot_next[p.pid]=t+1.2;game._action(p.pid,"primary",p.yaw,0)
		return p.position
	if kind=="c4":
		# Bots plant the C4 a little while into the round, like a player would.
		if not bot_c4.has(p.pid):bot_c4[p.pid]=t+game.rng.randf_range(10.0,30.0)
		if t>=float(bot_c4[p.pid]):game._action(p.pid,"primary",p.yaw,0)
	var armed=kind in ["pistol","rifle","bazooka","basketball"] or MELEE.has(kind)
	if kind=="bazooka" and held_id(p.pid)>=0 and int(items[held_id(p.pid)].a)<=0:armed=false
	if kind in ["pistol","rifle"] and held_id(p.pid)>=0 and int(items[held_id(p.pid)].a)<=0:armed=false
	# Something to pick up nearby when empty-handed.
	if not armed:
		var best=null;var bd=14.0
		for id in items:
			if int(items[id].h)!=0:continue
			var d=p.position.distance_to(items[id].p)
			if d<bd:bd=d;best=items[id].p
		if best!=null:
			if bd<2.0 and kind in ["","betel","tea","c4"]:game._action(p.pid,"pickup",p.yaw,0)
			return best
	# The nearest player it can see in the dark.
	var foe=null;var fd=VIEW_R+2.0
	for q in game.players.values():
		if q==p or not q.alive or q.finished:continue
		var d=p.position.distance_to(q.position)
		if d<fd:
			var hit=game._ray(p.position+Vector3.UP*p.eye_height(),q.position+Vector3.UP*q.body_height()*.5,[p.get_rid()])
			if hit and hit.collider==q:foe=q;fd=d
	if foe==null:return game.bot_nav.wander(p) if nav else p.position
	var to=foe.position+Vector3.UP*foe.body_height()*.5-(p.position+Vector3.UP*p.eye_height())
	var yaw=atan2(-to.x,-to.z);var pitch=atan2(to.y,Vector2(to.x,to.z).length())
	if kind in ["pistol","rifle","bazooka","basketball"] and armed:
		if t>=float(bot_next.get(p.pid,0)) and not (kind=="bazooka" and fd<BLAST_R+1.0):
			bot_next[p.pid]=t+game.rng.randf_range(.5,1.4);p.yaw=yaw;game._action(p.pid,"primary",yaw,pitch+(.12 if kind=="basketball" else 0.0))
		return p.position+(p.position-foe.position).normalized()*2.0 if fd<5.0 else foe.position
	if MELEE.has(kind) and fd<float(MELEE[kind].reach)*.9:
		p.yaw=yaw;game._action(p.pid,"primary",yaw,0)
	elif kind=="" and fd<1.9:game._action(p.pid,"primary",yaw,0)
	return foe.position

# ================================================================ effects (every peer)
func play(sound:String,at:Vector3,local:=false,db:=-8.0,reach:=40.0):
	var path="res://assets/audio/%s.wav"%sound
	if not ResourceLoader.exists(path):return
	var a=AudioStreamPlayer.new() if local else AudioStreamPlayer3D.new();a.stream=load(path);a.volume_db=db
	if a is AudioStreamPlayer3D:a.max_distance=reach;a.unit_size=5.0;a.position=at
	add_child(a);a.play();a.finished.connect(a.queue_free)
func effect(kind:String,from:Vector3,to:Vector3,id:int):
	var me=game.local_id();var shake_near=func(strength:float,radius:float):
		if game.camera.global_position.distance_to(from)<radius:game.camera_shake=maxf(game.camera_shake,strength)
	match kind:
		"dk_swing":
			anim[id]=[now(),maxf(.1,to.x)]
			if to.y>.5:
				# V103: your view jolts as the hammer comes down, hit or miss (V104: no whoosh)
				if id==me:get_tree().create_timer(float(MELEE.hammer.delay)).timeout.connect(func():game.camera_shake=maxf(game.camera_shake,.16))
			else:play("swish",from,false,-14.0,20.0)
		"dk_hit_wood","dk_hit_heavy","dk_hit_rock","dk_hit_slash":
			play(kind,from,false,-1.0 if kind=="dk_hit_heavy" else -8.0,30.0)
			game.vfx.sparks(from,Vector3.UP,10 if kind!="dk_hit_heavy" else 22,Color(1,.85,.6) if kind!="dk_hit_slash" else Color(1,.3,.25),3.5)
			if kind=="dk_hit_heavy":shake_near.call(.4,7.0)
		"dk_hurt":
			if game.players.has(id):game.players[id].hit_react=.22
			if id==me:play("dk_hurt",from,true,-6.0);game.ui.dark_hurt=1.0;game.camera_shake=maxf(game.camera_shake,.12)
		"dk_gun","dk_rifle":
			var thin=kind=="dk_gun"
			game.vfx.beam(from+(to-from).normalized()*.6,to,.012 if thin else .02,Color(1,.86,.55,.9),.08 if thin else .14)
			game.vfx.flash(from+(to-from).normalized()*.8,Color(1,.75,.4),3.0 if thin else 5.0,.07)
			game.vfx.sparks(to,(from-to).normalized(),6,Color(1,.8,.5),3.0)
			play("dk_pistol" if thin else "dk_rifle",from,false,-5.0,60.0)
			if game.players.has(id):game.players[id].recoil=1.0
		"dk_dry":play("dk_dry",from,false,-8.0,12.0)
		"gtr_ds5","gtr_cs5","gtr_b4","gtr_fs4":play(kind,from,false,-4.0,45.0)
		"dk_rocket":
			play("dk_rocket",from,false,-3.0,60.0);spawn_rocket(from,to)
			if game.players.has(id):game.players[id].recoil=1.0
		"dk_blast":
			game.vfx.ball(from,1.2,Color(1,.62,.22,.95),.55,BLAST_R*1.6);game.vfx.ball(from,.8,Color(1,.95,.7,.9),.25,9.0)
			game.vfx.flash(from,Color(1,.65,.3),14.0,.6);game.vfx.sparks(from,Vector3.UP,40,Color(1,.6,.2),12.0)
			for i in 6:game.vfx.ball(from+Vector3(randf_range(-1,1),randf_range(0,1),randf_range(-1,1))*1.5,.5,Color(.18,.16,.14,.35),2.2,3.0)
			play("dk_blast",from,false,0.0,90.0);shake_near.call(.55,BLAST_R*3.0)
			for r in rocket_visuals:
				if is_instance_valid(r.node) and r.node.global_position.distance_to(from)<6.0:r.node.queue_free()
		"dk_c4_plant":play("dk_c4_plant",from,false,-6.0,30.0)
		"dk_c4_boom":
			game.vfx.ball(from,2.0,Color(1,.6,.2,.95),1.0,40.0);game.vfx.flash(from,Color(1,.7,.35),30.0,1.2);game.vfx.sparks(from,Vector3.UP,80,Color(1,.6,.2),18.0)
			play("dk_c4_boom",from,true,2.0);game.camera_shake=maxf(game.camera_shake,1.0);game.ui.dark_white=1.0
		"dk_drink":use_anim[id]=[now(),"tea"];play("dk_gulp",from,false,-4.0,20.0)
		"dk_eat":use_anim[id]=[now(),"popsicle"];play("dk_eat",from,false,-3.0,20.0)
		"dk_chew":use_anim[id]=[now(),"betel"];play("dk_chew",from,false,-3.0,20.0)
		"dk_heal":game.vfx.sparks(from,Vector3.UP,20,Color(.5,1,.55),2.5)   # (V105: no chime, it talked over the gulps)
		"dk_revive":game.vfx.paper_burst(from-Vector3.UP);play("dk_revive",from,false,-4.0,40.0)
		"dk_pickup":play("dk_pickup",from,false,-10.0,15.0)
		"dk_lights_out":play("dk_lights_out",from,true,-4.0)
func spawn_rocket(from:Vector3,v:Vector3):
	var n=Node3D.new();add_child(n);n.position=from
	var body=load(MODELS.bazooka).instantiate()   # just the warhead shows: borrow the launcher's nose
	for c in body.find_children("*","MeshInstance3D",true,false):
		if not str(c.name).begins_with("Warhead"):c.hide()
	n.add_child(body);body.position=Vector3(0,-.16,1.1)
	if v.length()>.01:n.look_at(from+v,Vector3.UP if absf(v.normalized().y)<.95 else Vector3.RIGHT)
	var glow=MeshInstance3D.new();var s=SphereMesh.new();s.radius=.12;s.height=.24;glow.mesh=s;glow.material_override=game.vfx.glow(Color(1,.7,.3),6);n.add_child(glow);glow.position=Vector3(0,0,.12)
	rocket_visuals.append({"node":n,"v":v,"t":0.0})

# ================================================================ presentation (every peer)
func swing_phase(pid:int)->float:
	var a=anim.get(pid)
	if a==null:return -1.0
	var t=(now()-float(a[0]))/float(a[1])
	return t if t<=1.0 else -1.0
func use_blend(pid:int)->float:
	## 0 -> 1 as the item comes up to the mouth, held, then back down.
	var u=use_anim.get(pid)
	if u==null:return 0.0
	var t=now()-float(u[0])
	if t>1.25:return 0.0
	return smoothstep(0,.3,t) if t<.9 else 1.0-smoothstep(.9,1.25,t)
func use_kind(pid:int)->String:
	var u=use_anim.get(pid)
	return str(u[1]) if u!=null and now()-float(u[0])<1.25 else ""
func model(kind:String)->Node3D:
	var n:Node3D
	if kind=="rball" or kind=="flash":n=small_model(kind)   # V109 车车爆: a basketball and a flashbang, built here
	else:n=load(MODELS[kind]).instantiate()
	for m in n.find_children("*","MeshInstance3D",true,false):m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n
func small_model(kind:String)->Node3D:
	var n=Node3D.new()
	if kind=="rball":
		var m=MeshInstance3D.new();var s=SphereMesh.new();s.radius=.11;s.height=.22;m.mesh=s
		var mat=StandardMaterial3D.new();mat.albedo_color=Color(.92,.45,.12);mat.roughness=.7;m.material_override=mat;m.position.y=.11;n.add_child(m)
		for rot in [Vector3.ZERO,Vector3(0,0,PI/2),Vector3(PI/2,0,0)]:
			var seam=MeshInstance3D.new();var t=TorusMesh.new();t.inner_radius=.108;t.outer_radius=.116;seam.mesh=t;seam.rotation=rot;seam.position.y=.11
			var sm=StandardMaterial3D.new();sm.albedo_color=Color(.12,.08,.06);seam.material_override=sm;n.add_child(seam)
	else:
		# a flashbang: a ribbed grey-green can, a lever and a ring
		var body=MeshInstance3D.new();var c=CylinderMesh.new();c.top_radius=.055;c.bottom_radius=.055;c.height=.17;body.mesh=c;body.position.y=.085
		var bm=StandardMaterial3D.new();bm.albedo_color=Color(.42,.48,.40);bm.metallic=.4;bm.roughness=.5;body.material_override=bm;n.add_child(body)
		for y in [.04,.085,.13]:
			var rib=MeshInstance3D.new();var t=TorusMesh.new();t.inner_radius=.052;t.outer_radius=.062;rib.mesh=t;rib.position.y=y;rib.material_override=bm;n.add_child(rib)
		var cap=MeshInstance3D.new();var k=CylinderMesh.new();k.top_radius=.03;k.bottom_radius=.04;k.height=.04;cap.mesh=k;cap.position.y=.19
		var km=StandardMaterial3D.new();km.albedo_color=Color(.75,.72,.62);km.metallic=.7;cap.material_override=km;n.add_child(cap)
		var lever=MeshInstance3D.new();var lb=BoxMesh.new();lb.size=Vector3(.02,.15,.025);lever.mesh=lb;lever.position=Vector3(.065,.12,0);lever.material_override=km;n.add_child(lever)
		var ring=MeshInstance3D.new();var rt=TorusMesh.new();rt.inner_radius=.018;rt.outer_radius=.026;ring.mesh=rt;ring.rotation.z=PI/2;ring.position=Vector3(-.03,.215,0);ring.material_override=km;n.add_child(ring)
	return n
# ---------------------------------------------------------------- V95 third person: items held in the paw
## The model's skeleton space: +z forward, +y up; the bones named "L" are the player's right side (-x here - the
## model is turned round). Per character: where the palm goes (p), which way the hand points (h: wrist -> knuckles)
## and which way the item points (a: a swung item's business end / a gun's barrel). laugh_pose.gd IKs the arms to
## these (tp_arm), then tp_attach puts the item in the hand where it actually ended up. Kept clear of the frog's belly.
const TP_SWING={
	"maodie":[[0.0,Vector3(-.24,.66,.58),Vector3(.25,0,.95),Vector3(-.1,.95,.3)],[.28,Vector3(-.36,1.10,.30),Vector3(.3,.5,.6),Vector3(-.2,.6,-.75)],
		[.5,Vector3(-.05,.92,.78),Vector3(.6,0,.8),Vector3(.3,.1,1)],[.72,Vector3(.08,.62,.62),Vector3(.7,-.3,.6),Vector3(.6,-.6,.5)],[1.0,Vector3(-.24,.66,.58),Vector3(.25,0,.95),Vector3(-.1,.95,.3)]],
	"naifrog":[[0.0,Vector3(-.74,1.12,.40),Vector3(.2,0,.95),Vector3(-.1,.95,.3)],[.28,Vector3(-.70,1.80,.08),Vector3(.2,.6,.7),Vector3(-.2,.6,-.75)],
		[.5,Vector3(-.40,1.55,.72),Vector3(.6,0,.8),Vector3(.3,.1,1)],[.72,Vector3(-.32,1.36,.82),Vector3(.7,-.3,.6),Vector3(.6,-.6,.5)],[1.0,Vector3(-.74,1.12,.40),Vector3(.2,0,.95),Vector3(-.1,.95,.3)]],
	# V124 the humanoid candidate (scripts/frog_human.gd): short arms from real shoulders; raised beside the head, down through in front of the chest
	"naifrog_h":[[0.0,Vector3(-.62,1.30,.34),Vector3(.2,.1,.95),Vector3(-.1,.92,.38)],[.28,Vector3(-.60,1.88,.02),Vector3(.1,.75,.65),Vector3(-.15,.62,-.77)],
		[.5,Vector3(-.38,1.56,.50),Vector3(.45,.1,.88),Vector3(.25,.2,.95)],[.72,Vector3(-.28,1.28,.50),Vector3(.6,-.3,.74),Vector3(.5,-.5,.7)],[1.0,Vector3(-.62,1.30,.34),Vector3(.2,.1,.95),Vector3(-.1,.92,.38)]]}
const TP_GUN={"maodie":Vector3(-.20,.86,.64),"naifrog":Vector3(-.62,1.30,.64),"naifrog_h":Vector3(-.40,1.52,.50)}
const TP_SHOULDER_GUN={"maodie":Vector3(-.26,1.02,.36),"naifrog":Vector3(-.58,1.60,.42),"naifrog_h":Vector3(-.50,1.72,.26)}
const TP_PALM={"maodie":Vector3(-.24,.74,.56),"naifrog":Vector3(-.72,1.18,.46),"naifrog_h":Vector3(-.54,1.32,.42)}
const TP_MOUTH={"maodie":Vector3(-.06,1.18,.42),"naifrog":Vector3(-.12,2.05,.62),"naifrog_h":Vector3(-.14,1.76,.46)}
## V99: the palm's centre in the hand bone's frame (tests/hand_probe_v99.gd): the 奶蛙's hand is long, the palm is well along
## it and on the bone's -x side; the 耄耋's paw is a round stump. Items sit here by their grip point (cat_feedback GRIP).
const PALM_TP={"maodie":Vector3(0,.09,0),"naifrog":Vector3(-.075,.155,0),"naifrog_h":Vector3(-.05,.115,0)}
func palm_of(p)->Vector3:return PALM_TP[tp_who(p)]
func tp_who(p)->String:
	if p.character_id!="naifrog":return "maodie"
	return "naifrog_h" if is_instance_valid(p.laugh_pose) and p.laugh_pose.human!=null else "naifrog"   # V124
const TP_BALL={"maodie":Vector3(0,.80,.70),"naifrog":Vector3(0,1.42,.80),"naifrog_h":Vector3(0,1.50,.70)}   # V97: the basketball's centre, held in both hands
var sk_scale={}   # pid -> the model skeleton's world scale (the ball's radius in skeleton space), from tp_attach
func tp_kind(p)->String:
	if game.holds_rifle(p):return "rifle"
	if is_instance_valid(game.arcade) and game.arcade.held.has(p.pid):return "basketball"   # V97: any mode
	return item_of(p.pid) if active() or game.mode==10 else ""
func tp_pose(p,kind:String)->Dictionary:
	## Skeleton-space targets: {"L": {p, h, pole}, "R": ... for two hands, "a": the item's axis}.
	var who=tp_who(p);var out={}
	var aim=Vector3(0,sin(p.pitch),cos(p.pitch))   # forward in skeleton space, tilted with the look
	if kind=="basketball":
		# V97: hugged in front of the chest, a hand on each side, fingers spread round it
		var c:Vector3=TP_BALL[who];var r=game.arcade.ball_radius("basket")/float(sk_scale.get(p.pid,1.0))
		out.L={"p":c+Vector3(-r-.02,-.04,-r*.12),"h":Vector3(.35,.25,.9),"pole":Vector3(-1,-.7,-.3)}
		out.R={"p":c+Vector3(r+.02,-.04,-r*.12),"h":Vector3(-.35,.25,.9),"pole":Vector3(1,-.7,-.3)};out.a=Vector3.UP
		out.c=c
	elif kind in ["pistol","rifle"]:
		var at:Vector3=TP_GUN[who]+Vector3(0,0,-.05*p.recoil)
		out.L={"p":at,"h":Vector3(.5,0,.85),"pole":Vector3(-1,-.6,-.2)};out.a=aim
		if kind=="rifle":out.R={"p":at+aim*.40/p.body_scale()+Vector3(0,-.02,0),"h":Vector3(-.4,.2,.9),"pole":Vector3(1,-.6,-.2)}
	elif kind=="bazooka":
		var at:Vector3=TP_SHOULDER_GUN[who]
		out.L={"p":at,"h":Vector3(.5,0,.85),"pole":Vector3(-1,-.6,-.2)};out.a=aim
		out.R={"p":at+aim*.45/p.body_scale()+Vector3(.06,-.03,0),"h":Vector3(-.4,.2,.9),"pole":Vector3(1,-.6,-.2)}
	elif MELEE.has(kind) and kind!="rock":
		var t=swing_phase(p.pid);var keys=TP_SWING[who];var k0=keys[0];var k1=keys[0];var f=0.0
		if kind=="dagger":
			# a stab: straight out and back
			var s=sin(t*PI) if t>=0 else 0.0
			out.L={"p":keys[0][1].lerp(keys[2][1],s),"h":Vector3(.25,0,.95),"pole":Vector3(-1,-.6,-.2)};out.a=Vector3(-.05,.55,.83).lerp(Vector3(.1,.15,1),s).normalized()
		else:
			if t>=0:
				for i in range(1,keys.size()):
					if t<=keys[i][0]:k0=keys[i-1];k1=keys[i];f=smoothstep(0,1,(t-k0[0])/(k1[0]-k0[0]));break
			out.L={"p":k0[1].lerp(k1[1],f),"h":k0[2].lerp(k1[2],f).normalized(),"pole":Vector3(-1,-.6,-.25)};out.a=k0[3].lerp(k1[3],f).normalized()
			if kind=="hammer":
				# the other hand lower down the handle
				out.R={"p":out.L.p-out.a*.30/p.body_scale()+Vector3(.05,0,0),"h":out.L.h,"pole":Vector3(1,-.6,-.25)}
	else:
		# palm items (rock, c4, popsicle, betel, tea): in the palm in front; up to the mouth when used; the rock punched
		var at:Vector3=TP_PALM[who];var u=use_blend(p.pid);var t=swing_phase(p.pid)
		at=at.lerp(TP_MOUTH[who],u)
		if kind=="rock" and t>=0:at=at.lerp(TP_SWING[who][2][1],sin(t*PI))
		out.L={"p":at,"h":Vector3(.3,.35,.88),"pole":Vector3(-1,-.6,-.2)};out.a=Vector3.UP
	return out
func tp_arm(p,side:String)->Dictionary:
	## laugh_pose.gd: the wrist / finger / pole for this arm while an item is held ({} = leave the arm alone).
	if not p.alive or p.finished or p.laugh_left>0 or game.phase!="playing":return {}
	var kind=tp_kind(p)
	if kind=="":return {}
	var o=tp_pose(p,kind)
	if not o.has(side):return {}
	var t=o[side];var h:Vector3=t.h.normalized()
	return {"wrist":t.p-h*palm_of(p).y,"finger":h*.12,"pole":t.pole}
func held_node(p,k:String)->Node3D:
	var key="%d:%s"%[p.pid,k]
	if not held_nodes.has(key) or not is_instance_valid(held_nodes[key]):held_nodes[key]=model(k);add_child(held_nodes[key])
	return held_nodes[key]
func tp_attach(p,sk:Skeleton3D,bones:Dictionary):
	## After the arms are posed: put the item in the right paw (skeleton bone "HandL") where it actually is.
	var kind=tp_kind(p)
	if kind=="" or not bones.has("HandL"):return
	sk_scale[p.pid]=sk.global_transform.basis.get_scale().x
	var o=tp_pose(p,kind)
	if kind=="basketball":
		# between the two palms as they actually are (the arcade stops placing it: ball_in_hands)
		var c:Vector3=o.c
		if bones.has("HandR"):
			var hl:Transform3D=sk.get_bone_global_pose(bones["HandL"]);var hr:Transform3D=sk.get_bone_global_pose(bones["HandR"])
			var py=palm_of(p).y;c=(hl.origin+hl.basis.y.normalized()*py+hr.origin+hr.basis.y.normalized()*py)*.5
		if tp_who(p)=="naifrog_h":c=p.laugh_pose.human.ball_point()   # V124: where its short arms hold it, against the chest
		var ball=game.arcade.held_ball(p.pid);ball.global_position=sk.global_transform*c;ball.set_meta("in_hands",Engine.get_process_frames())
		return
	var hand:Transform3D=sk.get_bone_global_pose(bones["HandL"])
	var hy:Vector3=hand.basis.y.normalized()
	var palm:Vector3=hand.origin+hand.basis.orthonormalized()*palm_of(p)
	var a:Vector3=o.a.normalized();var b:Basis
	if kind in ["pistol","rifle","bazooka"]:
		var z=-a;var x=Vector3.UP.cross(z).normalized();b=Basis(x,z.cross(x),z)   # barrel (-z) along the aim
	elif MELEE.has(kind) and kind!="rock":
		var side=a.cross(hy)
		if side.length()<.05:side=Vector3.RIGHT
		var x=side.normalized();b=Basis(x,a,x.cross(a))
		if kind=="guitar":b=b*Basis(Vector3.UP,PI/2)   # V92: the body faces the sides
	else:b=Basis.IDENTITY
	var g:Transform3D=sk.global_transform
	var gb=Basis(g.basis*b.x,g.basis*b.y,g.basis*b.z).orthonormalized()
	var at:Vector3=g*palm
	if kind!="c4":at-=gb*(preload("res://scripts/cat_feedback.gd").GRIP.get(kind,[Vector3.ZERO,0.0])[0] as Vector3)   # V99: by its grip point, on the palm (the flat C4 by its middle)
	var t=Transform3D(gb,at)
	if kind=="rifle":p.gun.global_transform=t;return
	var n=held_node(p,kind);n.global_transform=t
func _process(dt:float):
	clock+=dt
	if not is_instance_valid(game) or not is_instance_valid(game.room):return
	var on=(active() or game.mode==10) and game.phase=="playing"   # (V109: 车车爆 items show in the paw too)
	# ---- held items in third person (the first-person view hands draw their own: cat_feedback.gd)
	var seen={}
	for p in game.players.values():
		var k=item_of(p.pid) if on and p.alive and not p.finished else ""
		if k in ["","basketball","rifle"]:continue   # the rifle is the player's own gun node; the ball is the arcade's
		var key="%d:%s"%[p.pid,k];seen[key]=true
		var n:Node3D=held_node(p,k)   # (placed in the paw by tp_attach, from laugh_pose.gd after the arms are posed)
		n.visible=not (p.pid==game.local_id() and game.rifle_first_person()) and p.laugh_left<=0
		if k=="bazooka":
			var id=held_id(p.pid)
			for w in n.find_children("Warhead*","MeshInstance3D",true,false):w.visible=(id>=0 and int(items[id].a)>0) or game.mode==10   # (车车爆: one rocket, gone when fired)
	for key in held_nodes.keys():
		if not seen.has(key):
			if is_instance_valid(held_nodes[key]):held_nodes[key].queue_free()
			held_nodes.erase(key)
	# ---- items lying on the ground, each with a small glowing ring so it can be found in the dark
	var lying={}
	if on:
		for id in items:
			var it=items[id]
			if int(it.h)!=0:continue
			var key="%d:%s"%[int(id),it.k];lying[key]=true
			if not ground_nodes.has(key) or not is_instance_valid(ground_nodes[key]):
				var g=Node3D.new();add_child(g);var m=model(str(it.k));g.add_child(m)
				m.rotation=Vector3(PI/2 if it.k in ["stick","guitar","hammer","dagger","rifle","bazooka","pistol"] else 0.0,0,0);m.position.y=.12
				var ring=MeshInstance3D.new();var tor=TorusMesh.new();tor.inner_radius=.42;tor.outer_radius=.5;ring.mesh=tor;ring.material_override=ring_mat;g.add_child(ring)
				ground_nodes[key]=g
			var gn:Node3D=ground_nodes[key];gn.global_position=it.p;gn.rotation.y=fmod(now()*.8+float(id),TAU)
	for key in ground_nodes.keys():
		if not lying.has(key):
			if is_instance_valid(ground_nodes[key]):ground_nodes[key].queue_free()
			ground_nodes.erase(key)
	# ---- planted C4: a blinking display and a beep that gets faster
	for id in c4s.keys():
		if not on:break
		var c=c4s[id];var left=float(c.at)-game.elapsed
		if not c4_nodes.has(id) or not is_instance_valid(c4_nodes[id]):c4_nodes[id]=model("c4");add_child(c4_nodes[id])
		var n:Node3D=c4_nodes[id];n.global_position=c.p
		var interval=clampf(left/C4_TIME,0,1)*.9+.1
		var led=n.find_child("C4Led",true,false)
		if led:led.visible=fmod(now(),interval)<interval*.5
		if now()>=float(beep_next.get(id,0.0)):beep_next[id]=now()+interval;play("dk_c4_beep",c.p,false,-4.0,45.0)
	for id in c4_nodes.keys():
		if not on or not c4s.has(id):
			if is_instance_valid(c4_nodes[id]):c4_nodes[id].queue_free()
			c4_nodes.erase(id);beep_next.erase(id)
	# ---- rockets in flight (the host's own explodes them; these just fly)
	for i in range(rocket_visuals.size()-1,-1,-1):
		var r=rocket_visuals[i];r.t+=dt
		if not is_instance_valid(r.node) or r.t>3.0:
			if is_instance_valid(r.node):r.node.queue_free()
			rocket_visuals.remove_at(i);continue
		var next:Vector3=r.node.global_position+r.v*dt
		if not game._ray(r.node.global_position,next,[]).is_empty() and r.t>.15:r.node.queue_free();continue
		r.node.global_position=next;game.vfx.ball(next,.1,Color(.6,.58,.55,.25),.6,1.4)
	# ---- the countdown beeps
	if on and dark_at>0 and game.elapsed<dark_at:
		var sec=int(ceil(dark_at-game.elapsed))
		if sec!=count_beeped:count_beeped=sec;play("tick",Vector3.ZERO,true,-6.0)
	else:count_beeped=-1
	# ---- the dark, the player's own light and the lightning
	var want=1.0 if on and given and dark_at>0 and game.elapsed>=dark_at and not lights_on else 0.0
	level=move_toward(level,want,dt*(1.4 if want>level else 3.0))
	var flash=0.0
	for i in bolts.size():
		var d=game.elapsed-float(bolts[i])
		if d<0 or d>1.0 or not on:continue
		flash=maxf(flash,1.0 if d<.12 else (.25 if d<.2 else (.85 if d<.32 else (1.0-(d-.32)/.68)*.6)))
		var key="%d:%d"%[sub_round,i]
		if d>.35 and not thunder_heard.has(key):thunder_heard[key]=true;play("dk_thunder",Vector3.ZERO,true,-3.0)
	apply_darkness(level,flash*level)
func focus_player():
	var lp=game.local_player()
	if lp and lp.alive and not lp.finished:return lp
	return game._spectated()
func apply_darkness(lv:float,flash:float):
	var room=game.room
	if room.get_instance_id()!=saved_room:saved_room=room.get_instance_id();saved.clear();saved_lights.clear();saved_murals.clear();darkened=false
	var env_node=room.find_child("Environment",true,false)
	if env_node==null:return
	var env:Environment=env_node.environment
	if lv<=.001:
		if darkened:restore(env)
		torch.visible=false;lightning.visible=false;return
	if not darkened:capture(env,room)
	darkened=true
	env.ambient_light_energy=float(saved.ambient)*(1.0-.94*lv)+float(saved.ambient)*.55*flash
	env.background_energy_multiplier=float(saved.bg)*(1.0-.97*lv)+float(saved.bg)*.35*flash
	var focus=focus_player();var off=0.0
	if focus:
		# The light rides with the camera (your eye in first person, just behind you in third): above the head it
		# blew the top of the head out in third person.
		var head=focus.position+Vector3.UP*focus.eye_height();off=game.camera.global_position.distance_to(head)
		torch.global_position=game.camera.global_position+Vector3.UP*.3;torch.omni_range=VIEW_R+off+1.0
		torch.visible=true;torch.light_energy=2.1*lv
	else:torch.visible=false
	env.fog_enabled=true;env.fog_mode=Environment.FOG_MODE_DEPTH;env.fog_light_color=Color(0,0,0);env.fog_light_energy=1.0;env.fog_sun_scatter=0.0
	env.fog_density=clampf(lv*(1.0-.6*flash),0,1);env.fog_sky_affect=1.0;env.fog_aerial_perspective=0.0;env.fog_depth_curve=1.3
	env.fog_depth_begin=off+VIEW_R*.35;env.fog_depth_end=off+VIEW_R*(1.0+2.5*flash)
	env.volumetric_fog_enabled=false
	for l in saved_lights:
		if is_instance_valid(l[0]):l[0].visible=bool(l[1]) and lv<.97;l[0].light_energy=float(l[2])*(1.0-.97*lv)
	for m in saved_murals:
		if is_instance_valid(m[0]):m[0].material_override=black if lv>.5 else m[1]
	lightning.visible=flash>.01;lightning.light_energy=flash*1.1
func capture(env:Environment,room:Node):
	saved={"ambient":env.ambient_light_energy,"bg":env.background_energy_multiplier,"fog":env.fog_enabled,"fog_mode":env.fog_mode,"fog_density":env.fog_density,
		"fog_color":env.fog_light_color,"fog_energy":env.fog_light_energy,"fog_sun":env.fog_sun_scatter,"fog_sky":env.fog_sky_affect,"fog_aerial":env.fog_aerial_perspective,
		"fog_begin":env.fog_depth_begin,"fog_end":env.fog_depth_end,"fog_curve":env.fog_depth_curve,"vol":env.volumetric_fog_enabled}
	saved_lights.clear();saved_murals.clear()
	for l in room.find_children("*","Light3D",true,false):saved_lights.append([l,l.visible,l.light_energy])
	for m in room.find_children("*","MeshInstance3D",true,false):
		var mo=m.material_override
		if mo is ShaderMaterial and mo.shader and "mural" in mo.shader.resource_path:saved_murals.append([m,mo])
func restore(env:Environment):
	env.ambient_light_energy=saved.ambient;env.background_energy_multiplier=saved.bg;env.fog_enabled=saved.fog;env.fog_mode=saved.fog_mode;env.fog_density=saved.fog_density
	env.fog_light_color=saved.fog_color;env.fog_light_energy=saved.fog_energy;env.fog_sun_scatter=saved.fog_sun;env.fog_sky_affect=saved.fog_sky;env.fog_aerial_perspective=saved.fog_aerial
	env.fog_depth_begin=saved.fog_begin;env.fog_depth_end=saved.fog_end;env.fog_depth_curve=saved.fog_curve;env.volumetric_fog_enabled=saved.vol
	for l in saved_lights:
		if is_instance_valid(l[0]):l[0].visible=l[1];l[0].light_energy=l[2]
	for m in saved_murals:
		if is_instance_valid(m[0]):m[0].material_override=m[1]
	darkened=false
