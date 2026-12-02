extends Node3D
## 车车爆 track hazards and life (owned by rally_mode.gd as rally.traps).
## V110: falling rocks, the dark tunnel (only the headlights), spectators and crew behind the start / finish fences
## (奶蛙 and 耄耋 - no real people), an engine hum per car pitched by its speed.
## V111 (the user's playtest): no ice, crosswind or fords any more. The rocks are much bigger and ROLL down the slope
## across the road (no bouncing); a hit still costs 5 durability and shoves the car. New lane hazards, each one lane
## wide, laid out at random every round (V113: one per row across the road, well apart along any one lane):
## - 土堆 dirt mound: driving through it cuts the boost (1.5 s) and the speed.
## - 油污 oil slick: the car slides hard (almost no grip, the tail swings out) for a moment.
## - 路障 roadblock: hitting it costs 5 durability and most of the speed; it goes flying and is back 10 s later.
## The host runs rocks and hazards; everyone draws them, the crowd, the darkness and the engines.
const ROCK_DAMAGE=5
const ROCK_R=4.6                  # V113: bigger again (V111 3.2, V110 2)
const ROCK_GAP=Vector2(2.2,3.6)   # seconds between rocks
const ROCK_ROLL=Vector2(22.0,28.0)   # V113: faster
const F_TUNNEL=2;const F_GAP=16;const F_ROCKS=32
const HAZ=["mound","oil","block"]
const HAZ_HALF={"mound":Vector2(2.5,3.4),"oil":Vector2(2.7,4.6),"block":Vector2(2.8,.7)}   # across, along the road
const MOUND_BLOCK=1.5
const MOUND_SPEED=.45             # the speed kept through a mound
const OIL_TIME=1.8
const OIL_GRIP=.06
const OIL_SPIN=1.7                # yaw swing (rad/s at speed) while oiled
const BLOCK_DAMAGE=5
const BLOCK_DOWN=10.0
const LANE_GAP=150.0              # at least this far between two hazards in one lane
var r
var game
var rocks:=[]                     # host: [{"id","p","v","t","hit":{}}]; peers: from the snapshot
var next_rock:=0.0
var next_id:=0
var rock_idx:=[]
var uphill:={}                    # sample index -> +1 / -1: which side of the road is up the slope
var rock_nodes:={}
var haz:=[]                       # [{"k","d","lane","down"}] - this round's lane hazards
var haz_nodes:=[]
var touching:={}                  # car index -> {hazard index: true} (one effect per pass)
var tunnel_a:=Vector3.ZERO
var tunnel_b:=Vector3.ZERO
var dark_level:=0.0
var base_env:={}
var crowd:Node3D
var cheer:=[]                     # [node, phase, base position, is crew]
var engines:={}
var skids:={}                     # V113: tyre squeal players per car
var rock_hits:=0
var haz_hits:=[]                  # tests: [kind, car index]

func setup(rally):r=rally;game=rally.game
func map_changed():
	restore_light();clear_visuals();rocks.clear();rock_idx.clear();uphill.clear();base_env.clear();haz.clear()
	if not r.active:return
	for i in r.line.size():
		if r.flag_at(i,F_ROCKS):rock_idx.append(i)
	var t=[]
	for i in r.line.size():
		if r.flag_at(i,F_TUNNEL):t.append(i)
	if not t.is_empty():tunnel_a=r.line[t[0]];tunnel_b=r.line[t[-1]]
func reset():
	rocks.clear();next_rock=game.elapsed+3.0;dark_level=0.0;touching.clear();haz_hits.clear()
	if game.is_host() and r.active:place_hazards()
func clear_visuals():
	for k in rock_nodes:
		if is_instance_valid(rock_nodes[k]):rock_nodes[k].queue_free()
	rock_nodes.clear()
	for n in haz_nodes:
		if is_instance_valid(n):n.queue_free()
	haz_nodes.clear()
	if is_instance_valid(crowd):crowd.queue_free()
	crowd=null;cheer.clear()
	for k in engines:
		if is_instance_valid(engines[k]):engines[k].queue_free()
	engines.clear()
	for k in skids:
		if is_instance_valid(skids[k]):skids[k].queue_free()
	skids.clear()

