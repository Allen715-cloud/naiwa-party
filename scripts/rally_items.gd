extends Node3D
## V109 车车爆 items (owned by rally_mode.gd as rally.items). The user's spec (2026-11-08):
## - Item boxes on the track. The car body touching one gives the passenger a random item (equal odds, not by
##   rank); one held at a time, a new one replaces it. Only a passenger standing out of the sunroof uses items (left
##   button). Every item flies, works on cars only (never players) and can hit your own car.
## - 手枪 10 hidden shots: body -1, wheel -2. 冰红茶: 8 s nitro (SHIFT boost doubled, the gauge doesn't drain).
##   篮球 / 石头 thrown: -1, no boost for 0.5 s, the car's view shakes. 匕首 thrown: a wheel -10 (bursts it), body -1.
##   火箭筒 one rocket: blast 5 ice tiles across -> durability 0. C4: click arms it (5 s, beeping), click throws it;
##   blast 5 tiles across -> durability 0 (still in hand: your own car). 震爆弹 thrown: 3 tiles across, the cars in
##   it stop dead for 2.5 s and nobody in them can act; no damage.
## - 耄耋 (standing passenger, Q): a wind barrier one ice tile out from the car's edge for 5 s, 15 s cooldown after it
##   ends. Enemy cars coming closer meet resistance, those already inside are shoved aside when it goes up, and it
##   stops every enemy flying item (a blocked rocket bursts at the barrier; the barrier car takes nothing).
## The host simulates boxes, projectiles and the barrier; peers draw them from the snapshot.
const KINDS=["pistol","tea","basketball","rock","dagger","bazooka","c4","flash"]
const NAMES={"pistol":"手枪","tea":"冰红茶","basketball":"篮球","rock":"石头","dagger":"匕首","bazooka":"火箭筒","c4":"C4 炸药","flash":"震爆弹"}
const HOLD={"basketball":"rball","flash":"flash"}   # the hold kinds the dark mode's hands know (dark_mode.gd / cat_feedback.gd)
const TILE=3.6
const BLAST_R=TILE*2.5     # 5 tiles across
const FLASH_R=TILE*1.5     # 3 tiles across
const NITRO_TIME=8.0
const BLOCK_TIME=.5
const STUN_TIME=2.5
const C4_TIME=5.0
const BOX_RESPAWN=6.0
const BOX_GAP=380.0        # V111: a box row every 380 along the course (computed per map, see map_changed)
const BOX_PER_ROW=4        # V111 (the user): four boxes a row, in random lanes
const BARRIER_TIME=5.0
const BARRIER_CD=15.0
const CAR_HALF=Vector3(2.6,4.2,5.4)   # a car's box for hits (x half width, y height, z half length)
const THROW={"basketball":[46.0,7.0,26.0],"rock":[48.0,6.0,26.0],"dagger":[58.0,3.0,18.0],"flash":[44.0,8.0,26.0],"c4":[32.0,8.0,26.0],"bazooka":[72.0,0.0,0.0]}   # speed, lift, gravity
var r
var game
var held:={}        # pid -> {"k": kind, "a": ammo left, "arm": when the C4 was armed (-1)}
var boxes:=[]       # [{"row": row index, "lane": lane, "p": Vector3, "back": when it reappears (0 = there)}]
var row_ds:=[]      # V111: course distance of each box row
var proj:=[]        # [{"id","k","p","v","g","o": owner pid,"c": owner car index,"t": age,"arm": C4 armed at,"rest": lying still}]
var next_id:=0
var barrier:={}     # car index -> active until
var barrier_cd:={}  # car index -> ready again at
var box_nodes:=[]
var proj_nodes:={}
var barrier_nodes:={}
var jolts:=0
var hits_log:=[]    # tests: [kind, target car index, what] for each hit

func setup(rally):
	r=rally;game=rally.game
func map_changed():
	clear_nodes();boxes.clear();row_ds.clear()
	if not r.active:return
	# V111: rows every BOX_GAP from the start to the finish, none on the broken road's run-up / landing
	var d=r.start_d+180.0
	while d<r.finish_d-150.0:
		if not (d>r.gap_from-260.0 and d<r.gap_from+120.0):row_ds.append(d)
		d+=BOX_GAP
	for ri in row_ds.size():
		for k in BOX_PER_ROW:boxes.append({"row":ri,"lane":k,"p":Vector3.ZERO,"back":0.0})
	for b in boxes:place(b)
