extends Node
## V108 车车爆 (mode 10): teams of two race cars point to point down the exclusive mountain map (高原赛道,
## built by tools/rally_track_v108.gd). The user's spec (2026-11-08):
## - Teams of two, one car each (6 colours; an odd player gets a bot partner). Everyone boards (E), at most 20 s,
##   then the rest are put in their seats; a 5 s countdown; go. First aboard drives, second rides; E gets out.
## - Driver: WASD, hold Shift to boost (a gauge: about 4 s full, refills when released). No skills or items.
## - Passenger: W stands up through the sunroof, S sits down. Only a standing passenger uses skills (and, from V109,
##   items). Laugh (奶蛙 Q) here reaches enemies within 5 ice tiles; an infected enemy driver's wheel shakes for
##   2.5 s with the boost locked on; an infected passenger laughs as in the other modes.
## - Durability 20. At 10 or less a tyre is flat (it smokes; the car slips): stop, get out, hold the left button at
##   that wheel 3 s. At 0 the car can't move: both players hold the left button at the car 6 s. Progress is never
##   lost. Falling off a cliff puts the car at the last checkpoint with durability 0. A car on its roof rights
##   itself after 3 s. Cars push each other without damage.
## - 4 minutes (V112, was 3: the course got longer in V111); points by rank only; unfinished cars rank by how far they got. A crossing counts only with both aboard.
## The host simulates the cars (arcade handling on a CharacterBody3D); peers ease toward its snapshots.
const Rules=preload("res://scripts/rules.gd")
const MODEL_KEYS=["hatch","suv","hatch80","pickup70","ranger"]
const BOARD_TIME=20.0
const COUNTDOWN=5.0
const MAX_SPEED=32.0
const BOOST_SPEED=46.0
const REVERSE_SPEED=12.0
const ACCEL=17.0
const BOOST_ACCEL=26.0
const BRAKE=46.0
const COAST=7.0
const OFFROAD_SPEED=19.0
const MUD_SPEED=29.0
const TURN_RATE=1.6
const GRIP=7.0
const GRAVITY=30.0
const BOOST_DRAIN=.25      # gauge per second while boosting (full = 4 s)
const BOOST_REFILL=1.0/7.0 # gauge per second while not boosting
const DURABILITY=20
const FLAT_AT=10
const FLAT_REPAIR=3.0
const FULL_REPAIR=6.0
const FLIP_TIME=3.0
const FALL_DROP=12.0
const LAUGH_RANGE=18.0     # radius: 10 ice tiles across
const EXIT_SPEED=6.0
const BOARD_REACH=9.0
var game
var active=false            # the loaded map is the rally track
var line:=PackedVector3Array()
var dist:=PackedFloat32Array()
var flags:=PackedByteArray()
var half_w:=12.0
var start_d:=0.0
var finish_d:=0.0
var checkpoints:=PackedFloat32Array()
var alt:=PackedVector3Array()
var alt_from:=0.0
var alt_to:=0.0
var alt_half_w:=6.5
var gap_from:=0.0             # where the collapsed road starts (the boost jump)
var lanes:=PackedFloat32Array([-6.0,0.0,6.0])   # V110: the six lane centres across the road
var lip_slope:=.227           # its kicker's slope at the lip (the take-off climb)
var grid:=[]                 # Transform3D x6
var cars:=[]                 # see new_car()
var stage:="board"           # board / count / race
var stage_at:=0.0            # game.elapsed when the stage started
var finish_order:=0
var helpers:=[]              # bot partners added for an odd player count this round
var last_yaw:={}             # local camera follow: car yaw last frame
var root3d:Node3D
var materials:={}
var repairs:={}              # pid -> holding the left button
var settled_reason:=""

var items   # V109: boxes, the 8 items, the 耄耋 barrier (scripts/rally_items.gd)
var traps   # V110: rocks, ice, wind, fords, the dark tunnel, the crowd, engines (scripts/rally_traps.gd)
func setup(g):
	game=g;process_priority=-10   # cars and seats move before main places the camera
	items=preload("res://scripts/rally_items.gd").new();add_child(items);items.setup(self)
	traps=preload("res://scripts/rally_traps.gd").new();add_child(traps);traps.setup(self)
func map_changed(room):
	clear_cars()
	var rl=room.get_node_or_null("Gameplay/RallyLine")
	active=rl!=null
	if not active:return
	line=rl.get_meta("points");dist=rl.get_meta("dist");flags=rl.get_meta("flags");half_w=float(rl.get_meta("half_width"))
	start_d=float(rl.get_meta("start_d"));finish_d=float(rl.get_meta("finish_d"));checkpoints=rl.get_meta("checkpoints");gap_from=Vector2(rl.get_meta("gap")).x;lip_slope=float(rl.get_meta("lip_slope",.227));lanes=rl.get_meta("lanes",lanes)
	var ra=room.get_node_or_null("Gameplay/RallyAlt0")
	if ra:alt=ra.get_meta("points");alt_from=float(ra.get_meta("from_d"));alt_to=float(ra.get_meta("to_d"));alt_half_w=float(ra.get_meta("half_width"))
	grid.clear()
	for k in 6:grid.append(room.get_node("Gameplay/RallyGrid%d"%k).global_transform)
	items.map_changed();traps.map_changed()

# ---------------------------------------------------------------- course helpers
func index_at(d:float)->int:
	var lo=0;var hi=dist.size()-1
	while hi-lo>1:
		var mid=(lo+hi)/2
		if dist[mid]<d:lo=mid
		else:hi=mid
	return lo
func heading(i:int)->Vector3:
	var a=line[maxi(i-2,0)];var b=line[mini(i+2,line.size()-1)];var d=Vector3(b.x-a.x,0,b.z-a.z)
	return d.normalized() if d.length()>.001 else Vector3.FORWARD
func lane_x(k:int)->float:return lanes[clampi(k,0,lanes.size()-1)] if lanes.size()>0 else 0.0
func yaw_of(dir:Vector3)->float:return atan2(-dir.x,-dir.z)
func forward(yaw:float)->Vector3:return Vector3(-sin(yaw),0,-cos(yaw))
func flag_at(i:int,bit:int)->bool:return i>=0 and i<flags.size() and (flags[i]&bit)!=0

# ---------------------------------------------------------------- round
func new_car(k:int,team:int,model:String)->Dictionary:
	var t:Transform3D=grid[k]
	return {"team":team,"model":model,"pos":t.origin,"yaw":t.basis.get_euler().y,"vel":Vector3.ZERO,"speed":0.0,"steer":0.0,
		"driver":0,"passenger":0,"standing":false,"boost":1.0,"boosting":false,"dur":DURABILITY,"flat":-1,"repair":0.0,
		"flip":0.0,"air":false,"normal":Vector3.UP,"i":index_at(start_d),"ai":-1,"d":start_d,"cp":0,"rank":0,"lost":0.0,
		"node":null,"tilt":Basis.IDENTITY,"target":Transform3D(),"spin":0.0,"wobble":0.0,"stall":0.0,"reverse_until":0.0,
		"members":[],"lock":0.0,"falls":0,"flips":0,"losts":0,"grounded":false,"launched":false,"nitro":0.0,"block":0.0,"stun":0.0}