# ---------------------------------------------------------------- lane hazards: layout (host, each round)
func place_hazards():
	## Rows across the road every 110-190 along the course; each row one hazard (V113; it was one or two),
	## and never closer than LANE_GAP to the last one in the same lane. Not on the start / finish straights, the
	## broken road's run-up and landing, or right at an item-box row.
	haz.clear()
	for n in haz_nodes:
		if is_instance_valid(n):n.queue_free()
	haz_nodes.clear()
	var rng=game.rng;var lanes=r.lanes.size();var last={}
	var d=r.start_d+170.0
	while d<r.finish_d-170.0:
		if free_spot(d):
			var want=1;var used=[]   # V113 (the user): never two hazards side by side in one row
			var order=range(lanes);order.shuffle()
			for k in order:
				if used.size()>=want:break
				if d-float(last.get(k,-1e9))<LANE_GAP:continue
				if used.any(func(u):return absi(u-k)<=1):continue
				used.append(k);last[k]=d
				haz.append({"k":HAZ[rng.randi_range(0,HAZ.size()-1)],"d":d,"lane":k,"down":0.0})
		d+=rng.randf_range(110.0,190.0)   # V113: one per row, so rows a little closer (about as many hazards as before)
func free_spot(d:float)->bool:
	if d<r.start_d+150.0 or d>r.finish_d-150.0:return false
	if d>r.gap_from-280.0 and d<r.gap_from+130.0:return false
	for row in r.items.row_ds:
		if absf(d-float(row))<40.0:return false
	return true
func haz_pos(h)->Vector3:
	var i=r.index_at(float(h.d));var hd=r.heading(i);var side=Vector3(-hd.z,0,hd.x)
	return r.line[i]+side*r.lane_x(int(h.lane))
func haz_yaw(h)->float:return r.yaw_of(r.heading(r.index_at(float(h.d))))
func lane_blocked(d0:float,d1:float,k:int)->bool:
	## Bots: is there a standing hazard in lane k between these course distances?
	for h in haz:
		if int(h.lane)==k and float(h.d)>=d0 and float(h.d)<=d1 and float(h.down)<=game.elapsed:return true
	return false

# ---------------------------------------------------------------- handling (rally.drive asks)
func grip_factor(car)->float:return OIL_GRIP if float(car.get("oil",0.0))>game.elapsed else 1.0
func slide(car,dt:float):
	## On oil the tail swings out: the car keeps turning one way while it still has speed.
	if float(car.get("oil",0.0))>game.elapsed:
		car.yaw=wrapf(car.yaw+float(car.get("oil_spin",1.0))*OIL_SPIN*clampf(absf(car.speed)/20.0,0,1.2)*dt,-PI,PI)

# ---------------------------------------------------------------- host: rocks and hazards
func side_up(i:int)->float:
	## +1 if the right-hand side of the road at sample i is uphill, else -1 (a ray down each side, cached).
	if uphill.has(i):return uphill[i]
	var h=r.heading(i);var side=Vector3(-h.z,0,h.x);var q:Vector3=r.line[i];var ys=[]
	for s in [1.0,-1.0]:
		var at=q+side*s*(r.half_w+14.0)
		var hit=game._ray(at+Vector3.UP*120,at+Vector3.DOWN*120)
		ys.append(hit.position.y if hit else -INF)
	uphill[i]=1.0 if ys[0]>=ys[1] else -1.0
	return uphill[i]
func tick(dt:float):
	if r.stage!="race":return
	hazard_tick()
	if rock_idx.is_empty():return
	if game.elapsed>=next_rock:
		next_rock=game.elapsed+game.rng.randf_range(ROCK_GAP.x,ROCK_GAP.y)
		var i:int=rock_idx[game.rng.randi_range(0,rock_idx.size()-1)];var h=r.heading(i);var side=Vector3(-h.z,0,h.x)*side_up(i)
		var start=r.line[i]+side*(r.half_w+16.0)+h*game.rng.randf_range(-6,6)
		var ground=game._ray(start+Vector3.UP*80,start+Vector3.DOWN*80)
		if ground:start.y=ground.position.y
		start+=Vector3.UP*ROCK_R
		next_id+=1
		rocks.append({"id":next_id,"p":start,"v":-side*game.rng.randf_range(ROCK_ROLL.x,ROCK_ROLL.y),"t":0.0,"hit":{},"floor":r.line[i].y})
		game.effect.rpc("rl_rockfall",start,start,0)
	for k in range(rocks.size()-1,-1,-1):
		var q=rocks[k];q.t=float(q.t)+dt
		if float(q.t)>8.0 or Vector3(q.p).y<float(q.get("floor",-1e9))-70.0:rocks.remove_at(k);continue
		roll(q,dt)
		var b:Vector3=q.p
		for ci in r.cars.size():
			if q.hit.has(ci):continue
			var car=r.cars[ci]
			if not is_instance_valid(car.node):continue
			var l=car.node.global_transform.affine_inverse()*b
			var near=Vector3(clampf(l.x,-2.6,2.6),clampf(l.y,0,4.0),clampf(l.z,-5.4,5.4))
			if l.distance_to(near)<ROCK_R:
				q.hit[ci]=true;rock_hits+=1;r.damage(car,ROCK_DAMAGE)
				var push=Vector3(q.v);push.y=0
				car.vel+=push.normalized()*14.0+Vector3.UP*3.0;car.speed*=.6
				game.effect.rpc("rl_rock_hit",b,b,ci)