func reset():
	held.clear();proj.clear();barrier.clear();barrier_cd.clear();hits_log.clear()
	for b in boxes:b.back=0.0
	if game.is_host():
		# V111: each row's four boxes in four different random lanes, new every round
		for ri in row_ds.size():
			var lanes=range(r.lanes.size());lanes.shuffle()
			var k=0
			for b in boxes:
				if int(b.row)==ri:b.lane=lanes[k];k+=1;place(b)
func place(b):
	var i=r.index_at(float(row_ds[int(b.row)]));var h=r.heading(i);var side=Vector3(-h.z,0,h.x)
	b.p=r.line[i]+side*r.lane_x(int(b.lane))+Vector3.UP*1.7
func relane(b):
	## A box coming back takes a random lane its row-mates aren't in.
	var free=[]
	for k in r.lanes.size():
		if not boxes.any(func(o):return o!=b and int(o.row)==int(b.row) and int(o.lane)==k):free.append(k)
	if not free.is_empty():b.lane=free[game.rng.randi_range(0,free.size()-1)];place(b)
func clear_nodes():
	for n in box_nodes:
		if is_instance_valid(n):n.queue_free()
	box_nodes.clear()
	for k in proj_nodes:
		if is_instance_valid(proj_nodes[k]):proj_nodes[k].queue_free()
	proj_nodes.clear()
	for k in barrier_nodes:
		if is_instance_valid(barrier_nodes[k]):barrier_nodes[k].queue_free()
	barrier_nodes.clear()

# ---------------------------------------------------------------- queries
func kind_of(pid:int)->String:return str(held[pid].k) if held.has(pid) else ""
func hand_kind(pid:int)->String:
	## What the standing passenger shows in hand (dark-mode hold kinds); "" when sitting or empty-handed.
	var p=game.players.get(pid)
	if p==null or r.role(p)!="standing" or not held.has(pid):return ""
	var k=kind_of(pid);return HOLD.get(k,k)
func barrier_on(ci:int)->bool:return float(barrier.get(ci,0.0))>game.elapsed
func barrier_wait(ci:int)->float:return maxf(0.0,float(barrier_cd.get(ci,0.0))-game.elapsed)
func c4_left(pid:int)->float:
	if not held.has(pid) or held[pid].k!="c4" or float(held[pid].arm)<0:return -1.0
	return maxf(0.0,C4_TIME-(game.elapsed-float(held[pid].arm)))

# ---------------------------------------------------------------- host
func give(car):
	if car.passenger==0 or not game.players.has(car.passenger):return
	var k=KINDS[game.rng.randi_range(0,KINDS.size()-1)]
	held[car.passenger]={"k":k,"a":{"pistol":10,"bazooka":1}.get(k,1),"arm":-1.0}
	game.effect.rpc("rl_box",car.pos+Vector3.UP*3,car.pos,car.passenger)
	game._broadcast_snapshot(true)
func use(p)->bool:
	## Left button from a standing passenger: the item in hand.
	var car=r.car_of(p);var ci=r.cars.find(car)
	if car.is_empty() or not held.has(p.pid) or p.action_cd>0:return false
	var it=held[p.pid];var k=str(it.k)
	var eye=p.position+Vector3.UP*p.eye_height();var aim=Vector3(0,sin(p.pitch),-cos(p.pitch)).rotated(Vector3.UP,p.yaw).normalized()
	var from=eye+aim*1.2
	match k:
		"pistol":
			p.action_cd=.28;shoot(p,ci,from,aim);it.a=int(it.a)-1
			if int(it.a)<=0:held.erase(p.pid)
		"tea":
			car.nitro=game.elapsed+NITRO_TIME;held.erase(p.pid)
			game.effect.rpc("rl_nitro",eye,eye,p.pid)
		"c4":
			if float(it.arm)<0:it.arm=game.elapsed;game.effect.rpc("rl_c4_arm",eye,eye,p.pid)
			else:launch(p,ci,"c4",from,aim,float(it.arm));held.erase(p.pid)
			p.action_cd=.3
		"bazooka":
			launch(p,ci,"bazooka",from,aim,-1.0);held.erase(p.pid);p.action_cd=.5
		_:
			launch(p,ci,k,from,aim,-1.0);held.erase(p.pid);p.action_cd=.4
	game._broadcast_snapshot(true)
	return true
