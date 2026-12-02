extends SceneTree
## V68 bath water: the pools cover 耄耋's shoulders, every pool has a ramp out, the 奶蛙 fountains pour a
## flowing particle stream that lands in the water (bathhouse pool; park lagoon clear of the bridges), going
## into a pool makes a big splash and a waterline foam ring, wading makes small ones, and pools use the
## animated water shader.
var game
var p
var results=[]
func _initialize():run.call_deferred()
func check(ok,label,data=""):
	results.append({"ok":ok,"label":label,"data":str(data)});print("WATER ",("PASS " if ok else "FAIL "),label," ",data)
func step(n):
	for i in n:
		game.elapsed+=1.0/60;await physics_frame
		for q in game.players.values():
			if q.alive:q.simulate(1.0/60,true)
func place(q,pos,yaw=0.0):
	q.alive=true;q.finished=false;q.position=pos+Vector3.UP*.06;q.velocity=Vector3.ZERO;q.push=Vector3.ZERO;q.wish=Vector2.ZERO;q.jump_queued=false;q.collision_layer=2;q.yaw=yaw;q.crouch_wish=false
func walk(q,path:Array,limit:int)->bool:
	var i=0
	for f in limit:
		if i>=path.size():q.wish=Vector2.ZERO;return true
		var t:Vector3=path[i];var d=Vector2(t.x-q.position.x,t.z-q.position.z)
		if d.length()<.8:i+=1;continue
		q.yaw=atan2(-d.x,-d.y);q.wish=Vector2(0,-1);q.sprint=true
		await step(1)
	q.wish=Vector2.ZERO;return false
func spout_of(map_name)->Dictionary:
	var statue=game.room.find_child("NaifrogStatue",true,false)
	if statue==null:return {}
	var stream=statue.get_node_or_null("SpoutStream")
	return {"statue":statue,"stream":stream,"land":statue.spout_land}