func roll(q,dt:float):
	## Rolls on the ground (no bounce): gravity, the ground taking the velocity's part into it, a little friction.
	var v:Vector3=Vector3(q.v)+Vector3.DOWN*30.0*dt
	var b:Vector3=Vector3(q.p)+v*dt
	var hit=game._ray(b+Vector3.UP*(ROCK_R+2.0),b+Vector3.DOWN*(ROCK_R+.8))
	if hit and hit.normal.y>.25 and b.y-ROCK_R<=hit.position.y+.1:
		var n:Vector3=hit.normal;b.y=hit.position.y+ROCK_R
		var into=v.dot(n)
		if into<0:v-=n*into
		v*=1.0-.08*dt
		if v.length()>42.0:v=v.normalized()*42.0
	q.v=v;q.p=b
func hazard_tick():
	for ci in r.cars.size():
		var car=r.cars[ci]
		if not is_instance_valid(car.node) or car.flip>0:continue
		var was:Dictionary=touching.get(ci,{});var now={}
		var inv=car.node.global_transform.affine_inverse()
		for hi in haz.size():
			var h=haz[hi]
			if absf(float(h.d)-car.d)>14.0:continue
			var l=inv*haz_pos(h);var half:Vector2=HAZ_HALF[h.k]
			if absf(l.y)>3.0 or absf(l.x)>2.4+half.x or absf(l.z)>5.2+half.y:continue
			if h.k=="block" and float(h.down)>game.elapsed:continue
			now[hi]=true
			if was.has(hi):continue
			hit_hazard(car,ci,h,hi)
		touching[ci]=now
func hit_hazard(car,ci:int,h,hi:int):
	haz_hits.append([h.k,ci]);var at=haz_pos(h)
	match h.k:
		"mound":
			car.block=maxf(float(car.block),game.elapsed+MOUND_BLOCK);car.boosting=false
			car.speed*=MOUND_SPEED;car.vel.x*=MOUND_SPEED;car.vel.z*=MOUND_SPEED
			game.effect.rpc("rl_mound",at,at,ci)
		"oil":
			car.oil=game.elapsed+OIL_TIME;car.oil_spin=1.0 if game.rng.randf()<.5 else -1.0
			game.effect.rpc("rl_oil",at,at,ci)
		"block":
			r.damage(car,BLOCK_DAMAGE);car.speed*=.3;car.vel.x*=.3;car.vel.z*=.3
			h.down=game.elapsed+BLOCK_DOWN
			game.effect.rpc("rl_block",at,at,ci)
	game._broadcast_snapshot(true)
func state()->Dictionary:
	var out=[]
	for q in rocks:out.append([q.id,snappedf(q.p.x,.01),snappedf(q.p.y,.01),snappedf(q.p.z,.01),snappedf(q.v.x,.1),snappedf(q.v.y,.1),snappedf(q.v.z,.1)])
	var hz=[]
	for h in haz:hz.append([HAZ.find(h.k),snappedf(float(h.d),.1),int(h.lane),snappedf(float(h.down),.1)])
	return {"rt_rocks":out,"rt_haz":hz}
