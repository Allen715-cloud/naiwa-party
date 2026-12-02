extends SceneTree
## V79 电玩城: basketballs and claw prizes pop out quicker and harder; a basketball can be picked up (E) and
## thrown (left click) to knock someone back, and it bounces; the VR ride's rope stops you; you walk straight
## onto a jump pad and it launches you. Screenshots of the reworked machines. Run windowed.
var game
var p
var results=[]
func _initialize():run.call_deferred()
func check(ok,label,data=""):
	results.append({"ok":ok,"label":label,"data":str(data)});print("ARCADE79 ",("PASS " if ok else "FAIL "),label," ",data)
func step(n:int):
	for i in n:
		game.elapsed+=1.0/60;game.arcade.tick(1.0/60);game.attractions.tick(1.0/60)
		for q in game.players.values():q.simulate(1.0/60,true)
		await physics_frame
func shot(name,at:Vector3,look:Vector3):
	game.camera.global_position=at;game.camera.look_at(look)
	for i in 3:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://captures/v79/%s.png"%name)
func machine(kind)->Dictionary:
	for m in game.arcade.machines.values():
		if m.kind==kind:return m
	return {}
func place(q,at:Vector3,yaw:=0.0):
	q.position=at;q.velocity=Vector3.ZERO;q.push=Vector3.ZERO;q.yaw=yaw;q.alive=true;q.collision_layer=2
func run():
	Engine.physics_ticks_per_second=60
	root.size=Vector2i(1440,900);DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://captures/v79"))
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28570;game.host_game(0);game.set_physics_process(false);game.set_process(false);game.ui.hide();game.step_volume=0;game.apply_graphics(2)
	for prop in game.redlight_props:prop.visible=false
	game.guardian.visible=false
	game.mode=3;game.phase="playing";game.load_map("电玩城");game.attractions.refresh();game.arena_features.refresh();game.arcade.refresh();await physics_frame
	p=game.local_player();p.set_character("maodie");place(p,Vector3(0,.06,30))
	var a=game.arcade
	# Screenshots of the reworked pieces.
	var hoops=machine("hoops");var claw=machine("claw");var crane=machine("crane")
	await shot("hoops",hoops.node.to_global(Vector3(3,6,12)),hoops.node.to_global(Vector3(0,3,0)))
	await shot("claw",claw.node.to_global(Vector3(1.5,5,5.5)),claw.node.to_global(Vector3(0,4,0)))
	await shot("giant_crane",crane.node.to_global(Vector3(0,6.5,9.5)),crane.node.to_global(Vector3(0,1.2,-1)))
	var vr=null
	for n in game.room.find_children("*","Node3D",true,false):
		if n.has_meta("carousel"):vr=n
	await shot("vr_ride",vr.to_global(Vector3(9,6,9)),vr.to_global(Vector3(0,2,0)))
	# Hoops: quicker and harder.
	var c=game.arcade.control_of(hoops.node);place(p,c.global_position-Vector3.UP*1.9+hoops.node.global_basis.z*.6)
	await step(2);a.start_cycle(game.room.get_path_to(hoops.node).get_concatenated_names() if false else str(game.room.get_path_to(hoops.node)),p.pid)
	var fastest=0.0
	for i in 96:
		await step(1)
		for b in a.balls.values():fastest=maxf(fastest,Vector2(b.v.x,b.v.z).length())
	var made=a.balls.values().filter(func(b):return b.kind=="basket").size()
	check(made>=5 and fastest>=10.0,"the basketball machine pops balls out quicker and harder (was 3 in 1.6 s at 6.5)","%d in 1.6 s, fastest %.1f"%[made,fastest])
	await shot("hoops_balls",hoops.node.to_global(Vector3(3,6,12)),hoops.node.to_global(Vector3(0,2,4)))
	var claw_key=str(game.room.get_path_to(claw.node));a.cycles.erase(claw_key);var before=a.balls.size();a.start_cycle(claw_key,p.pid);var claw_fast=0.0
	for i in 50:
		await step(1)
		for b in a.balls.values():
			if b.kind=="prize":claw_fast=maxf(claw_fast,b.v.length())
	check(a.balls.size()-before>=3 and claw_fast>=12.0,"the claw machine fires its prizes quicker and harder","fastest %.1f"%claw_fast)
	# Pick a basketball up and throw it at someone.
	a.cycles.clear()
	for id in a.balls.keys():a.balls[id].node.queue_free();a.balls.erase(id)
	var spot=Vector3(-14,.06,24)
	place(p,spot,0.0);await step(3)
	a.next_ball+=1;var lying=a.next_ball;a.new_ball(lying,spot+Vector3(0,.5,-1.2),Vector3.ZERO,0,"basket");await step(20)
	var picked=a.interact(p)
	check(picked and a.held.has(p.pid) and not a.balls.has(lying),"E next to a basketball picks it up")
	var other=game._add_player(-80,"靶子",true,"naifrog");place(other,spot+Vector3(0,0,-8));await step(3)
	var start=other.position;p.pitch=.05
	game._action(p.pid,"primary",0.0,.05)
	var moved=0.0
	for i in 90:
		await step(1);moved=maxf(moved,other.position.distance_to(start))
	check(not a.held.has(p.pid) and moved>1.5 and a.throws==1,"left click throws it; a hit knocks the other player back","knocked %.1f"%moved)
	# It bounces.
	for id in a.balls.keys():a.balls[id].node.queue_free();a.balls.erase(id)
	a.next_ball+=1;var bid=a.next_ball;a.new_ball(bid,spot+Vector3(4,5,0),Vector3.ZERO,0,"basket")
	var low=99.0;var rebound=0.0;var hit_floor=false
	for i in 120:
		await step(1)
		if not a.balls.has(bid):break
		var y=a.balls[bid].node.position.y
		if hit_floor:rebound=maxf(rebound,y-low)
		elif a.balls[bid].v.y>0:hit_floor=true
		low=minf(low,y)
	check(hit_floor and rebound>.8,"a basketball bounces","rebound %.2f"%rebound)
	# The VR ride's rope is a real barrier.
	var out=vr.to_global(Vector3(0,0,8.6));out.y=.06   # between posts (the entrances are at local +-x)
	var inward=(vr.global_position-out);inward.y=0;inward=inward.normalized()
	place(p,out,atan2(-inward.x,-inward.z));p.wish=Vector2(0,-1)
	for i in 120:await step(1)
	p.wish=Vector2.ZERO
	var r=Vector2(p.position.x-vr.global_position.x,p.position.z-vr.global_position.z).length()
	check(r>6.8,"the VR ride's neon rope stops you (no walking through between the posts)","stopped at radius %.2f"%r)
	# Walk onto a jump pad (no jump) and it launches you.
	var pad:Node3D=game.attractions.pads[0];var from=pad.global_position+Vector3(0,0,4.0);from.y=.06
	place(p,from,0.0);p.wish=Vector2(0,-1);var launched=false
	for i in 120:
		await step(1)
		if game.attractions.flights.has(p.pid):launched=true;break
	p.wish=Vector2.ZERO
	check(launched,"walking onto a jump pad launches you - no hop needed")
	await shot("jump_pad",pad.global_position+Vector3(3,3,4),pad.global_position)
	game._remove_player(-80)
	var fails=results.filter(func(x):return not x.ok)
	FileAccess.open("res://captures/maps_v35/arcade_v79.json",FileAccess.WRITE).store_string(JSON.stringify(results,"  "))
	print("ARCADE_V79 ",results.size()," checks, ",fails.size()," failures")
	game.free();await process_frame;quit()