func launch(p,ci:int,k:String,from:Vector3,aim:Vector3,armed:float):
	var spec=THROW[k];var v=aim*float(spec[0])+Vector3.UP*float(spec[1])
	if ci>=0:v+=r.cars[ci].vel   # thrown from a moving car
	next_id+=1
	proj.append({"id":next_id,"k":k,"p":from,"v":v,"g":float(spec[2]),"o":p.pid,"c":ci,"t":0.0,"arm":armed,"rest":false})
	game.effect.rpc("rl_rocket" if k=="bazooka" else "rl_throw",from,from+v,p.pid)
func shoot(p,ci:int,from:Vector3,aim:Vector3):
	## A pistol shot: a bullet straight out to 140 (barriers, cars, the ground); the tracer shows where it went.
	var end=from+aim*140.0;var steps=70;var hit_at=end
	for s in steps:
		var a=from.lerp(end,float(s)/steps);var b=from.lerp(end,float(s+1)/steps)
		var blocker=barrier_hit(b,ci)
		if blocker>=0:hit_at=b;game.effect.rpc("rl_blocked",b,b,blocker);break
		var c=car_at(b,ci,s<3)
		if c>=0:hit_at=b;hit_car("pistol",c,b,from,end);break
		var w=game._ray(a,b,[])
		if not w.is_empty():hit_at=w.position;break
	game.effect.rpc("dk_gun",from,hit_at,p.pid)
func car_at(pt:Vector3,own:int,skip_own:bool)->int:
	## Which car (index) this point is inside, or -1. Your own car only after the item has left it.
	for ci in r.cars.size():
		if skip_own and ci==own:continue
		var car=r.cars[ci]
		if not is_instance_valid(car.node):continue
		var l=car.node.global_transform.affine_inverse()*pt
		if absf(l.x)<CAR_HALF.x and l.y>-.2 and l.y<CAR_HALF.y and absf(l.z)<CAR_HALF.z:return ci
	return -1
func barrier_hit(pt:Vector3,own:int)->int:
	## An enemy barrier this point is inside (its car index), or -1.
	var team=r.cars[own].team if own>=0 and own<r.cars.size() else -1
	for ci in r.cars.size():
		if not barrier_on(ci) or r.cars[ci].team==team:continue
		var car=r.cars[ci];var l=car.node.global_transform.affine_inverse()*pt
		if absf(l.x)<CAR_HALF.x+TILE and l.y>-1.0 and l.y<CAR_HALF.y+TILE and absf(l.z)<CAR_HALF.z+TILE:return ci
	return -1
func wheel_near(car,a:Vector3,b:Vector3)->int:
	## A wheel the shot's line (a -> b) passes through (within a wheel's radius of its hub), or -1.
	var best=-1;var bd=1.15
	for k in 4:
		var c=r.wheel_point(car,k);var d=c.distance_to(Geometry3D.get_closest_point_to_segment(c,a,b))
		if d<bd:bd=d;best=k
	return best
func hit_car(k:String,ci:int,pt:Vector3,a:=Vector3.ZERO,b:=Vector3.ZERO):
	var car=r.cars[ci];var w=wheel_near(car,a,b) if a!=b else -1
	match k:
		"pistol":r.damage(car,2 if w>=0 else 1,w);hits_log.append([k,ci,"wheel" if w>=0 else "body"])
		"dagger":r.damage(car,10 if w>=0 else 1,w);hits_log.append([k,ci,"wheel" if w>=0 else "body"])
		"basketball","rock":
			r.damage(car,1);car.block=game.elapsed+BLOCK_TIME;car.boosting=false;hits_log.append([k,ci,"body"])
			game.effect.rpc("rl_jolt",pt,pt,ci)
	game.effect.rpc("rl_hit",pt,pt,ci)