func apply_state(s:Dictionary):
	var old={}
	for q in rocks:old[int(q.id)]=q
	rocks.clear()
	for row in s.get("rt_rocks",[]):
		var q=old.get(int(row[0]),{"id":int(row[0]),"t":0.0,"hit":{}})
		q.p=Vector3(row[1],row[2],row[3]);q.v=Vector3(row[4],row[5],row[6]);rocks.append(q)
	var hz:Array=s.get("rt_haz",[])
	var same=hz.size()==haz.size()
	if same:
		for k in hz.size():
			if absf(float(hz[k][1])-float(haz[k].d))>.2 or int(hz[k][2])!=int(haz[k].lane):same=false;break
	if not same:
		for n in haz_nodes:
			if is_instance_valid(n):n.queue_free()
		haz_nodes.clear();haz.clear()
		for row in hz:haz.append({"k":HAZ[clampi(int(row[0]),0,HAZ.size()-1)],"d":float(row[1]),"lane":int(row[2]),"down":float(row[3])})
	else:
		for k in hz.size():haz[k].down=float(hz[k][3])

# ---------------------------------------------------------------- everyone: visuals and sound
var mats:={}
func mat(key:String)->StandardMaterial3D:
	if mats.has(key):return mats[key]
	var m=StandardMaterial3D.new()
	match key:
		"dirt":m.albedo_color=Color(.45,.31,.18);m.roughness=1.0
		"dirt2":m.albedo_color=Color(.36,.24,.14);m.roughness=1.0
		"oil":m.vertex_color_use_as_albedo=true;m.vertex_color_is_srgb=true;m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED   # (lit, it mirrors the blue sky and reads as water)
		"sheen2":m.albedo_color=Color(.12,.26,.20,.35);m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		"drum":m.albedo_color=Color(.78,.16,.10);m.roughness=.45;m.metallic=.3
		"mouth":m.albedo_color=Color(.03,.025,.02);m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		"drum_ring":m.albedo_color=Color(.30,.30,.32);m.roughness=.5;m.metallic=.5
		"drum_lid":m.albedo_color=Color(.62,.62,.64);m.roughness=.4;m.metallic=.6
		"sheen":m.albedo_color=Color(.22,.15,.30,.40);m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		"red":m.albedo_color=Color(.88,.16,.12);m.roughness=.6
		"white":m.albedo_color=Color(.96,.96,.94);m.roughness=.6
		"leg":m.albedo_color=Color(.25,.25,.28);m.roughness=.7
		"lamp":m.albedo_color=Color(1,.6,.15);m.emission_enabled=true;m.emission=Color(1,.55,.1);m.emission_energy_multiplier=2.5
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	mats[key]=m;return m
func lump(st:SurfaceTool,c:Vector3,size:Vector3,seed_i:int,col:Color):
	## A faceted heap: a ring of jittered points round an off-centre top (flat shaded).
	var n=9;var rng=RandomNumberGenerator.new();rng.seed=seed_i
	var top=c+Vector3(rng.randf_range(-.2,.2)*size.x,size.y,rng.randf_range(-.2,.2)*size.z)
	var ring=[];var mid=[]
	for k in n:
		var a=TAU*k/n+rng.randf_range(-.15,.15)
		ring.append(c+Vector3(cos(a)*size.x*rng.randf_range(.85,1.1),0,sin(a)*size.z*rng.randf_range(.85,1.1)))
		mid.append(c+Vector3(cos(a)*size.x*.6,size.y*rng.randf_range(.55,.75),sin(a)*size.z*.6))
	st.set_color(col)
	for k in n:
		var j=(k+1)%n
		for t in [[ring[k],mid[k],ring[j]],[ring[j],mid[k],mid[j]],[mid[k],top,mid[j]]]:
			for v in t:st.add_vertex(v)