func plan(ids:Array)->Array:
	## Host, round start (main._next_round): teams of two, a bot partner for an odd count, one car per team.
	remove_helpers()
	ids=ids.filter(func(pid):return game.players.has(pid))
	if not active:return ids
	if ids.size()%2==1 and not game.training:
		var bot=game._add_player(-60-helpers.size(),"副驾陪练",true,"naifrog" if game.rng.randf()<.5 else "maodie")
		bot.locked=true;helpers.append(bot.pid);ids.append(bot.pid)
	clear_cars()
	var count=clampi(int(ceil(ids.size()/2.0)),1,6)
	var models=MODEL_KEYS.duplicate();models.shuffle()
	for t in count:cars.append(new_car(t,t,models[t%models.size()]))
	for k in ids.size():
		var team=mini(int(k/2),count-1)
		cars[team].members.append(ids[k])
	finish_order=0;stage="board";stage_at=game.elapsed;repairs.clear();settled_reason="";items.reset();traps.reset()
	ensure_nodes()
	return ids
func team_for(pid:int)->int:
	for t in cars.size():
		if pid in cars[t].members:return t
	return -1
func spawn_for(pid:int)->Vector3:
	## On foot beside your car on the grid: behind it, left or right.
	var t=team_for(pid)
	if t<0:return grid[0].origin+Vector3.UP
	var slot=cars[t].members.find(pid)
	return Transform3D(Basis(Vector3.UP,cars[t].yaw),cars[t].pos)*Vector3(-1.6 if slot==0 else 1.6,.2,7.6)
func reset():
	repairs.clear()
	if game.mode!=10 or not active:clear_cars();remove_helpers()
func begin():
	if game.mode!=10:return
	stage="board";stage_at=game.elapsed
	if game.training:stage="race"
func remove_helpers():
	if not game.is_host():helpers.clear();return
	for pid in helpers:
		if game.players.has(pid):game._remove_player(pid)
	helpers.clear()
func removed(id:int):
	for car in cars:
		if car.driver==id:car.driver=0
		if car.passenger==id:car.passenger=0;car.standing=false
		car.members.erase(id)
	repairs.erase(id);items.held.erase(id)

# ---------------------------------------------------------------- nodes
func clear_cars():
	for car in cars:
		if is_instance_valid(car.node):car.node.queue_free()
	cars.clear()
func car_material(key:String,color:=Color.WHITE)->Material:
	var k=key+color.to_html()
	if materials.has(k):return materials[k]
	var m=StandardMaterial3D.new();m.roughness=.6
	if key=="Glass":
		m.albedo_color=Color(.55,.70,.85,.28);m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;m.roughness=.05;m.metallic=.2;m.cull_mode=BaseMaterial3D.CULL_DISABLED
	else:
		m.vertex_color_use_as_albedo=true;m.vertex_color_is_srgb=true;m.cull_mode=BaseMaterial3D.CULL_DISABLED
		if key=="Paint":m.albedo_color=color;m.roughness=.5;m.metallic=.08
	materials[k]=m;return m
func ensure_nodes():
	if cars.is_empty():return
	if not is_instance_valid(root3d) or root3d.get_parent()!=game.room:
		root3d=Node3D.new();root3d.name="RallyCars";game.room.add_child(root3d)
	for t in cars.size():
		var car=cars[t]
		if is_instance_valid(car.node):continue
		var body=CharacterBody3D.new();body.name="RallyCar%d"%t;body.collision_layer=8;body.collision_mask=1
		body.floor_max_angle=deg_to_rad(52);body.floor_snap_length=1.4;body.floor_constant_speed=true;body.safe_margin=.06
		for x in [-.9,.9]:
			var cs=CollisionShape3D.new();var cap=CapsuleShape3D.new();cap.radius=1.4;cap.height=10.2;cs.shape=cap
			cs.rotation.x=PI/2;cs.position=Vector3(x,1.4,0);body.add_child(cs)
		body.set_meta("rally_car",t)
		var tilt=Node3D.new();tilt.name="Tilt";body.add_child(tilt)
		var model=load("res://assets/models/rally/car_%s.glb"%car.model).instantiate();model.name="Model";tilt.add_child(model)
		var color=Rules.team_color(10,car.team)
		for mi in model.find_children("*","MeshInstance3D",true,false):
			for s in mi.mesh.get_surface_count():
				var mat=mi.mesh.surface_get_material(s);var name=mat.resource_name if mat else "Body"
				mi.set_surface_override_material(s,car_material(name if name in ["Paint","Glass"] else "Body",color))
		# headlights for the tunnel; a smoking wheel when flat
		for x in [-1.5,1.5]:
			var l=SpotLight3D.new();l.position=Vector3(x,1.6,-5.4);l.spot_range=55;l.spot_angle=28;l.light_energy=0.0;l.light_color=Color(1,.95,.82);tilt.add_child(l);l.name="Headlight"
		var smoke=CPUParticles3D.new();smoke.name="Smoke";smoke.amount=24;smoke.lifetime=1.4;smoke.emitting=false;smoke.direction=Vector3.UP;smoke.spread=25
		smoke.initial_velocity_min=1.5;smoke.initial_velocity_max=3.0;smoke.gravity=Vector3(0,1.2,0);smoke.scale_amount_min=.6;smoke.scale_amount_max=1.3
		var sm=SphereMesh.new();sm.radius=.5;sm.height=1.0;var smat=StandardMaterial3D.new();smat.albedo_color=Color(.25,.25,.25,.5);smat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;smat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;sm.material=smat;smoke.mesh=sm
		tilt.add_child(smoke)
		var flame=CPUParticles3D.new();flame.name="Flame";flame.amount=30;flame.lifetime=.25;flame.emitting=false;flame.direction=Vector3(0,0,1);flame.spread=8
		flame.initial_velocity_min=10;flame.initial_velocity_max=16;flame.gravity=Vector3.ZERO;flame.scale_amount_min=.25;flame.scale_amount_max=.5;flame.position=Vector3(.8,.9,5.6)
		var fm=SphereMesh.new();fm.radius=.4;fm.height=.8;var fmat=StandardMaterial3D.new();fmat.albedo_color=Color(1,.6,.2);fmat.emission_enabled=true;fmat.emission=Color(1,.5,.15);fmat.emission_energy_multiplier=3;fmat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;fm.material=fmat;flame.mesh=fm
		tilt.add_child(flame)
		root3d.add_child(body);body.global_position=car.pos;body.rotation.y=car.yaw
		car.node=body;car.target=Transform3D(Basis(Vector3.UP,car.yaw),car.pos)
func model_node(car,name:String)->Node3D:
	if not is_instance_valid(car.node):return null
	return car.node.get_node("Tilt/Model").find_child(name,true,false)
func seat_point(car,role:String)->Vector3:
	## World point where a seated player's feet go (role "driver" / "passenger" / "standing").
	var tilt:Node3D=car.node.get_node("Tilt")
	var marker=model_node(car,"SeatDriver" if role=="driver" else ("Sunroof" if role=="standing" else "SeatPassenger"))
	var local=marker.position if marker else Vector3(-1.1 if role=="driver" else 1.0,1.5,0)
	if role=="standing":local.y-=1.55   # feet on the seat, waist at the roof
	return tilt.global_transform*local

# ---------------------------------------------------------------- queries used by main / ui
func car_of(p)->Dictionary:
	if p==null:return {}
	for car in cars:
		if car.driver==p.pid or car.passenger==p.pid:return car
	return {}
func seated(p)->bool:return game.mode==10 and active and not car_of(p).is_empty()
func role(p)->String:
	var car=car_of(p)
	if car.is_empty():return ""
	if car.driver==p.pid:return "driver"
	return "standing" if car.standing else "passenger"