func explode(k:String,at:Vector3,owner_car:int):
	## Rocket / C4: every car in the blast to durability 0. Flashbang: they stop dead for 2.5 s. An enemy barrier
	## shields its car.
	var radius=FLASH_R if k=="flash" else BLAST_R;var team=r.cars[owner_car].team if owner_car>=0 and owner_car<r.cars.size() else -1
	for ci in r.cars.size():
		var car=r.cars[ci]
		if barrier_on(ci) and car.team!=team:continue
		var l=car.node.global_transform.affine_inverse()*at
		var near=Vector3(clampf(l.x,-CAR_HALF.x,CAR_HALF.x),clampf(l.y,0,CAR_HALF.y),clampf(l.z,-CAR_HALF.z,CAR_HALF.z))
		if l.distance_to(near)>radius:continue
		if k=="flash":car.stun=game.elapsed+STUN_TIME;car.speed=0.0;car.vel=Vector3(0,car.vel.y,0)
		else:
			car.dur=0;car.flat=-1;car.repair=0.0;car.speed*=.2
			car.vel+=(car.pos-at).normalized()*8.0+Vector3.UP*6.0
		hits_log.append([k,ci,"blast"])
	game.effect.rpc("rl_flash" if k=="flash" else ("rl_c4_boom" if k=="c4" else "rl_blast"),at,at,owner_car)
	game._broadcast_snapshot(true)
func tick(dt:float):
	if not r.active or r.cars.is_empty():return
	# boxes: a car body through one
	for b in boxes:
		if float(b.back)>0:
			if game.elapsed>=float(b.back):b.back=0.0;relane(b)
			continue
		for car in r.cars:
			if car.rank>0 or not is_instance_valid(car.node):continue
			var l=car.node.global_transform.affine_inverse()*b.p
			if absf(l.x)<CAR_HALF.x+.9 and absf(l.z)<CAR_HALF.z+.9 and l.y>-1.5 and l.y<CAR_HALF.y+1.0:
				b.back=game.elapsed+BOX_RESPAWN;give(car);break
	# a C4 held too long goes off in the hand
	for pid in held.keys():
		var it=held[pid]
		if it.k=="c4" and float(it.arm)>=0 and game.elapsed-float(it.arm)>=C4_TIME:
			var p=game.players.get(pid);held.erase(pid)
			if p:explode("c4",p.position+Vector3.UP*1.5,r.cars.find(r.car_of(p)))
	# flying things
	for i in range(proj.size()-1,-1,-1):
		var q=proj[i];q.t=float(q.t)+dt
		if q.k=="c4" and game.elapsed-float(q.arm)>=C4_TIME:proj.remove_at(i);explode("c4",q.p,int(q.c));continue
		if q.rest:continue
		if q.k=="bazooka" and float(q.t)>3.0:proj.remove_at(i);explode("bazooka",q.p,int(q.c));continue
		if float(q.t)>8.0:proj.remove_at(i);continue
		q.v=Vector3(q.v)+Vector3.DOWN*float(q.g)*dt
		var a:Vector3=q.p;var b:Vector3=a+Vector3(q.v)*dt;var done=false
		var blocker=barrier_hit(b,int(q.c))
		if blocker>=0:
			proj.remove_at(i)
			if q.k=="bazooka":
				# bursts against the barrier: the barrier car is shielded, anything else near isn't
				explode("bazooka",b,int(q.c))
			else:game.effect.rpc("rl_blocked",b,b,blocker)
			continue
		var ci=car_at(b,int(q.c),float(q.t)<.3)
		if ci>=0:
			if q.k in ["bazooka","flash"]:proj.remove_at(i);explode(q.k,b,int(q.c));continue
			if q.k=="c4":q.v=Vector3(q.v)*-.15;q.p=a;continue
			proj.remove_at(i);hit_car(q.k,ci,b,a-Vector3(q.v).normalized()*2.0,b+Vector3(q.v).normalized()*3.0);continue
		var w=game._ray(a,b,[])
		if not w.is_empty():
			if q.k in ["bazooka","flash"]:proj.remove_at(i);explode(q.k,w.position,int(q.c));continue
			if q.k=="c4":
				# lands and lies there (bounces once off walls)
				var n:Vector3=w.normal
				if n.y>.6:q.p=w.position+n*.2;q.v=Vector3.ZERO;q.rest=true
				else:q.v=Vector3(q.v).bounce(n)*.3;q.p=w.position+n*.3
				continue
			proj.remove_at(i);game.effect.rpc("rl_miss",w.position,w.position,0);continue
		q.p=b
	barrier_tick(dt)