func haz_node(h)->Node3D:
	var n=Node3D.new();var seed_i=int(float(h.d)*10.0)+int(h.lane)
	match h.k:
		"mound":
			var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);st.set_smooth_group(-1)
			lump(st,Vector3(0,-.05,0),Vector3(2.5,1.1,3.4),seed_i,Color.WHITE)
			for k in 3:lump(st,Vector3((k-1)*1.6,-.05,2.6+k%2*.8*(1 if k==1 else -1)),Vector3(.7,.4,.7),seed_i+k+1,Color.WHITE)
			st.generate_normals();var m=MeshInstance3D.new();m.mesh=st.commit();m.material_override=mat("dirt");n.add_child(m)
		"oil":
			# V113: a black-brown slick spreading from a fallen oil drum (the drum has no collision)
			var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);var rng=RandomNumberGenerator.new();rng.seed=seed_i
			var pts=[];var k_n=16
			for k in k_n:
				var a=TAU*k/k_n;var rr=rng.randf_range(.7,1.1)
				pts.append(Vector3(cos(a)*2.6*rr,.06,sin(a)*4.2*rr-.4))
			for k in k_n:
				st.set_color(Color(.015,.013,.012));st.add_vertex(Vector3(0,.07,-.4))
				st.set_color(Color(.11,.075,.04));st.add_vertex(pts[k]);st.add_vertex(pts[(k+1)%k_n])
			for k in 6:   # the trickle from the drum's mouth
				var z0=2.4+k*.35;var w=.55-k*.05
				st.set_color(Color(.03,.025,.02))
				for v in [Vector3(-w,.075,z0),Vector3(w,.075,z0),Vector3(w*.9,.075,z0+.4),Vector3(-w,.075,z0),Vector3(w*.9,.075,z0+.4),Vector3(-w*.9,.075,z0+.4)]:st.add_vertex(v)
			var m=MeshInstance3D.new();m.mesh=st.commit();m.material_override=mat("oil");n.add_child(m)
			for k in 4:   # a faint rainbow sheen in patches
				var s=MeshInstance3D.new();var c=CylinderMesh.new();c.top_radius=rng.randf_range(.35,.7);c.bottom_radius=c.top_radius;c.height=.01;c.radial_segments=10
				s.mesh=c;s.material_override=mat(["sheen","sheen2"][k%2]);s.position=Vector3(rng.randf_range(-1.2,1.2),.085,rng.randf_range(-2.6,1.4));s.scale=Vector3(1,1,1.6);n.add_child(s)
			var drum=Node3D.new();drum.name="Drum";drum.position=Vector3(.3,.72,3.4);drum.rotation=Vector3(PI/2,.35,0);n.add_child(drum)
			var body=MeshInstance3D.new();var cyl=CylinderMesh.new();cyl.top_radius=.7;cyl.bottom_radius=.7;cyl.height=2.0;cyl.radial_segments=14;body.mesh=cyl;body.material_override=mat("drum");drum.add_child(body)
			for y in [-.55,0.0,.55]:
				var ring=MeshInstance3D.new();var rc=CylinderMesh.new();rc.top_radius=.73;rc.bottom_radius=.73;rc.height=.09;rc.radial_segments=14;ring.mesh=rc;ring.material_override=mat("drum_ring");ring.position.y=y;drum.add_child(ring)
			var lid=MeshInstance3D.new();var lc=CylinderMesh.new();lc.top_radius=.62;lc.bottom_radius=.62;lc.height=.03;lc.radial_segments=14;lid.mesh=lc;lid.material_override=mat("drum_lid");lid.position.y=1.005;drum.add_child(lid)
			var mouth=MeshInstance3D.new();var mc=CylinderMesh.new();mc.top_radius=.62;mc.bottom_radius=.62;mc.height=.03;mc.radial_segments=14;mouth.mesh=mc;mouth.material_override=mat("mouth");mouth.position.y=-1.005;drum.add_child(mouth)
		"block":
			var board=Node3D.new();board.name="Board";n.add_child(board)
			for k in 6:   # red / white striped bar
				var b=MeshInstance3D.new();var bm=BoxMesh.new();bm.size=Vector3(.92,.55,.18);b.mesh=bm;b.material_override=mat("red" if k%2==0 else "white")
				b.position=Vector3(-2.3+k*.92,1.15,0);board.add_child(b)
				var b2=MeshInstance3D.new();b2.mesh=bm;b2.material_override=mat("white" if k%2==0 else "red");b2.position=Vector3(-2.3+k*.92,.45,0);board.add_child(b2)
			for x in [-2.5,2.5]:   # A-frame legs
				for s in [-1.0,1.0]:
					var l=MeshInstance3D.new();var lm=BoxMesh.new();lm.size=Vector3(.14,1.7,.14);l.mesh=lm;l.material_override=mat("leg")
					l.position=Vector3(x,.8,s*.32);l.rotation.x=s*.3;board.add_child(l)
			var lamp=MeshInstance3D.new();var sm=SphereMesh.new();sm.radius=.2;sm.height=.4;lamp.mesh=sm;lamp.material_override=mat("lamp");lamp.position=Vector3(-2.3,1.6,0);lamp.name="Lamp";board.add_child(lamp)
			var lamp2=lamp.duplicate();lamp2.position.x=2.3;lamp2.name="Lamp2";board.add_child(lamp2)
	return n