func can_use_skill(p)->bool:return role(p)=="standing" and float(car_of(p).get("stun",0.0))<=game.elapsed
func countdown_text()->String:
	if game.mode!=10 or not active or game.phase!="playing" or game.training:return ""
	if stage=="count":return str(int(ceil(countdown_time()-(game.elapsed-stage_at))))
	if stage=="race" and game.elapsed-stage_at<1.0:return "出发！"
	return ""
func countdown_start()->float:return stage_at+countdown_time() if stage=="count" else stage_at
func board_time()->float:return 2.0 if game.fast_test else BOARD_TIME        # (smoke runs: everything quick)
func countdown_time()->float:return 1.0 if game.fast_test else COUNTDOWN
func driving_input(p)->bool:return seated(p)

# ---------------------------------------------------------------- host: actions
func interact(p)->bool:
	## E: board your team's car (driver seat first), or get out of it.
	if game.mode!=10 or not active:return false
	var car=car_of(p)
	if not car.is_empty():
		if car.speed>EXIT_SPEED and stage=="race":return true
		leave(p,car,true);return true
	var t=team_for(p.pid)
	if t<0 or t>=cars.size():return true
	car=cars[t]
	if Vector2(p.position.x-car.pos.x,p.position.z-car.pos.z).length()>BOARD_REACH:return true
	board(p,car);return true
func board(p,car,want:=""):
	## want "driver" / "passenger" (V113: players pick their seat); otherwise the first free seat, driver first.
	if not car_of(p).is_empty():return   # already in a seat (never both seats)
	if want=="passenger" and car.passenger==0:car.passenger=p.pid;car.standing=false
	elif want!="passenger" and car.driver==0:car.driver=p.pid
	elif car.passenger==0:car.passenger=p.pid;car.standing=false
	elif car.driver==0:car.driver=p.pid
	else:return
	repairs.erase(p.pid)
	p.collision_layer=0;p.collision_mask=0;p.velocity=Vector3.ZERO;p.push=Vector3.ZERO;p.wish=Vector2.ZERO
	p.crouching=true;p.apply_body()
	game._broadcast_snapshot(true)
func leave(p,car,place:bool):
	var was_driver=car.driver==p.pid
	if was_driver:car.driver=0
	else:car.passenger=0;car.standing=false
	if p.laugh_source:game.laughter.cancel(p)
	p.collision_layer=2;p.collision_mask=3;p.velocity=Vector3.ZERO;p.crouching=false;p.apply_body();p.floor_snap_length=.2
	if place and is_instance_valid(car.node):
		var b=Basis(Vector3.UP,car.yaw)
		var spots=[Vector3(-4.0 if was_driver else 4.0,.4,0),Vector3(4.0 if was_driver else -4.0,.4,0),Vector3(0,.4,7.5)]
		var q=line[clampi(car.i,0,line.size()-1)];var car_on_road=lateral(car)<half_w
		for s in spots:
			var at=car.pos+b*s
			# V109: step out on the road side (never past a fence or off the edge, unless the car itself is off the road)
			if car_on_road and Vector2(at.x-q.x,at.z-q.z).length()>half_w+.5:continue
			var hit=game._ray(car.pos+Vector3.UP*1.0,at+Vector3.UP*1.0)
			if hit.is_empty():hit=game._ray(car.pos+Vector3.UP*2.4,at+Vector3.UP*2.4)
			if hit.is_empty():
				var ground=game._ray(at+Vector3.UP*3,at+Vector3.DOWN*6)
				p.position=ground.position+Vector3.UP*.1 if ground else at;break
	game._broadcast_snapshot(true)
func primary(p)->bool:
	## Left button: hold to repair (on foot by your car). Items arrive in V109.
	if game.mode!=10 or not active:return false
	if seated(p):
		if can_use_skill(p) and p.laugh_left<=0:items.use(p)   # V109: the item in hand, out of the sunroof
		return true
	repairs[p.pid]=true;return true   # V116 (the user): repairs are on the held left button again (let go = "release")
func release(p):repairs.erase(p.pid)
func client_action(p,action:String):
	## V113: E by your car picks a seat ("rl_seat_driver" / "rl_seat_passenger"). ("rl_repair" is kept for tests; players hold the left button, V116.)
	if game.mode!=10 or not active:return
	if action=="rl_repair":
		if car_of(p).is_empty():repairs[p.pid]=true
		return
	if not car_of(p).is_empty():return
	var t=team_for(p.pid)
	if t<0 or t>=cars.size():return
	var car=cars[t]
	if Vector2(p.position.x-car.pos.x,p.position.z-car.pos.z).length()>BOARD_REACH:return
	board(p,car,"driver" if action=="rl_seat_driver" else "passenger")
func needs_repair(car)->bool:return car.dur<=0 or car.flat>=0
func in_repair_reach(p,car)->bool:
	## Flat: by the smoking wheel (4.5); broken: anywhere round the car (9). No aiming needed (V113).
	var at=wheel_point(car,car.flat) if car.dur>0 and car.flat>=0 else car.pos
	return Vector2(p.position.x-at.x,p.position.z-at.z).length()<(4.5 if car.dur>0 else 9.0)
# ---------------------------------------------------------------- local: E and the seat chooser (V113)
var chooser:=false
var e_down_at:=-1.0
var e_repairing:=false
func local_e(pressed:bool)->bool:
	## E for the local player in this mode. On foot by your car: pick a seat (both free: a chooser, 1 / 2).
	## (V116: repairing is the held left button again, not E.) In a car E gets out as before (returns false: the usual pickup).
	var p=game.local_player()
	if p==null or not active or game.mode!=10 or game.phase!="playing":return false
	if not car_of(p).is_empty():chooser=false;return false
	var t=team_for(p.pid)
	if t<0 or t>=cars.size():return true
	var car=cars[t]
	if pressed:
		e_down_at=game.elapsed
		if chooser:chooser=false;return true
		open_seats(p,car);return true
	return true
func open_seats(p,car):
	if Vector2(p.position.x-car.pos.x,p.position.z-car.pos.z).length()>BOARD_REACH:return
	if car.driver==0 and car.passenger==0:chooser=true
	elif car.driver==0:game._request_action("rl_seat_driver")
	elif car.passenger==0:game._request_action("rl_seat_passenger")
func local_key(k:int)->bool:
	## 1 = driver, 2 = passenger while the chooser is open.
	if not chooser:return false
	chooser=false
	game._request_action("rl_seat_driver" if k==1 else "rl_seat_passenger");return true
func chooser_open()->bool:
	if not chooser:return false
	var p=game.local_player()
	var t=team_for(p.pid) if p else -1
	if p==null or game.mode!=10 or game.phase!="playing" or not car_of(p).is_empty() or t<0 or t>=cars.size() or Vector2(p.position.x-cars[t].pos.x,p.position.z-cars[t].pos.z).length()>BOARD_REACH+1.0:
		chooser=false
	return chooser
func before_motion(p,_dt)->bool:
	## Seated players don't walk (their place is set by tick); the passenger's W / S stand up / sit down.
	if game.mode!=10 or not active:return false
	var car=car_of(p)
	if car.is_empty():return false
	if car.passenger==p.pid and p.laugh_left<=0 or (car.passenger==p.pid and p.laugh_source):
		if p.wish.y<-.5 and not car.standing:car.standing=true;p.crouching=false;p.apply_body();game._broadcast_snapshot(true)
		elif p.wish.y>.5 and car.standing:
			car.standing=false;p.crouching=true;p.apply_body()
			if p.laugh_source:game.laughter.cancel(p)
			game._broadcast_snapshot(true)
	p.velocity=Vector3.ZERO;p.push=Vector3.ZERO;p.jump_queued=false;p.jump_buffer=0
	return true