func barrier_tick(dt:float):
	## Enemy cars near a barrier car are held off: pushed out of the ring one tile from its edge.
	for ci in r.cars.size():
		if not barrier_on(ci):continue
		var bc=r.cars[ci];var inv=bc.node.global_transform.affine_inverse()
		for oi in r.cars.size():
			var oc=r.cars[oi]
			if oi==ci or oc.team==bc.team:continue
			var l=inv*oc.pos
			var gap_x=absf(l.x)-(CAR_HALF.x*2+TILE);var gap_z=absf(l.z)-(CAR_HALF.z*2+TILE)
			if gap_x>=0 or gap_z>=0 or absf(l.y)>6:continue
			# push along the shallower way out, harder the deeper in
			var out_dir:Vector3
			if -gap_x<-gap_z:out_dir=bc.node.global_basis.x*signf(l.x if absf(l.x)>.01 else 1.0)
			else:out_dir=bc.node.global_basis.z*signf(l.z if absf(l.z)>.01 else 1.0)
			out_dir.y=0;out_dir=out_dir.normalized()
			var depth=minf(-gap_x,-gap_z)
			var toward=Vector3(oc.vel.x,0,oc.vel.z).dot(-out_dir)
			if toward>0:oc.vel+=out_dir*toward*minf(1.0,dt*9.0)   # resistance: closing speed bleeds off
			oc.vel+=out_dir*depth*dt*14.0;oc.speed*=1.0-minf(.6,dt*1.5)
func cast_barrier(p)->bool:
	var car=r.car_of(p);var ci=r.cars.find(car)
	if car.is_empty() or barrier_on(ci) or barrier_wait(ci)>0:return false
	barrier[ci]=game.elapsed+BARRIER_TIME;barrier_cd[ci]=game.elapsed+BARRIER_TIME+BARRIER_CD
	# enemies already inside get shoved aside at once
	var inv=car.node.global_transform.affine_inverse()
	for oi in r.cars.size():
		var oc=r.cars[oi]
		if oi==ci or oc.team==car.team:continue
		var l=inv*oc.pos
		if absf(l.x)<CAR_HALF.x*2+TILE and absf(l.z)<CAR_HALF.z*2+TILE and absf(l.y)<6:
			var side=car.node.global_basis.x*(1.0 if l.x>=0 else -1.0);side.y=0
			oc.vel+=side.normalized()*34.0+Vector3.UP*4.0;oc.speed*=.6
			hits_log.append(["barrier",oi,"shove"])
	game.effect.rpc("rl_barrier",car.pos,car.pos,p.pid)
	game._broadcast_snapshot(true)
	return true

# ---------------------------------------------------------------- sync
func state()->Dictionary:
	var h={};var pr=[];var bx=[];var ba={};var cd={}
	for pid in held:h[pid]=[held[pid].k,snappedf(float(held[pid].arm),.01)]
	for q in proj:pr.append([q.id,q.k,snappedf(q.p.x,.01),snappedf(q.p.y,.01),snappedf(q.p.z,.01),snappedf(q.v.x,.1),snappedf(q.v.y,.1),snappedf(q.v.z,.1),snappedf(float(q.arm),.01),1 if q.rest else 0])
	for b in boxes:bx.append([snappedf(float(b.back),.1),int(b.lane)])
	for ci in barrier:ba[ci]=snappedf(float(barrier[ci]),.01)
	for ci in barrier_cd:cd[ci]=snappedf(float(barrier_cd[ci]),.01)
	return {"ri_held":h,"ri_proj":pr,"ri_boxes":bx,"ri_barrier":ba,"ri_cd":cd}
func apply_state(s:Dictionary):
	held.clear()
	var h:Dictionary=s.get("ri_held",{})
	for pid in h:held[int(pid)]={"k":str(h[pid][0]),"a":1,"arm":float(h[pid][1])}
	var bx:Array=s.get("ri_boxes",[])
	for i in mini(bx.size(),boxes.size()):
		var row=bx[i]
		if row is Array:
			boxes[i].back=float(row[0])
			if int(row[1])!=int(boxes[i].lane):boxes[i].lane=int(row[1]);place(boxes[i])
		else:boxes[i].back=float(row)
	barrier.clear();barrier_cd.clear()
	var ba:Dictionary=s.get("ri_barrier",{})
	for ci in ba:barrier[int(ci)]=float(ba[ci])
	var cd:Dictionary=s.get("ri_cd",{})
	for ci in cd:barrier_cd[int(ci)]=float(cd[ci])
	# projectiles: keep the ones we draw, take the host's latest place and speed
	var seen={}
	var old={}
	for q in proj:old[int(q.id)]=q
	proj.clear()
	for row in s.get("ri_proj",[]):
		var id=int(row[0]);seen[id]=true
		var q=old.get(id,{"id":id,"k":str(row[1]),"t":0.0,"g":float(THROW.get(str(row[1]),[0,0,0])[2]),"o":0,"c":-1})
		q.p=Vector3(row[2],row[3],row[4]);q.v=Vector3(row[5],row[6],row[7]);q.arm=float(row[8]);q.rest=int(row[9])==1
		proj.append(q)