func haz_key(h)->String:return "%s@%.1f/%d"%[h.k,float(h.d),int(h.lane)]
func draw_hazards():
	var same=haz_nodes.size()==haz.size()
	if same:
		for k in haz.size():
			if not is_instance_valid(haz_nodes[k]) or str(haz_nodes[k].get_meta("key",""))!=haz_key(haz[k]):same=false;break
	if not same:
		for x in haz_nodes:
			if is_instance_valid(x):x.queue_free()
		haz_nodes.clear()
		for h in haz:
			var n=haz_node(h);n.set_meta("key",haz_key(h));game.room.add_child(n);n.global_position=haz_pos(h);n.rotation.y=haz_yaw(h);haz_nodes.append(n)
			var g=game._ray(n.global_position+Vector3.UP*3,n.global_position+Vector3.DOWN*3)
			if g:n.global_position.y=g.position.y
	for k in haz.size():
		var h=haz[k]
		if h.k!="block" or not is_instance_valid(haz_nodes[k]):continue
		var b:Node3D=haz_nodes[k].get_node("Board")
		var down=float(h.down)>game.elapsed
		b.rotation.x=move_toward(b.rotation.x,-1.45 if down else 0.0,get_process_delta_time()*(9.0 if down else 2.0))
		b.position.z=move_toward(b.position.z,-1.6 if down else 0.0,get_process_delta_time()*(9.0 if down else 2.0))
		for lamp in b.get_children():
			if str(lamp.name).begins_with("Lamp"):lamp.visible=down or fmod(game.elapsed,1.0)<.5
func rock_node()->Node3D:
	var n=Node3D.new();var piv=Node3D.new();piv.name="Spin";n.add_child(piv)
	var m=game.party.dark.model("rock");piv.add_child(m);m.scale=Vector3.ONE*ROCK_R*5.8;m.position.y=-ROCK_R*.25   # V113: the model (~.33 across) drawn as big as the rock really is
	return n
func in_tunnel(p:Vector3)->float:
	## 0..1: how far inside the tunnel this point is (eased over the last 12 units at each portal).
	if tunnel_a==tunnel_b:return 0.0
	var ab=tunnel_b-tunnel_a;var len=ab.length();var t=(p-tunnel_a).dot(ab/len)
	var lat=(p-(tunnel_a+ab/len*t));lat.y=0
	if lat.length()>r.half_w+3 or absf(p.y-(tunnel_a.y+(tunnel_b.y-tunnel_a.y)*clampf(t/len,0,1)))>14:return 0.0
	return clampf(minf(t,len-t)/12.0+.4,0,1)
func environment()->Array:
	var we=game.room.find_child("Environment",true,false);var sun=game.room.find_child("Sun",true,false)
	return [we.environment if we else null,sun]
func restore_light():
	if base_env.is_empty() or not is_instance_valid(game) or not is_instance_valid(game.room):base_env.clear();return
	var e=environment()
	if e[0]:e[0].ambient_light_energy=base_env.amb;e[0].background_energy_multiplier=base_env.bg
	if e[1]:e[1].light_energy=base_env.sun
	base_env.clear()
func darkness(dt:float):
	## Inside the tunnel the daylight goes: only the cars' headlights (rally_mode.gd turns them on there).
	var e=environment()
	if e[0]==null:return
	if base_env.is_empty():base_env={"amb":e[0].ambient_light_energy,"bg":e[0].background_energy_multiplier,"sun":e[1].light_energy if e[1] else 1.0}
	var want=in_tunnel(game.camera.global_position) if game.phase=="playing" else 0.0
	dark_level=move_toward(dark_level,want,dt*2.5)
	e[0].ambient_light_energy=base_env.amb*(1.0-.94*dark_level);e[0].background_energy_multiplier=base_env.bg*(1.0-.6*dark_level)
	if e[1]:e[1].light_energy=base_env.sun*(1.0-dark_level)