# ---------------------------------------------------------------- host: simulation
func tick(dt:float):
	if not active or cars.is_empty():return
	ensure_nodes()
	if game.training:stage="race"
	match stage:
		"board":
			game.time_left=game.duration
			var everyone=true
			for car in cars:
				for pid in car.members:
					if game.players.has(pid) and car.driver!=pid and car.passenger!=pid:everyone=false
			if game.elapsed-stage_at>=board_time():
				for car in cars:
					for pid in car.members:
						var p=game.players.get(pid)
						if p and car_of(p).is_empty():board(p,car)
				everyone=true
			if everyone:stage="count";stage_at=game.elapsed;game._broadcast_snapshot(true)
		"count":
			game.time_left=game.duration
			if game.elapsed-stage_at>=countdown_time():stage="race";stage_at=game.elapsed;game._broadcast_snapshot(true)
	for car in cars:drive(car,dt)
	collide_cars()
	items.tick(dt);traps.tick(dt)
	for car in cars:
		track(car,dt)
		repair_tick(car,dt)
		catch_fallers(car)
	place_occupants()
func drive(car,dt:float):
	var body:CharacterBody3D=car.node
	var p=game.players.get(car.driver) if car.driver!=0 else null
	var moving=stage=="race"
	var throttle=0.0;var steer=0.0;var want_boost=false
	if p and moving and car.dur>0 and car.flip<=0:
		throttle=-p.wish.y;steer=p.wish.x;want_boost=p.sprint
		if p.laugh_left>0 and not p.laugh_source:
			# infected by an enemy 奶蛙's laugh: the wheel shakes and the boost is locked on
			steer=clampf(steer+sin(game.elapsed*11.0+car.team)*.95,-1,1);want_boost=true;car.wobble=1.0
		else:car.wobble=move_toward(car.wobble,0,dt*3)
	if car.rank>0:throttle=-1.0 if car.speed>.5 else 0.0;steer=0.0;want_boost=false   # over the line: pull up
	var stunned=float(car.stun)>game.elapsed   # V109 flashbang: stopped dead, nobody acts
	if stunned:throttle=0.0;steer=0.0;want_boost=false
	if float(car.block)>game.elapsed:want_boost=false   # V109 basketball / rock: no boost for a moment
	var nitro=float(car.nitro)>game.elapsed           # V109 iced tea: boost doubled, the gauge doesn't drain
	car.steer=move_toward(car.steer,steer,dt*5.0)
	var forced=p!=null and p.laugh_left>0 and not p.laugh_source
	car.boosting=want_boost and throttle>0 and (car.boost>0 or forced or nitro)
	if car.boosting and not forced and not nitro:car.boost=maxf(0,car.boost-BOOST_DRAIN*dt)
	elif not car.boosting:car.boost=minf(1,car.boost+BOOST_REFILL*dt)
	if car.flip>0:
		car.flip-=dt;car.speed=0;car.vel=car.vel.move_toward(Vector3.ZERO,30*dt)
		if car.flip<=0:car.flip=0.0
	var on_floor=body.is_on_floor()
	var fwd=forward(car.yaw)
	# The broken road: crossing its lip launches the car along the kicker's slope at its speed (a set take-off, so
	# only the speed decides it: boosted ~46 clears the far edge, 32 hits the wall well below the top).
	if car.ai<0 and not car.launched and car.speed>5.0 and car.flip<=0 and car.d>=gap_from-1.0 and car.d<gap_from+6.0:
		car.vel=fwd*car.speed+Vector3.UP*car.speed*lip_slope;car.launched=true;car.grounded=false;on_floor=false
	if car.launched and (car.d<gap_from-40.0 or (body.is_on_floor() and car.d>gap_from+40.0)):car.launched=false
	var top=(MAX_SPEED+2.0*(BOOST_SPEED-MAX_SPEED) if nitro else BOOST_SPEED) if car.boosting else MAX_SPEED
	var lat=lateral(car)
	var on_alt=car.ai>=0
	if on_alt:top=minf(top,MUD_SPEED*(1.3 if car.boosting else 1.0))
	elif lat>half_w+1.5:top=minf(top,OFFROAD_SPEED)
	if car.flat>=0:top*=.82
	if on_floor and car.flip<=0 and not (car.launched and car.d<gap_from+40.0):
		if throttle>0:car.speed=move_toward(car.speed,top*throttle,(BOOST_ACCEL*(1.6 if nitro else 1.0) if car.boosting else ACCEL)*dt) if car.speed<top else move_toward(car.speed,top,BRAKE*.5*dt)
		elif throttle<0:car.speed=move_toward(car.speed,0,BRAKE*dt) if car.speed>.5 else move_toward(car.speed,-REVERSE_SPEED,ACCEL*dt)
		else:car.speed=move_toward(car.speed,0,COAST*dt)
		var rate=TURN_RATE*clampf(absf(car.speed)/8.0,0,1)*(1.0-.4*clampf(absf(car.speed)/BOOST_SPEED,0,1))
		traps.slide(car,dt)   # V111: on oil the tail swings out
		car.yaw=wrapf(car.yaw-car.steer*rate*signf(car.speed)*dt,-PI,PI);fwd=forward(car.yaw)
		var grip=GRIP*(.45 if car.flat>=0 else 1.0)*(.35 if car.wobble>.5 else 1.0)*traps.grip_factor(car)   # V111: oil slicks
		var hv=Vector3(car.vel.x,0,car.vel.z);hv=hv.lerp(fwd*car.speed,1.0-exp(-grip*dt))
		if car.flat>=0:hv+=Vector3(-fwd.z,0,fwd.x)*sin(game.elapsed*5.3+car.team)*1.4*clampf(absf(car.speed)/MAX_SPEED,0,1)
		car.slip=clampf((absf(hv.dot(Vector3(-fwd.z,0,fwd.x)))-5.0)/10.0,0,1)   # V113: sideways skid -> tyre squeal
		var n:Vector3=body.get_floor_normal()
		if n.y<.93:n=Vector3.UP   # resting on an edge (the broken road's lip), not a slope: keep going straight
		# along the slope with exactly this horizontal velocity (the engine keeps the horizontal part on a floor)
		var along=Vector3(hv.x,-(hv.x*n.x+hv.z*n.z)/maxf(n.y,.3),hv.z)
		car.vel=along+Vector3.DOWN*1.5   # straight down: parked on a slope it stays put (floor_stop_on_slope)
		if absf(car.speed)<.05 and throttle==0.0 and Vector3(hv.x,0,hv.z).length()<.3:car.vel=Vector3.DOWN*1.5
		car.normal=car.normal.lerp(n,minf(1,dt*8))
		car.grounded=true
	else:
		if car.grounded and car.flip<=0:
			# just left the ground: carry on along the ramp at the car's own speed (a kicker launches you)
			car.vel=fwd*car.speed+Vector3.UP*maxf(car.speed,0.0)*course_slope(car)
		car.grounded=false;car.slip=0.0
		car.vel.y-=GRAVITY*dt
		car.normal=car.normal.lerp(Vector3.UP,minf(1,dt*1.5))
	if stunned:car.speed=0.0;car.vel.x=0.0;car.vel.z=0.0
	var falling=car.vel.y
	body.velocity=car.vel;body.rotation.y=car.yaw
	body.move_and_slide()
	car.vel=body.velocity;car.pos=body.global_position
	if body.is_on_floor() and car.air and falling<-26 and car.flip<=0 and game.rng.randf()<.5:flip(car)
	car.air=not body.is_on_floor()
	car.air_t=float(car.get("air_t",0.0))+dt if car.air else 0.0   # V111: a fall needs real air time
	# wall hits take the speed off
	var walled=false
	for k in body.get_slide_collision_count():
		if body.get_slide_collision(k).get_normal().y<.5:walled=true
	if walled and on_floor:
		var hv2=Vector3(car.vel.x,0,car.vel.z).length()
		if hv2<absf(car.speed)*.7:car.speed=signf(car.speed)*hv2
	# the mud track throws a fast car over
	if on_alt and on_floor and car.flip<=0 and absf(car.speed)>MUD_SPEED*.9 and game.rng.randf()<dt*.5:flip(car)
	# stuck bot drivers back off
	if p and p.bot and stage=="race" and throttle>0 and Vector3(car.vel.x,0,car.vel.z).length()<2.0 and car.flip<=0 and car.dur>0:car.stall+=dt   # (actual movement: a wedged car can still "want" speed)
	else:car.stall=0.0
