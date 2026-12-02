extends SceneTree
## V39 攀登顶峰 (island) in 涨潮 mode: spawns on the beach, ladders, the tide's reach (summit
## survives, tier 5 floods at the end), swim rings float up, the sea surface covers the lagoon.
var game
var p
var results=[]
func _initialize():run.call_deferred()
func check(ok,label,data=""):
	results.append({"ok":ok,"label":label,"data":str(data)});print("SUMMIT ",("PASS " if ok else "FAIL "),label," ",data)
func step(n):
	for i in n:await physics_frame;p.simulate(1.0/60,true)
func reset(pos):
	p.alive=true;p.finished=false;p.position=pos+Vector3.UP*.05;p.velocity=Vector3.ZERO;p.push=Vector3.ZERO;p.wish=Vector2.ZERO;p.sprint=false;p.crouch_wish=false;p.crouching=false;p.apply_body();p.jump_queued=false;p.carry_kind=0;p.collision_layer=2;p.revive_grace=0
	await step(4)
func clear_at(pos)->bool:
	var q=PhysicsShapeQueryParameters3D.new();var s=CapsuleShape3D.new();s.radius=.47;s.height=2.98;q.shape=s;q.transform=Transform3D(Basis.IDENTITY,pos+Vector3.UP*1.55);q.collision_mask=1
	return game.room.get_world_3d().direct_space_state.intersect_shape(q,1).is_empty()
func run():
	Engine.physics_ticks_per_second=240;Engine.time_scale=4.0
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28366;game.host_game(0);game.set_process(false);game.set_physics_process(false);game.ui.hide();game.step_volume=0
	game.party.set_process(false);game.vfx.set_process(false);p=game.local_player();p.set_character("maodie")
	game.mode=4;game.load_map("攀登顶峰");game.attractions.refresh();game.arena_features.refresh();game.party.map_changed();game.party.reset();game.phase="playing";game.duration=120;game.time_left=120
	await physics_frame;await physics_frame
	# Tide spawns (main.gd spawn_at) stand on clear beach.
	var bad=[]
	for i in 12:
		var s=game.spawn_at(i,-1)
		var hit=game.room.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(s+Vector3.UP*.3,s-Vector3.UP*.4,1))
		if not clear_at(s) or hit.is_empty():bad.append(i)
	check(bad.is_empty(),"12 tide spawns on clear beach","bad=%s"%[bad])
	# Ladder: push toward the face from the ledge, end up on the next tier.
	var ladder=game.room.get_node("Furniture").find_children("wood_ladder*","",false,false)[0]
	await reset(ladder.to_global(Vector3(0,0,1.2)))
	var start_y=p.position.y
	for i in 150:
		var d=ladder.global_position-p.position;p.yaw=atan2(-d.x,-d.z);p.wish=Vector2(0,-1);await step(1)
		if p.position.y>start_y+5.3 and p.grounded:break
	p.wish=Vector2.ZERO
	check(p.position.y>start_y+5.2,"ladder climbs one tier (5.4)","from %.1f to %.2f"%[start_y,p.position.y])
	# Tide: final water level and who survives it.
	var final=game.party.tide_target(.99999)
	var summit_floor=32.4;var tier5=27.0
	check(summit_floor+p.eye_height()>final+1.5,"summit stays above the highest tide","water %.1f, eyes at %.1f"%[final,summit_floor+p.eye_height()])
	var frog_eye=0.0
	p.set_character("naifrog");frog_eye=p.eye_height();p.set_character("maodie")
	check(tier5+p.eye_height()<final and tier5+frog_eye<final,"tier 5 floods at the end (only the summit is safe)","cat eyes %.2f, frog eyes %.2f, water %.1f"%[tier5+p.eye_height(),tier5+frog_eye,final])
	# Swim rings rise with the water.
	game.time_left=game.duration*(1-.35);game.party.tide_tick(.1)
	var rings=[];var lifted=0
	for key in game.party.platforms:
		var n=game.party.platforms[key]
		if n.get_meta("platform_kind")=="float":rings.append(n);if n.position.y>game.party.platform_origins[key].y+3:lifted+=1
	check(rings.size()==4 and lifted==4,"swim rings float up with the tide","rings=%d lifted=%d water=%.1f"%[rings.size(),lifted,game.party.water_level])
	# The tide surface covers the whole lagoon (not just a 40 x 52 hall).
	game.party.sync_visuals()
	var size=game.party.water.mesh.size
	check(size.x>=120 and size.y>=120,"tide surface covers the sea","plane %s"%size)
	# Drowning at the bottom once the water is up, survival on the summit.
	await reset(Vector3(0,0,20));game.time_left=game.duration*.6
	for i in 120:
		game.party.tide_tick(1.0/60);await physics_frame
	check(not p.alive,"a player left on the beach drowns","water %.1f"%game.party.water_level)
	await reset(Vector3(0,summit_floor,-31.0));game.time_left=0.01
	for i in 120:
		game.party.tide_tick(1.0/60);await physics_frame
	check(p.alive,"a player on the summit survives the final tide","water %.1f y %.1f"%[game.party.water_level,p.position.y])
	var fails=results.filter(func(r):return not r.ok)
	FileAccess.open("res://captures/maps_v35/summit_v39.json",FileAccess.WRITE).store_string(JSON.stringify(results,"  "))
	print("SUMMIT_V39 ",results.size()," checks, ",fails.size()," failures")
	game.free();await process_frame;quit()