func build_crowd():
	## Spectators (奶蛙 and 耄耋) behind the fences at the start and the finish; crew in orange vests by the tent.
	crowd=Node3D.new();crowd.name="RallyCrowd";game.room.add_child(crowd)
	var rng=RandomNumberGenerator.new();rng.seed=1101
	var vest=StandardMaterial3D.new();vest.albedo_color=Color(1,.45,.08);vest.emission_enabled=true;vest.emission=Color(1,.4,.05);vest.emission_energy_multiplier=.25
	for span in [[r.start_d-60.0,r.start_d+80.0],[r.finish_d-100.0,r.finish_d+25.0]]:
		var d:float=span[0]
		while d<span[1]:
			var i=r.index_at(d);var q:Vector3=r.line[i];var h=r.heading(i);var side=Vector3(-h.z,0,h.x)
			for s in [-1.0,1.0]:
				if rng.randf()<.25:continue
				add_figure(rng,q+side*s*(r.half_w+rng.randf_range(7.0,10.5))+h*rng.randf_range(-2,2),-side*s,false,null)
			d+=rng.randf_range(6.0,9.0)
	for d in [r.start_d+40.0,r.finish_d-60.0]:   # V111: one crew tent at each end (left of the road)
		var i=r.index_at(d);var q:Vector3=r.line[i];var h=r.heading(i);var side=Vector3(-h.z,0,h.x)
		for k in 4:add_figure(rng,q-side*(r.half_w+rng.randf_range(12.5,19.5))+h*rng.randf_range(-6,6),side,true,vest)
func add_figure(rng,at:Vector3,face:Vector3,crew:bool,vest_mat):
	var frog=rng.randf()<.55
	var n:Node3D=load("res://assets/models/%s.glb"%("naifrog" if frog else "maodie")).instantiate()
	# on the ground: the ray ignores fences, tents and gantries (or they would stand on top of them)
	var skip=[]
	for nm in ["FencesBody","CrewTentsBody","GantriesBody"]:
		var b=game.room.find_child(nm,true,false)
		if b:skip.append(b.get_rid())
	var q=PhysicsRayQueryParameters3D.create(at+Vector3.UP*30,at+Vector3.DOWN*40,1,skip)
	var hit=game.get_world_3d().direct_space_state.intersect_ray(q)
	if hit:at.y=hit.position.y
	crowd.add_child(n);n.global_position=at;n.rotation.y=atan2(face.x,face.z)+rng.randf_range(-.4,.4)
	n.scale=Vector3.ONE*(1.370 if frog else 1.462)
	if frog:preload("res://scripts/frog_human.gd").still(n)   # V124: the humanoid model stands with its arms down
	for m in n.find_children("*","MeshInstance3D",true,false):m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if crew:
		var v=MeshInstance3D.new();var b=BoxMesh.new();b.size=Vector3(.62,.42,.5) if not frog else Vector3(.72,.5,.6);v.mesh=b;v.material_override=vest_mat
		v.position.y=.62 if frog else .55;n.add_child(v)
		var pole=MeshInstance3D.new();var c=CylinderMesh.new();c.top_radius=.02;c.bottom_radius=.02;c.height=1.6;pole.mesh=c;pole.position=Vector3(.45,1.0,.1);n.add_child(pole)
		var flag=MeshInstance3D.new();var fb=BoxMesh.new();fb.size=Vector3(.02,.4,.6);flag.mesh=fb;flag.position=Vector3(.45,1.6,.4)
		var fm=StandardMaterial3D.new();fm.albedo_color=preload("res://scripts/rules.gd").TEAM_COLORS[rng.randi_range(0,5)];flag.material_override=fm;n.add_child(flag)
	cheer.append([n,rng.randf()*TAU,at,crew])
func animate_crowd(dt:float):
	for c in cheer:
		var n:Node3D=c[0]
		if not is_instance_valid(n):continue
		var near=false
		for car in r.cars:
			if car.pos.distance_to(c[2])<45.0:near=true;break
		var t=game.elapsed*(7.0 if near else 2.2)+float(c[1])
		n.global_position=Vector3(c[2])+Vector3.UP*(absf(sin(t))*(.9 if near and not c[3] else .12))
		n.rotation.z=sin(t*.5)*(.12 if near else .04)