func course_slope(car)->float:
	## Rise per unit along the road just behind the car (the engine drops vertical speed on a floor, so a take-off
	## takes its climb from the course itself).
	if car.ai>=0:return 0.0
	if flag_at(car.i,16):return lip_slope   # leaving the broken road's kicker
	var i=clampi(car.i,2,line.size()-1)
	while i>2 and flag_at(i,16):i-=1   # over the broken road: the lip's slope
	return clampf((line[i].y-line[i-1].y)/maxf(dist[i]-dist[i-1],.1),-.6,.6)
func catch_fallers(car):
	## V110: a teammate on foot who drops well below the car (off a cliff, into the gorge) lands back beside it.
	for pid in car.members:
		var p=game.players.get(pid)
		if p==null or not car_of(p).is_empty() or not is_instance_valid(car.node):continue
		if p.position.y<car.pos.y-15.0 or p.position.y<-70.0:
			var side=Vector3(cos(car.yaw),0,-sin(car.yaw))*(-4.0 if car.members.find(pid)==0 else 4.0)
			p.position=car.pos+side+Vector3.UP*1.0;p.velocity=Vector3.ZERO;p.push=Vector3.ZERO
func put_back(car):
	## A bot car wedged somewhere it can't back out of: onto the centre of the road where it is (no penalty).
	var i=clampi(car.i,0,line.size()-1);var h=heading(i)
	car.pos=line[i]+Vector3.UP*.6;car.yaw=yaw_of(h);car.vel=Vector3.ZERO;car.speed=0.0;car.flip=0.0;car.air=false
	car.node.global_position=car.pos;car.node.rotation.y=car.yaw
func dodge(car,lane:float)->float:
	## V111: a bot heading for a lane with a mound / oil / roadblock coming up moves to the nearest clear lane.
	var n=lanes.size()
	if n==0 or traps==null:return lane
	var w=2.0*(half_w-1.0)/n
	var k=clampi(int(floor((lane+(half_w-1.0))/w)),0,n-1)
	var d0=car.d+2.0;var d1=car.d+20.0+absf(car.speed)*1.6
	if not traps.lane_blocked(d0,d1,k):return lane
	for step in range(1,n):
		for s in [-1,1]:
			var j=k+s*step
			if j>=0 and j<n and not traps.lane_blocked(d0,d1,j):return lane_x(j)
	return lane
func flip(car):
	car.flip=FLIP_TIME;car.speed=0.0;car.flips+=1
	game.effect.rpc("impact",car.pos+Vector3.UP*2,car.pos+Vector3.UP*2,0)
func lateral(car)->float:
	var q=line[clampi(car.i,0,line.size()-1)];return Vector2(car.pos.x-q.x,car.pos.z-q.z).length()
func track(car,dt:float):
	## Progress along the course (main line, or the mud shortcut), checkpoints, falls, getting lost, the finish.
	var best=INF;var bi=car.i
	for i in range(maxi(0,car.i-20),mini(line.size(),car.i+45)):
		var dd=Vector2(line[i].x-car.pos.x,line[i].z-car.pos.z).length_squared()
		if dd<best:best=dd;bi=i
	car.i=bi;var dm=sqrt(best);var ref_y=line[bi].y;car.d=dist[bi]
	car.ai=-1
	if alt.size()>1 and car.d>alt_from-80 and car.d<alt_to+20:
		var ab=INF;var ai=0
		for i in alt.size():
			var dd=Vector2(alt[i].x-car.pos.x,alt[i].z-car.pos.z).length_squared()
			if dd<ab:ab=dd;ai=i
		var da=sqrt(ab)
		if da<dm-2.0 and da<alt_half_w+8:
			car.ai=ai;ref_y=alt[ai].y;dm=da
			car.d=lerpf(alt_from,alt_to,float(ai)/(alt.size()-1))
			car.i=index_at(car.d)
	if car.rank==0:
		while car.cp+1<checkpoints.size() and car.d>=checkpoints[car.cp+1]:car.cp+=1
	# V111: a fall = dropped FALL_DROP under the road while in the air (driving down a grassy bank on the ground is
	# only "off the course", below), or far under it whatever happens
	if car.rank==0 and ((car.pos.y<ref_y-FALL_DROP and float(car.get("air_t",0.0))>.5) or car.pos.y<ref_y-40.0 or car.pos.y<-80):
		respawn(car,true);return
	if dm>half_w+34:car.lost+=dt
	else:car.lost=0.0
	if car.lost>5.0:respawn(car,false);return
	if car.rank==0 and car.d>=finish_d and car.driver!=0 and car.passenger!=0 and stage=="race":
		finish_order+=1;car.rank=finish_order
		for pid in [car.driver,car.passenger]:
			var p=game.players.get(pid)
			if p:p.finished=true
		var names=[car.driver,car.passenger].map(func(pid):return game.players[pid].nickname if game.players.has(pid) else "")
		game.announce("%s 第 %d 个冲线：%s"%[Rules.team_name(10,car.team),finish_order," 和 ".join(names)])
		game.effect.rpc("win",car.pos,car.pos,car.driver)
		game._broadcast_snapshot(true)
func respawn(car,repair:bool):
	var d=checkpoints[clampi(car.cp,0,checkpoints.size()-1)]
	var i=index_at(d);var h=heading(i);var r=Vector3(-h.z,0,h.x)
	var lane=lane_x([2,3,1,4,0,5][car.team%6])   # V110: each team its own lane
	car.pos=line[i]+r*lane+Vector3.UP*.6;car.yaw=yaw_of(h);car.vel=Vector3.ZERO;car.speed=0.0;car.flip=0.0;car.i=i;car.ai=-1;car.lost=0.0;car.air=false;car.launched=false
	car.normal=Vector3.UP;car.node.global_position=car.pos;car.node.rotation.y=car.yaw
	if repair:car.dur=0;car.flat=-1;car.repair=0.0;car.falls+=1
	else:car.losts+=1
	if repair:game.announce("%s 掉下悬崖，回到检查点等待维修"%Rules.team_name(10,car.team))
	else:game.announce("%s 离开赛道太久，回到检查点"%Rules.team_name(10,car.team))   # V111
	game._broadcast_snapshot(true)
