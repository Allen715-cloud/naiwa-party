extends SceneTree
## V38 电玩城 / 通宵网吧 facilities with the real player body and the host-side machine code.
var game
var p
var results=[]
func _initialize():run.call_deferred()
func check(ok,label,data=""):
	results.append({"ok":ok,"label":label,"data":str(data)});print("FACILITY ",("PASS " if ok else "FAIL "),label," ",data)
func step(n,ride=false):
	for i in n:
		game.elapsed+=1.0/60
		if ride:game.attractions.tick(1.0/60)
		game.arcade.tick(1.0/60)
		await physics_frame;p.simulate(1.0/60,true)
func reset(pos):
	p.alive=true;p.finished=false;p.position=pos+Vector3.UP*.05;p.velocity=Vector3.ZERO;p.push=Vector3.ZERO;p.wish=Vector2.ZERO;p.sprint=false;p.crouch_wish=false;p.crouching=false;p.apply_body();p.jump_queued=false;p.carry_kind=0;p.collision_layer=2;p.laugh_left=0
	game.attractions.flights.clear();game.attractions.launch_until.clear();p.floor_snap_length=.2
	await step(4)
func face(target:Vector3):
	var d=target-p.position;p.yaw=atan2(-d.x,-d.z);p.wish=Vector2(0,-1)
func find(key):return game.room.get_node("Furniture").find_children(key+"*","",false,false)
func run():
	Engine.physics_ticks_per_second=240;Engine.time_scale=4.0
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28388;game.host_game(0);game.set_process(false);game.set_physics_process(false);game.phase="playing";game.mode=3;game.ui.hide();game.step_volume=0
	game.party.set_process(false);game.vfx.set_process(false);game.arena_features.set_process(false);p=game.local_player();p.set_character("maodie")
	game.load_map("电玩城");game.attractions.refresh();game.arcade.refresh();game.elapsed=10;await physics_frame;await physics_frame
	var kinds={}
	for m in game.arcade.machines.values():kinds[m.kind]=kinds.get(m.kind,0)+1
	check(kinds.get("claw",0)==20 and kinds.get("hockey",0)==2 and kinds.get("dance",0)==2,"arcade machines registered (V65 hall)",kinds)
	check(game.arena_half.x>23 and game.finish_z<-25,"map size follows the layout","half=%s finish=%.1f"%[game.arena_half,game.finish_z])
	# Claw machine: press E in front, prize balls fly out into the hall.
	var claw=find("claw_machine")[0];var control=claw.get_node("Control")
	await reset(Vector3(control.global_position.x,0,control.global_position.z)+claw.global_basis*Vector3(0,0,1.1))
	var used=game.arcade.interact(p)
	await reset(claw.to_global(Vector3(0,0,8)))
	await step(90)
	check(used and game.arcade.balls.size()>=2,"claw machine fires prize balls","balls=%d"%game.arcade.balls.size())
	# Air hockey: the puck runs across the table after E.
	var table=find("hockey_table")[0];var key=str(game.room.get_path_to(table))
	await reset(table.to_global(Vector3(-6.6,0,0)))
	used=game.arcade.interact(p);var puck=game.arcade.machines[key].puck;var before=puck.position
	await step(60)
	check(used and puck.position.distance_to(before)>1.0,"air-hockey puck moves","moved=%.2f"%puck.position.distance_to(before))
	# Jump pads launch the player well above a jump.
	var pad=find("jump_pad")[0]
	await reset(pad.to_global(Vector3(0,.32,0)));p.look_yaw=0;p.look_ready=true
	var peak=0.0
	for i in 120:
		await step(1);peak=maxf(peak,p.position.y)
	check(peak>5.0,"neon jump pad launches","peak=%.2f"%peak)
	# VR pod ride carries a rider.
	var vr=find("vr_ride")[0];var deck=vr.get_node("Deck");game.elapsed=0;game.attractions.tick(0)
	var seat=Vector3.ZERO
	for c in deck.get_children():
		# V79: the seats are boxes now (motion seat blocks at radius 3.5).
		if c is CollisionShape3D and c.shape is BoxShape3D and Vector2(c.position.x,c.position.z).length()>2.5 and c.shape.size.y<2.0:seat=c.global_position+Vector3.UP*c.shape.size.y/2;break
	await reset(seat);var start=p.position
	await step(150,true)
	check(p.position.distance_to(start)>1.5 and p.position.y>seat.y-.3,"VR pods carry a rider","moved=%.2f"%p.position.distance_to(start))
	# Basketball machine: walk up the ball lane to stand under the hoop.
	var lane=find("basketball_machine")[0]
	await reset(lane.to_global(Vector3(0,2.45,2.6)))
	var hoop=lane.to_global(Vector3(0,4,-4.0))
	for i in 240:
		face(hoop);await step(1)
		if lane.to_local(p.position).z<-3.6:break
	check(p.position.y>3.7,"basketball lane walks up to the hoop","y=%.2f local=%s"%[p.position.y,lane.to_local(p.position)])
	# 通宵网吧: drinks in the open chiller can be drunk.
	game.load_map("通宵网吧");game.attractions.refresh();game.arcade.refresh();await physics_frame
	check(game.attractions.bottles.size()==12,"net cafe chiller has twelve drinks","bottles=%d"%game.attractions.bottles.size())
	var fridge=find("drink_fridge")[0];var drank=false
	for x in [-1.5,0.0,1.5]:
		await reset(fridge.to_global(Vector3(x,0,2.0)))
		if game.attractions.interact(p):drank=true;break
	check(drank,"a drink can be reached and drunk")
	var fails=results.filter(func(r):return not r.ok)
	FileAccess.open("res://captures/maps_v35/arcade_cafe.json",FileAccess.WRITE).store_string(JSON.stringify(results,"  "))
	print("ARCADE_CAFE_V38 ",results.size()," checks, ",fails.size()," failures")
	game.free();await process_frame;quit()