# ---------------------------------------------------------------- everyone: visuals
var box_mat:StandardMaterial3D
var stripe_mat:StandardMaterial3D
var wind_mat:StandardMaterial3D
func materials():
	if box_mat:return
	box_mat=StandardMaterial3D.new();box_mat.albedo_color=Color(1,.78,.2);box_mat.emission_enabled=true;box_mat.emission=Color(1,.62,.1);box_mat.emission_energy_multiplier=.9;box_mat.roughness=.4
	stripe_mat=StandardMaterial3D.new();stripe_mat.albedo_color=Color(.12,.1,.14);stripe_mat.roughness=.6
	wind_mat=StandardMaterial3D.new();wind_mat.albedo_color=Color(.85,.95,1,.18);wind_mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	wind_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;wind_mat.cull_mode=BaseMaterial3D.CULL_DISABLED
func box_node()->Node3D:
	## An item crate: a glowing yellow cube with dark corner bands.
	materials()
	var n=Node3D.new();var m=MeshInstance3D.new();var bm=BoxMesh.new();bm.size=Vector3(2.2,2.2,2.2);m.mesh=bm;m.material_override=box_mat;n.add_child(m)
	for axis in 3:
		for s in [-1.0,1.0]:
			var band=MeshInstance3D.new();var b=BoxMesh.new()
			var size=Vector3(2.3,2.3,2.3);size[axis]=.28;b.size=size;band.mesh=b;band.material_override=stripe_mat
			var pos=Vector3.ZERO;pos[axis]=s*.78;band.position=pos;band.scale=Vector3(.999,.999,.999);n.add_child(band)
	# V111: a question mark on every face
	for f in [[Vector3.BACK,Vector3(0,0,0)],[Vector3.FORWARD,Vector3(0,PI,0)],[Vector3.RIGHT,Vector3(0,PI/2,0)],[Vector3.LEFT,Vector3(0,-PI/2,0)],[Vector3.UP,Vector3(-PI/2,0,0)],[Vector3.DOWN,Vector3(PI/2,0,0)]]:   # (a Label3D faces +Z)
		var q=Label3D.new();q.text="?";q.font_size=150;q.pixel_size=.0085;q.outline_size=22;q.modulate=Color(.18,.1,.04);q.outline_modulate=Color(1,.95,.75)
		q.double_sided=false;q.position=f[0]*1.115;q.rotation=f[1];q.no_depth_test=false;q.shaded=false;n.add_child(q)
	var light=OmniLight3D.new();light.light_color=Color(1,.75,.3);light.light_energy=.8;light.omni_range=6;n.add_child(light)
	return n
func proj_node(k:String)->Node3D:
	var n=Node3D.new()
	match k:
		"bazooka":
			var m=MeshInstance3D.new();var c=CylinderMesh.new();c.top_radius=.05;c.bottom_radius=.18;c.height=.9;m.mesh=c;m.rotation.x=-PI/2
			var mat=StandardMaterial3D.new();mat.albedo_color=Color(.35,.4,.3);m.material_override=mat;n.add_child(m)
			var g=MeshInstance3D.new();var s=SphereMesh.new();s.radius=.18;s.height=.36;g.mesh=s;g.material_override=game.vfx.glow(Color(1,.7,.3),6);g.position.z=.5;n.add_child(g)
		_:
			var item=game.party.dark.model(HOLD.get(k,k));n.add_child(item)
			if k in ["basketball","rock","flash"]:item.scale=Vector3.ONE*2.2
			else:item.scale=Vector3.ONE*1.8
	return n