func damage(car,amount:int,wheel:=-1):
	## Durability loss (items in V109, falling rocks in V110). 10 or less: a tyre goes flat; 0: repair state.
	if car.dur<=0:return
	car.dur=maxi(0,car.dur-amount)
	if car.dur<=0:car.flat=-1;car.repair=0.0
	elif car.dur<=FLAT_AT and car.flat<0:car.flat=wheel if wheel>=0 else game.rng.randi_range(0,3);car.repair=0.0
func wheel_point(car,index:int)->Vector3:
	var w=model_node(car,["Wheel_FL","Wheel_FR","Wheel_RL","Wheel_RR"][clampi(index,0,3)])
	return w.global_position if w else car.pos
func repair_tick(car,dt:float):
	## Flat tyre: anyone of the team on foot, at the smoking wheel, holding the left button (3 s).
	## Durability 0: both of the team on foot at the car, holding (6 s). The car must be stopped. Never reset.
	if car.dur>0 and car.flat<0:car.repair=0.0;return
	if Vector3(car.vel.x,0,car.vel.z).length()>1.5:return
	var fixing=[]
	for pid in car.members:
		var p=game.players.get(pid)
		if not p or not repairs.has(pid) or not car_of(p).is_empty() or p.laugh_left>0:continue
		if in_repair_reach(p,car):fixing.append(pid)   # V113: no aiming, just stand there holding E
	var need=1 if car.dur>0 else mini(2,maxi(1,car.members.filter(func(pid):return game.players.has(pid)).size()))
	if game.training:need=1
	if fixing.size()<need:return
	car.repair+=dt
	if car.repair>=(FLAT_REPAIR if car.dur>0 else FULL_REPAIR):
		car.dur=DURABILITY;car.flat=-1;car.repair=0.0
		game.announce("%s 修好了车"%Rules.team_name(10,car.team));game.effect.rpc("arcade_start",car.pos+Vector3.UP*2,car.pos,0)
		game._broadcast_snapshot(true)
func collide_cars():
	## Cars push each other (no damage): three circles along each car.
	for a in range(cars.size()):
		for b in range(a+1,cars.size()):
			var A=cars[a];var B=cars[b]
			if absf(A.pos.y-B.pos.y)>4:continue
			var fa=forward(A.yaw);var fb=forward(B.yaw)
			for oa in [-3.3,0.0,3.3]:
				for ob in [-3.3,0.0,3.3]:
					var pa=A.pos+fa*oa;var pb=B.pos+fb*ob;var dlt=Vector3(pb.x-pa.x,0,pb.z-pa.z);var d=dlt.length()
					if d>=4.4 or d<.001:continue
					var n=dlt/d;var push=(4.4-d)*.5
					A.pos-=n*push;B.pos+=n*push
					var rel=(A.vel-B.vel).dot(n)
					if rel>0:
						A.vel-=n*rel*.8;B.vel+=n*rel*.8
						if rel>4.0:A.speed*=.85;B.speed*=.85   # a real bump costs speed; rubbing side by side doesn't
					A.node.global_position=A.pos;B.node.global_position=B.pos
func place_occupants():
	for car in cars:
		for pid in [car.driver,car.passenger]:
			if pid==0 or not game.players.has(pid):continue
			var p=game.players[pid]
			var r="driver" if pid==car.driver else ("standing" if car.standing else "passenger")
			p.position=seat_point(car,r);p.velocity=Vector3.ZERO
			if not p.look_ready or p.bot:p.yaw=car.yaw
			var crouch=r!="standing"
			if p.crouching!=crouch:p.crouching=crouch;p.apply_body()
			p.collision_layer=0;p.collision_mask=0

# ---------------------------------------------------------------- everyone: visuals
func _process(dt):
	if game==null or not active or cars.is_empty() or game.mode!=10:return
	ensure_nodes()
	var host=game.is_host()
	for car in cars:
		var body:CharacterBody3D=car.node
		if not host:
			var t:Transform3D=car.target
			car.pos=car.pos.lerp(t.origin,minf(dt*14,1));car.yaw=lerp_angle(car.yaw,t.basis.get_euler().y,minf(dt*14,1))
			body.global_position=car.pos;body.rotation.y=car.yaw
		var tilt:Node3D=body.get_node("Tilt")
		var up=car.normal.normalized() if car.normal.length()>.1 else Vector3.UP
		var f=forward(car.yaw);var right=f.cross(up).normalized();var fw=up.cross(right).normalized()
		var basis=Basis(right,up,-fw)
		if car.flip>0:basis=Basis(f,PI*.85)*basis
		tilt.global_basis=tilt.global_basis.slerp(basis.orthonormalized(),minf(1,dt*10))
		car.spin+=car.speed*dt/1.1
		for k in 4:
			var w=model_node(car,["Wheel_FL","Wheel_FR","Wheel_RL","Wheel_RR"][k])
			if w:
				w.rotation=Vector3(-car.spin,(-car.steer*.45) if k<2 else 0.0,0)
				w.scale=Vector3(1,.82,1) if car.flat==k else Vector3.ONE
		var sw=model_node(car,"SteeringWheel")
		if sw:
			if not sw.has_meta("rest"):sw.set_meta("rest",sw.basis)
			sw.basis=Basis(sw.get_meta("rest"))*Basis(Vector3.UP,-car.steer*1.4+sin(game.elapsed*24)*.6*car.wobble)
		var smoke:CPUParticles3D=tilt.get_node("Smoke")
		smoke.emitting=car.flat>=0 or car.dur<=0
		if smoke.emitting:
			var at=model_node(car,["Wheel_FL","Wheel_FR","Wheel_RL","Wheel_RR"][car.flat]).position if car.flat>=0 else Vector3(0,2.5,-4)
			smoke.position=at+Vector3.UP*.3
		var flame:CPUParticles3D=tilt.get_node("Flame");flame.emitting=car.boosting
		var lamps_on=flag_at(car.i,2) or flag_at(mini(car.i+15,flags.size()-1),2)
		for l in tilt.get_children():
			if l is SpotLight3D:l.light_energy=move_toward(l.light_energy,4.0 if lamps_on else 0.0,dt*6)
	# Seated players ride along (peers: after easing the cars, so camera and car agree).
	if not host:
		for car in cars:
			for pid in [car.driver,car.passenger]:
				if pid!=0 and game.players.has(pid):
					var p=game.players[pid];var r="driver" if pid==car.driver else ("standing" if car.standing else "passenger")
					p.position=seat_point(car,r);p.target_pos=p.position;p.rotation.y=car.yaw
func follow_yaw(p)->float:
	## The local camera turns with your car: the car's yaw change since last frame.
	var car=car_of(p)
	if car.is_empty():last_yaw.erase(p.pid);return 0.0
	var prev=float(last_yaw.get(p.pid,car.yaw));last_yaw[p.pid]=car.yaw
	return wrapf(car.yaw-prev,-PI,PI)