func engine_tick():
	var on=game.phase=="playing"
	for ci in r.cars.size():
		var car=r.cars[ci]
		if not is_instance_valid(car.node):continue
		var held=engines.get(ci)   # (untyped: the car - and its engine - may have been rebuilt and freed)
		var a:AudioStreamPlayer3D=held if is_instance_valid(held) and held.get_parent()==car.node else null
		if a==null:
			a=AudioStreamPlayer3D.new();var s:AudioStreamWAV=load("res://assets/audio/rl_engine.wav").duplicate()
			s.loop_mode=AudioStreamWAV.LOOP_FORWARD;s.loop_begin=0;s.loop_end=int(s.get_length()*s.mix_rate)
			a.stream=s;a.unit_size=10.0;a.max_distance=110.0;a.volume_db=-9.0;a.position=Vector3(0,1.4,-3.5)   # V113: louder (was -15 dB, unit 7)
			car.node.add_child(a);engines[ci]=a
		var running=on and car.driver!=0 and car.dur>0
		if running and not a.playing:a.play(randf())
		elif not running and a.playing:a.stop()
		a.pitch_scale=.62+absf(car.speed)/46.0*1.1+(.12 if car.boosting else 0.0)
		# V113: tyre squeal while the car skids sideways (oil, a flat, hard cornering)
		var held_s=skids.get(ci)
		var sk:AudioStreamPlayer3D=held_s if is_instance_valid(held_s) and held_s.get_parent()==car.node else null
		if sk==null:
			sk=AudioStreamPlayer3D.new();var ss:AudioStreamWAV=load("res://assets/audio/rl_skid.wav").duplicate()
			ss.loop_mode=AudioStreamWAV.LOOP_FORWARD;ss.loop_begin=0;ss.loop_end=int(ss.get_length()*ss.mix_rate)
			sk.stream=ss;sk.unit_size=9.0;sk.max_distance=90.0;sk.volume_db=-40.0;sk.position=Vector3(0,.4,1.5)
			car.node.add_child(sk);skids[ci]=sk
		var slip=float(car.get("slip",0.0)) if on and absf(car.speed)>4.0 else 0.0
		if slip>.05:
			if not sk.playing:sk.play(randf()*1.4)
			sk.volume_db=lerpf(-22.0,-7.0,slip);sk.pitch_scale=.9+slip*.15
		elif sk.playing:sk.stop()
func _process(dt:float):
	if game==null or not r.active or game.mode!=10 or not is_instance_valid(game.room):
		if not base_env.is_empty():restore_light()
		if not haz_nodes.is_empty():
			for n in haz_nodes:
				if is_instance_valid(n):n.queue_free()
			haz_nodes.clear()
		return
	if crowd==null or not is_instance_valid(crowd):build_crowd()
	animate_crowd(dt);darkness(dt);engine_tick();draw_hazards()
	var host=game.is_host();var seen={}
	for q in rocks:
		var id=int(q.id);seen[id]=true
		if not rock_nodes.has(id) or not is_instance_valid(rock_nodes[id]):rock_nodes[id]=rock_node();game.room.add_child(rock_nodes[id])
		if not host:roll(q,dt)
		var n:Node3D=rock_nodes[id];n.global_position=q.p
		var v:Vector3=q.v;v.y=0
		if v.length()>.1:n.get_node("Spin").rotate(Vector3.UP.cross(v).normalized(),dt*v.length()/ROCK_R)
	for id in rock_nodes.keys():
		if not seen.has(id):
			if is_instance_valid(rock_nodes[id]):rock_nodes[id].queue_free()
			rock_nodes.erase(id)
func effect(kind:String,from:Vector3,_to:Vector3,id:int):
	var dark=game.party.dark
	var mine=func()->bool:
		var lp=game.local_player()
		return lp!=null and r.cars.find(r.car_of(lp))==id
	match kind:
		"rl_rockfall":dark.play("dk_hit_rock",from,false,-8.0,70.0)
		"rl_rock_hit":
			dark.play("dk_hit_heavy",from,false,-2.0,60.0);game.vfx.sparks(from,Vector3.UP,24,Color(.8,.75,.65),6.0)
			if mine.call():game.camera_shake=maxf(game.camera_shake,.5)
		"rl_mound":
			dark.play("dk_hit_heavy",from,false,-10.0,40.0);game.vfx.sparks(from+Vector3.UP*.6,Vector3.UP,18,Color(.45,.32,.2),5.0)
			if mine.call():game.camera_shake=maxf(game.camera_shake,.35)
		"rl_oil":
			game.vfx.sparks(from+Vector3.UP*.2,Vector3.UP,10,Color(.1,.1,.12),3.0)
		"rl_block":
			dark.play("dk_hit_heavy",from,false,-3.0,60.0);game.vfx.sparks(from+Vector3.UP*1,Vector3.UP,20,Color(.95,.3,.2),7.0)
			if mine.call():game.camera_shake=maxf(game.camera_shake,.55)