func _process(dt:float):
	if game==null or not r.active or game.mode!=10 or not is_instance_valid(game.room):
		if not box_nodes.is_empty() or not proj_nodes.is_empty():clear_nodes()
		return
	var on=game.phase in ["playing","loading","results"]
	while box_nodes.size()<boxes.size():
		var n=box_node();game.room.add_child(n);box_nodes.append(n)
	for i in boxes.size():
		var n:Node3D=box_nodes[i];n.visible=on and float(boxes[i].back)<=0
		n.global_position=boxes[i].p+Vector3.UP*sin(game.elapsed*2.0+i)*.25;n.rotation=Vector3(.35,game.elapsed*1.3+i,.2)
	# flying items: peers move them on between snapshots
	var host=game.is_host();var seen={}
	for q in proj:
		var id=int(q.id);seen[id]=true
		if not proj_nodes.has(id) or not is_instance_valid(proj_nodes[id]):proj_nodes[id]=proj_node(str(q.k));game.room.add_child(proj_nodes[id])
		var node:Node3D=proj_nodes[id]
		if not host and not q.rest:q.v=Vector3(q.v)+Vector3.DOWN*float(q.g)*dt;q.p=Vector3(q.p)+Vector3(q.v)*dt
		node.global_position=q.p
		var v:Vector3=q.v
		if v.length()>1.0:node.look_at(node.global_position+v,Vector3.UP if absf(v.normalized().y)<.95 else Vector3.RIGHT)
		if q.k in ["basketball","rock","dagger","flash","c4"] and not q.rest:node.rotate_object_local(Vector3.RIGHT,game.elapsed*14.0)
		if q.k=="bazooka":game.vfx.ball(q.p,.12,Color(.6,.58,.55,.3),.6,1.6)
		if q.k=="c4":
			var led=node.find_child("C4Led",true,false);var left=C4_TIME-(game.elapsed-float(q.arm));var interval=clampf(left/C4_TIME,0,1)*.9+.1
			if led:led.visible=fmod(game.elapsed,interval)<interval*.5
	for id in proj_nodes.keys():
		if not seen.has(id):
			if is_instance_valid(proj_nodes[id]):proj_nodes[id].queue_free()
			proj_nodes.erase(id)
	# armed C4s beep (in hand or thrown), faster as they run down
	for pid in held:
		if held[pid].k=="c4" and float(held[pid].arm)>=0 and game.players.has(pid):beep("h%d"%pid,float(held[pid].arm),game.players[pid].position+Vector3.UP*2)
	for q in proj:
		if q.k=="c4":beep("p%d"%int(q.id),float(q.arm),q.p)
	# barriers: a faint ring of wind round the car
	for ci in r.cars.size():
		var on_b=barrier_on(ci) and is_instance_valid(r.cars[ci].node)
		if on_b and (not barrier_nodes.has(ci) or not is_instance_valid(barrier_nodes[ci])):barrier_nodes[ci]=wind_node();r.cars[ci].node.add_child(barrier_nodes[ci])
		if barrier_nodes.has(ci) and is_instance_valid(barrier_nodes[ci]):
			var w:Node3D=barrier_nodes[ci];w.visible=on_b
			if on_b:
				var fade=clampf((float(barrier[ci])-game.elapsed)/.5,0,1)
				for k in w.get_child_count():
					var ring:Node3D=w.get_child(k);ring.rotation.y=game.elapsed*(2.2+k*.7)*(1 if k%2==0 else -1);ring.scale=Vector3.ONE*(1.0+.04*sin(game.elapsed*6+k))
				w.set_meta("fade",fade)
var beeps:={}
func beep(key:String,armed:float,at:Vector3):
	var left=C4_TIME-(game.elapsed-armed);var interval=clampf(left/C4_TIME,0,1)*.8+.12
	if game.elapsed>=float(beeps.get(key,0.0)):beeps[key]=game.elapsed+interval;game.party.dark.play("dk_c4_beep",at,false,-4.0,50.0)
func wind_node()->Node3D:
	## Four thin translucent rings at different heights, spinning: the wind wrapped round the car.
	materials()
	var n=Node3D.new()
	for k in 4:
		var ring=MeshInstance3D.new();var t=TorusMesh.new();t.inner_radius=8.75+k*.2;t.outer_radius=9.0+k*.2;t.rings=48;t.ring_segments=4;ring.mesh=t
		ring.material_override=wind_mat;ring.position.y=.8+k*1.0;ring.scale=Vector3(1,1,1)
		var holder=Node3D.new();holder.add_child(ring);holder.scale=Vector3(.69,1,1.0)   # an oval: a tile out from the sides and the ends
		n.add_child(holder)
		for s in 6:
			var streak=MeshInstance3D.new();var b=BoxMesh.new();b.size=Vector3(.06,.06,2.6);streak.mesh=b;streak.material_override=wind_mat
			var a=TAU*s/6.0+k;streak.position=Vector3(cos(a)*8.9,.8+k*1.0+.15,sin(a)*7.75);streak.rotation.y=-a;holder.add_child(streak)
	return n