func camera_point(focus,yaw:float,pitch:float,first:bool)->Variant:
	## Camera position for a seated player (null when not in a car): the eye in first person, else behind the car.
	var car=car_of(focus)
	if car.is_empty() or not is_instance_valid(car.node):return null
	if first:return focus.position+Vector3.UP*focus.eye_height()
	var centre=car.node.global_position+Vector3.UP*3.2
	var desired=centre+Vector3(0,4.2,15.5).rotated(Vector3.RIGHT,clampf(pitch,-.9,.5)).rotated(Vector3.UP,yaw)
	var q=PhysicsRayQueryParameters3D.create(centre,desired,1)
	var hit=game.get_world_3d().direct_space_state.intersect_ray(q)
	return hit.position+(centre-hit.position).normalized()*.4 if hit else desired

# ---------------------------------------------------------------- sync
func state()->Dictionary:
	if game.mode!=10 or not active:return {}
	var out=[]
	for car in cars:
		out.append([snappedf(car.pos.x,.01),snappedf(car.pos.y,.01),snappedf(car.pos.z,.01),snappedf(car.yaw,.001),
			snappedf(car.normal.x,.01),snappedf(car.normal.y,.01),snappedf(car.normal.z,.01),snappedf(car.speed,.1),snappedf(car.steer,.01),
			car.driver,car.passenger,1 if car.standing else 0,car.dur,car.flat,snappedf(car.repair,.05),snappedf(car.flip,.05),snappedf(car.boost,.01),
			1 if car.boosting else 0,car.rank,snappedf(car.d,.1),car.team,car.model,car.members,snappedf(car.wobble,.05),car.i,snappedf(float(car.nitro),.01),snappedf(float(car.block),.01),snappedf(float(car.stun),.01),snappedf(car.lost,.05),car.cp,snappedf(float(car.get("slip",0.0)),.05)])
	return {"rally":out,"rally_stage":stage,"rally_at":stage_at,"rally_order":finish_order,"rally_repairs":repairs.keys()}.merged(items.state()).merged(traps.state())
func apply_state(s:Dictionary):
	if not s.has("rally"):
		if not cars.is_empty() and game.mode!=10:clear_cars()
		return
	stage=s.get("rally_stage","board");stage_at=float(s.get("rally_at",0.0));finish_order=int(s.get("rally_order",0))
	repairs.clear()
	for pid in s.get("rally_repairs",[]):repairs[pid]=true
	var rows:Array=s.rally
	if rows.size()!=cars.size() or (not cars.is_empty() and str(cars[0].model)!=str(rows[0][21])):
		clear_cars()
		for k in rows.size():cars.append(new_car(k,int(rows[k][20]),str(rows[k][21])))
		ensure_nodes()
		for k in rows.size():
			var r=rows[k];cars[k].pos=Vector3(r[0],r[1],r[2]);cars[k].yaw=float(r[3])
	for k in rows.size():
		var r=rows[k];var car=cars[k]
		car.target=Transform3D(Basis(Vector3.UP,float(r[3])),Vector3(r[0],r[1],r[2]))
		car.normal=Vector3(r[4],r[5],r[6]);car.speed=float(r[7]);car.steer=float(r[8]);car.driver=int(r[9]);car.passenger=int(r[10]);car.standing=int(r[11])==1
		car.dur=int(r[12]);car.flat=int(r[13]);car.repair=float(r[14]);car.flip=float(r[15]);car.boost=float(r[16]);car.boosting=int(r[17])==1
		car.rank=int(r[18]);car.d=float(r[19]);car.members=r[22];car.wobble=float(r[23]);car.i=int(r[24])
		if r.size()>27:car.nitro=float(r[25]);car.block=float(r[26]);car.stun=float(r[27])
		if r.size()>29:car.lost=float(r[28]);car.cp=int(r[29])
		if r.size()>30:car.slip=float(r[30])
	items.apply_state(s);traps.apply_state(s)

# ---------------------------------------------------------------- results
func ranking()->Array:
	## Cars in race order: finished by finish order, then the rest by distance covered.
	var order=range(cars.size())
	order.sort_custom(func(a,b):
		var A=cars[a];var B=cars[b]
		if A.rank>0 and B.rank>0:return A.rank<B.rank
		if A.rank>0 or B.rank>0:return A.rank>0
		return A.d>B.d)
	return order
func race_rank(car)->int:return ranking().find(cars.find(car))+1
func settle()->String:
	var order=ranking()
	for k in order.size():
		var car=cars[order[k]]
		for pid in car.members:
			var p=game.players.get(pid)
			if p:p.score+=Rules.finish_points(k+1,order.size(),game.round_number)
	var reason="%d 辆车冲线 · 按名次计分"%finish_order
	remove_helpers()
	return reason
func hud_text()->String:
	var p=game.local_player()
	if not p or game.mode!=10 or not active:return ""
	if game.training:return "训练营：E 上车 / 下车，WASD 开车，SHIFT 加速"
	var t=team_for(p.pid)
	if t<0 or t>=cars.size():return ""
	var car=cars[t]
	if stage=="board":
		var left=int(ceil(board_time()-(game.elapsed-stage_at)))
		return ("已上车，等其他人  %d 秒" if not car_of(p).is_empty() else "按 E 上你的车（%s）  %d 秒")%([left] if not car_of(p).is_empty() else [Rules.team_name(10,car.team),left])
	if car.rank>0:return "已冲线 · 第 %d 名"%car.rank
	var line_text="第 %d / %d 名  ·  进度 %d%%"%[race_rank(car),cars.size(),int(clampf((car.d-start_d)/(finish_d-start_d),0,1)*100)]
	# (V111: repair prompts are in the centre banner now, ui.refresh_rally)
	if car.d>=finish_d-60 and (car.driver==0 or car.passenger==0):return "两个人都在车上冲线才算"
	return line_text
func state_label(p)->String:
	## Bottom-right: your seat / what to do.
	if game.mode!=10 or not active or p==null:return ""
	var r=role(p);var car=car_of(p);var ci=cars.find(car)
	var tags=[]
	if not car.is_empty():
		if float(car.stun)>game.elapsed:tags.append("被震住了")
		if float(car.nitro)>game.elapsed:tags.append("氮气 %d 秒"%int(ceil(float(car.nitro)-game.elapsed)))
	if r=="driver":return " · ".join(["主驾驶"]+tags)
	var k=items.kind_of(p.pid);var item=items.NAMES.get(k,"")
	if k=="c4" and items.c4_left(p.pid)>=0:item="C4 %.1f 秒 · 左键扔出"%items.c4_left(p.pid)
	var skill=""
	if p.character_id=="maodie" and ci>=0:skill="哈气 %d 秒"%int(ceil(items.barrier_wait(ci))) if items.barrier_wait(ci)>0 else "Q 哈气"   # V114: the cat's skill is 哈气 to players
	elif p.character_id=="naifrog":skill="Q 大笑"
	if r=="passenger":return " · ".join(["副驾驶"]+([item] if item!="" else [])+tags+["W 探身"])
	if r=="standing":return " · ".join(([item+" · 左键"] if item!="" and k!="c4" else ([item] if item!="" else []))+([skill] if skill!="" else [])+tags+["S 坐下"])
	return "步行 · E 上车"