func run():
	Engine.physics_ticks_per_second=240;Engine.time_scale=4.0
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28741;game.host_game(0);game.set_process(false);game.set_physics_process(false);game.phase="playing";game.mode=1;game.ui.hide();game.step_volume=0
	game.vfx.set_process(false);p=game.local_player();p.set_character("maodie")
	game.load_map("奶蛙洗浴中心");game.party.map_changed();game.attractions.refresh();game.arena_features.refresh();await physics_frame;await physics_frame
	for prop in game.redlight_props:
		if prop is StaticBody3D:prop.collision_layer=0  # main._process does this outside 木头人 (off in tests)
	for body in game.guardian_bodies:body.collision_layer=0
	var f=game.arena_features
	# Depth: standing on the bed, 耄耋's shoulders (about 1.0) and neck are under water and its face (chin 1.25, mouth 1.3, eyes 1.6) above.
	var pool=game.room.find_child("MainPool",true,false);var depth=float(pool.get_meta("pool_depth"))
	check(depth>=1.15 and depth<1.3,"the bath pools cover 耄耋's shoulders and neck (about 1.0 / 1.1) and stop at its chin (about 1.25)","depth %.2f"%depth)
	place(p,Vector3(-9.5,-1.5,-12));await step(30)
	check(pool.global_position.y-p.position.y>1.1,"standing on the pool bed the water comes up past 耄耋's shoulders","water %.2f above the feet"%(pool.global_position.y-p.position.y))
	# Fountain.
	var s=spout_of("bath")
	var arc=game.room.find_children("Water arc*","",true,false)
	check(not s.is_empty() and s.stream!=null and s.stream.emitting and s.stream.amount>=100 and arc.is_empty(),"the 奶蛙 fountain pours a particle stream (no frozen arc)","stream %s, old arc pieces %d"%[str(s.get("stream")),arc.size()])
	var land:Vector3=s.land;var in_main=f.pool_at(land+Vector3.DOWN*.2)
	check(in_main==pool and absf(land.y-pool.global_position.y)<.05 and land.distance_to(s.statue.global_position)>2.5,"the stream lands in the big pool in front of the statue","lands %s"%str(land.snapped(Vector3.ONE*.1)))
	check(s.statue.get_node_or_null("SpoutSplash")!=null and s.statue.get_node_or_null("SpoutRings")!=null and s.statue.get_node_or_null("SpoutSound")!=null,"where it lands: splash, rings, mist and a looping pour sound")
	check(pool.material_override is ShaderMaterial and str(pool.material_override.shader.resource_path).ends_with("pool_water.gdshader"),"pools use the animated water shader")
	# Going in: big splash; wading: small; waterline ring; out: ring hidden.
	f.in_pool.clear();var c0=f.splash_count;var d0=f.droplets.size()
	place(p,Vector3(-9.5,-.45,-12));p.velocity=Vector3(0,-11,0);game.elapsed+=1;f._process(.01)
	var entry=f.droplets.size()-d0;var ring=f.waterlines.get(p.pid)
	check(f.splash_count==c0+1 and entry>=20 and f.in_pool.has(p.pid),"jumping into a pool throws a big splash","%d droplets"%entry)
	place(p,Vector3(-9.5,-1.5,-12));p.velocity=Vector3(4,0,0);game.elapsed+=1;d0=f.droplets.size();f._process(.01)
	ring=f.waterlines.get(p.pid)
	check(f.splash_count==c0+2 and f.droplets.size()-d0<12 and ring!=null and ring.visible and absf(ring.global_position.y-pool.global_position.y)<.05,"wading kicks up small splashes and a foam ring sits at the waterline","%d droplets, ring %s"%[f.droplets.size()-d0,str(ring.visible if ring else null)])
	# V69: walking in the water plays splashy water footsteps on the step rhythm (dry floor: the normal ones).
	game.step_volume=1.0;place(p,Vector3(-9.5,-1.5,-12));await step(3);p.play_footstep(true,false)
	var wet_step=str(p.own_foot_audio.stream.resource_path) if p.own_foot_audio.stream else ""
	place(p,Vector3(-9.5,0,6));await step(3);p.play_footstep(true,false)
	var dry_step=str(p.own_foot_audio.stream.resource_path) if p.own_foot_audio.stream else ""
	game.step_volume=0
	check(wet_step.contains("paw_water_") and not dry_step.contains("paw_water_"),"wading plays water footsteps, dry floor the normal ones",wet_step.get_file()+" / "+dry_step.get_file())
	place(p,Vector3(-9.5,0,6));f._process(.01)
	check(not f.in_pool.has(p.pid) and not ring.visible,"out of the water the ring goes")
	# A ramp out of every pool (both characters).
	# (V82: the north ramps moved out to x +-9.5, clear of the water slide's drop)
	var ramps={"main north west":[Vector3(-9.5,-1.5,-8),Vector3(-9.5,-.9,-2.9),Vector3(-9.5,0,2.0)],"main north east":[Vector3(9.5,-1.5,-8),Vector3(9.5,-.9,-2.9),Vector3(9.5,0,2.0)],
		"main south west":[Vector3(-7,-1.5,-10),Vector3(-7,-.9,-15.1),Vector3(-7,0,-20.5)],"main south east":[Vector3(7,-1.5,-10),Vector3(7,-.9,-15.1),Vector3(7,0,-20.5)],
		"hot pool":[Vector3(23.5,-1.5,-21.5),Vector3(23.5,-.9,-16.9),Vector3(23.5,0,-11.5)],"swirl pool":[Vector3(23.5,-1.5,-6.5),Vector3(23.5,-.9,-1.9),Vector3(23.5,0,3.5)],
		"cold pool":[Vector3(0,-1.5,-36.8),Vector3(0,-.9,-32.9),Vector3(0,0,-27.5)]}
	for ch in ["maodie","naifrog"]:
		p.set_character(ch);var stuck=[]
		for k in ramps:
			var path:Array=ramps[k];place(p,path[0]);var ok=await walk(p,path.slice(1),60*10)
			if not ok or p.position.y<-.05:stuck.append("%s at %s"%[k,str(p.position.snapped(Vector3.ONE*.1))])
		check(stuck.is_empty(),"%s walks out of every pool by its ramp"%ch,str(stuck))
	# The park fountain pours into the lagoon between two bridges.
	game.load_map("奶蛙游乐园");game.party.map_changed();f.refresh();await physics_frame;await physics_frame
	s=spout_of("park");land=s.land;var lagoon=f.pool_at(land+Vector3.DOWN*.2)
	var hit=game._ray(land+Vector3.UP*3.0,land+Vector3.DOWN*.1,[])
	check(s.stream!=null and lagoon!=null and str(lagoon.name)=="Lagoon" and hit.is_empty(),"the park fountain pours into the lagoon, clear of the island and bridges","lands %s"%str(land.snapped(Vector3.ONE*.1)))
	# Outside 木头人 the hidden guardian (it waits over the cold pool here) has no collision.
	game.load_map("奶蛙洗浴中心");game.party.map_changed();game.mode=1;game._process(1.0/60)
	var solid=game.guardian_bodies.filter(func(b):return b.collision_layer!=0)
	check(not game.guardian_bodies.is_empty() and solid.is_empty(),"the hidden 木头人 guardian over the cold pool is not solid in other modes","%d bodies, %d solid"%[game.guardian_bodies.size(),solid.size()])
	var fails=results.filter(func(x):return not x.ok)
	FileAccess.open("res://captures/maps_v35/water_v68.json",FileAccess.WRITE).store_string(JSON.stringify(results,"  "))
	print("SPA_WATER_V68 ",results.size()," checks, ",fails.size()," failures")
	game.free();await process_frame;quit()