func effect(kind:String,from:Vector3,to:Vector3,id:int):
	if kind in ["rl_rockfall","rl_thud","rl_rock_hit","rl_mound","rl_oil","rl_block"]:r.traps.effect(kind,from,to,id);return   # V110 / V111 hazards
	var dark=game.party.dark;var me=game.local_id();var lp=game.local_player()
	var mine=lp!=null and not r.car_of(lp).is_empty() and r.cars.find(r.car_of(lp))==id
	var near=func(strength:float,radius:float):
		if game.camera.global_position.distance_to(from)<radius:game.camera_shake=maxf(game.camera_shake,strength)
	match kind:
		"rl_box":dark.play("dk_pickup",from,false,-4.0,30.0);game.vfx.sparks(from,Vector3.UP,18,Color(1,.8,.3),5.0)
		"rl_nitro":dark.play("dk_gulp",from,false,-4.0,25.0);game.vfx.sparks(from,Vector3.UP,14,Color(.5,.85,1),3.0)
		"rl_c4_arm":dark.play("dk_c4_plant",from,false,-5.0,30.0)
		"rl_throw":
			dark.play("swish",from,false,-8.0,30.0)
			if game.players.has(id):dark.anim[id]=[dark.now(),.35]
		"rl_rocket":
			dark.play("dk_rocket",from,false,-3.0,70.0)
			if game.players.has(id):game.players[id].recoil=1.0
		"rl_hit":dark.play("dk_hit_rock",from,false,-3.0,45.0);game.vfx.sparks(from,Vector3.UP,16,Color(1,.85,.55),5.0)
		"rl_miss":game.vfx.sparks(from,Vector3.UP,6,Color(.8,.75,.65),2.5)
		"rl_jolt":
			jolts+=1
			if mine:game.camera_shake=maxf(game.camera_shake,.45)
		"rl_blocked":dark.play("swish",from,false,-6.0,30.0);game.vfx.sparks(from,Vector3.UP,22,Color(.85,.95,1),6.0)
		"rl_blast":
			game.vfx.ball(from,1.6,Color(1,.62,.22,.95),.6,BLAST_R*1.3);game.vfx.ball(from,1.0,Color(1,.95,.7,.9),.3,BLAST_R*.6)
			game.vfx.flash(from,Color(1,.65,.3),18.0,.7);game.vfx.sparks(from,Vector3.UP,50,Color(1,.6,.2),14.0)
			for i in 8:game.vfx.ball(from+Vector3(randf_range(-1,1),randf_range(0,1),randf_range(-1,1))*2.5,.7,Color(.18,.16,.14,.35),2.4,4.0)
			dark.play("dk_blast",from,false,2.0,120.0);near.call(.7,BLAST_R*3.5)
		"rl_c4_boom":
			game.vfx.ball(from,2.0,Color(1,.6,.2,.95),.8,BLAST_R*1.5);game.vfx.flash(from,Color(1,.7,.35),24.0,1.0);game.vfx.sparks(from,Vector3.UP,70,Color(1,.6,.2),16.0)
			for i in 10:game.vfx.ball(from+Vector3(randf_range(-1,1),randf_range(0,1),randf_range(-1,1))*3.0,.8,Color(.18,.16,.14,.35),2.6,5.0)
			dark.play("dk_c4_boom",from,false,4.0,140.0);near.call(.9,BLAST_R*4.0)
		"rl_flash":
			game.vfx.ball(from,.9,Color(1,1,.95,.9),.25,FLASH_R*1.4);game.vfx.flash(from,Color(1,1,.95),30.0,.5);game.vfx.sparks(from,Vector3.UP,30,Color(1,1,.9),9.0)
			dark.play("dk_blast",from,false,-6.0,80.0);near.call(.4,FLASH_R*3.0)
			if lp and game.camera.global_position.distance_to(from)<FLASH_R+6:game.ui.dark_white=.9
		"rl_barrier":
			game.vfx.ball(from+Vector3.UP*2,1.2,Color(.85,.95,1,.25),.5,9.0);dark.play("cat_hiss_active",from,false,-2.0,40.0)
			if game.players.has(id):game.players[id].hiss_time=1.4