# ---------------------------------------------------------------- bots
func bot(p):
	## Bots board their car, drive the centre line (boost on straights, back off when stuck) and help repair.
	if not active or cars.is_empty():return
	var t=team_for(p.pid)
	if t<0:p.wish=Vector2.ZERO;return
	var car=cars[t]
	var mine=car_of(p)
	if mine.is_empty():
		var needs_fix=(car.dur<=0 or car.flat>=0) and Vector3(car.vel.x,0,car.vel.z).length()<1.0 and stage=="race"
		var goal=(wheel_point(car,car.flat) if car.flat>=0 else car.pos)
		var to=goal-p.position;to.y=0
		if needs_fix and to.length()<(3.0 if car.flat>=0 else 6.0):
			p.wish=Vector2.ZERO;p.yaw=atan2(-to.x,-to.z);p.look_yaw=p.yaw;p.look_ready=true;repairs[p.pid]=true;return
		repairs.erase(p.pid)
		# V109: a bot that can't get back to its car (a fence, a slope) for 4 s hops back beside it
		if to.length()>8.0 and stage=="race":
			if not p.has_meta("far_since"):p.set_meta("far_since",game.elapsed)
			elif game.elapsed-float(p.get_meta("far_since"))>4.0:
				var side=Vector3(cos(car.yaw),0,-sin(car.yaw))*(3.6 if car.passenger==0 else -3.6)
				p.position=car.pos+side+Vector3.UP*.6;p.velocity=Vector3.ZERO;p.remove_meta("far_since")
		elif p.has_meta("far_since"):p.remove_meta("far_since")
		if not needs_fix and to.length()<BOARD_REACH-1 and (stage!="board" or game.elapsed-stage_at>1.0+absi(p.pid)%3):
			interact(p);return
		if to.length()>.8:p.yaw=atan2(-to.x,-to.z);p.wish=Vector2(0,-1)
		else:p.wish=Vector2.ZERO
		return
	# In the car: get out to repair once stopped.
	if (car.dur<=0 or car.flat>=0) and stage=="race":
		p.wish=Vector2(0,1) if car.driver==p.pid and car.speed>.5 else Vector2.ZERO;p.sprint=false
		if absf(car.speed)<EXIT_SPEED:interact(p)
		return
	if car.driver!=p.pid:
		passenger_bot(p,car);return
	if stage!="race" or car.rank>0:p.wish=Vector2.ZERO;p.sprint=false;return
	# Pure pursuit on the centre line.
	var look=18.0+absf(car.speed)*.55
	var ti=index_at(car.d+look);var target=line[ti]
	var lane=lane_x([2,3,1,4,0,5][car.team%6]);var h=heading(ti);var side=Vector3(-h.z,0,h.x)
	var turn=absf(angle_difference(yaw_of(heading(car.i)),yaw_of(heading(index_at(car.d+50)))))
	if turn>.5:lane*=.35   # V110: in a hairpin keep to the middle lanes (the outer ones run onto the banks)
	lane=dodge(car,lane)   # V111: round mounds, oil and roadblocks in the way
	# pass a car close ahead on whichever side is freer
	var f=forward(car.yaw)
	for o in cars:
		if o==car:continue
		var rel=o.pos-car.pos;var ahead=rel.dot(f);var across=rel.dot(Vector3(-f.z,0,f.x))
		if ahead>0 and ahead<16 and absf(across)<5.0:lane=clampf(lane+(-6.2 if across>0 else 6.2),-(half_w-3.5),half_w-3.5);break
	target+=side*lane
	var to=target-car.pos;to.y=0
	var want=yaw_of(to.normalized());var diff=angle_difference(car.yaw,want)
	var steer=clampf(-diff*2.2,-1,1)
	# Slow for sharp bends ahead.
	var far=heading(index_at(car.d+look+40));var bend=absf(angle_difference(yaw_of(heading(car.i)),yaw_of(far)))
	var throttle=1.0
	if bend>.9 and absf(car.speed)>22:throttle=-1.0
	elif bend>.6 and absf(car.speed)>28:throttle=0.0
	var boost=bend<.25 and car.boost>.35 and car.ai<0
	# Save the gauge for the broken road, then boost all the way to the edge.
	var to_gap=gap_from-car.d
	if to_gap>0 and to_gap<560:
		boost=to_gap<170
		if to_gap<170:throttle=1.0;steer=clampf(-diff*3.0,-1,1)
	if car.stall>1.5:car.reverse_until=game.elapsed+1.2;car.stall=0.0;car.stuck_tries=int(car.get("stuck_tries",0))+1
	# V110: progress watchdog - a bot car that hasn't gained 10 m along the course in 9 s (wedged on a bank,
	# rocking against a wall) goes back onto the road centre here. Reversing no longer counts as progress.
	if car.d>float(car.get("best_d",-1e9))+10.0 or int(car.get("flat",-1))>=0:car.best_d=car.d;car.best_at=game.elapsed
	elif game.elapsed-float(car.get("best_at",game.elapsed))>9.0:put_back(car);car.best_d=car.d;car.best_at=game.elapsed;car.stuck_tries=0
	if int(car.get("stuck_tries",0))>=3:put_back(car);car.stuck_tries=0;car.best_at=game.elapsed   # still stuck after three reverses
	if game.elapsed<car.reverse_until:throttle=-1.0;steer=-steer
	p.wish=Vector2(steer,-throttle);p.sprint=boost
func passenger_bot(p,car):
	## V109: a bot passenger stands up when it has something to use or an enemy is near, aims at the nearest enemy car
	## (leading it a little) and throws / fires; drinks the tea on a straight; arms a C4 and throws it soon after;
	## 奶蛙 laughs at close enemies (about 3 s), 耄耋 raises the barrier when an enemy car is alongside.
	p.wish=Vector2.ZERO
	if stage!="race" or car.rank>0 or p.laugh_left>0:return
	var ci=cars.find(car);var k=items.kind_of(p.pid)
	var target=null;var best=70.0
	for o in cars:
		if o==car or o.team==car.team or not is_instance_valid(o.node):continue
		var d=o.pos.distance_to(car.pos)
		if d<best:best=d;target=o
	var want_up=k!="" or (target!=null and best<16.0)
	if want_up!=car.standing:
		car.standing=want_up;p.crouching=not want_up;p.apply_body()
		if not want_up:return
	if not car.standing:return
	if k=="tea":
		if absf(car.steer)<.3:p.action_cd=0;items.use(p)
		return
	if target!=null:
		var eye=p.position+Vector3.UP*p.eye_height()
		var lead=target.pos+target.vel*clampf(best/50.0,0,.8)+Vector3.UP*1.6
		var to=lead-eye;p.yaw=atan2(-to.x,-to.z);p.pitch=clampf(atan2(to.y,Vector2(to.x,to.z).length())+(.0 if k in ["pistol","bazooka"] else clampf(best/220.0,0,.25)),-1.0,1.0);p.look_yaw=p.yaw
		if k=="c4":
			if items.c4_left(p.pid)<0:p.action_cd=0;items.use(p)
			elif best<26.0 or items.c4_left(p.pid)<2.2:p.action_cd=0;items.use(p)
			return
		if k!="" and best<(60.0 if k in ["pistol","bazooka"] else 34.0) and game.rng.randf()<.35:items.use(p);return
		if k=="" and best<15.0:
			if p.character_id=="naifrog" and p.laugh_cooldown<=0:
				if game.laughter.start(p):get_tree().create_timer(3.0).timeout.connect(func():if is_instance_valid(p) and p.laugh_source:game.laughter.cancel(p))
			elif p.character_id=="maodie" and best<11.0:items.cast_barrier(p)
	elif k=="c4" and items.c4_left(p.pid)>=0 and items.c4_left(p.pid)<2.2:
		p.pitch=.3;p.yaw=car.yaw+PI;p.action_cd=0;items.use(p)   # nobody near: lob it out behind
