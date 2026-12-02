extends SceneTree
## V125: the seated 奶蛙 - driver (hands on the wheel) and passenger in each of the five 车车爆 cars, the passenger
## standing up through the sunroof, and the park's bumper car. Windowed:
##   Godot --path . -s res://tests/seat_shots_v125.gd -- [--only=rally,bumper] [--cut]
## --cut also hides each car's body (the cabin seen through). -> captures/v125/*.png, plus numbers:
## MISS = how far each fist falls short of its grip on the wheel (world units; 0 = on the rim).
var game
var r
var cam:Camera3D
var only=[]
var cut=false
var who="naifrog"   # --char=maodie: the cat in the same seats (it must still fit)
var out="res://captures/v125"
func _initialize():run.call_deferred()
func shot(name:String,frames:=6):
	for i in frames:await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png"%[out,name]);print("SHOT ",name)
func want(k:String)->bool:return only.is_empty() or k in only
func view(at:Vector3,look:Vector3,fov:=50.0):cam.global_position=at;cam.look_at(look);cam.fov=fov;cam.current=true
func frog(p):
	if p.character_id!=who:p.set_character(who)
func misses(p)->String:
	var h=p.laugh_pose.human
	if h==null:return "(no hands to check)"
	return "R hand %.3f  L hand %.3f"%[float(h.probe.get("missL",-1))*p.body_scale(),float(h.probe.get("missR",-1))*p.body_scale()]
func run():
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):only=Array(a.substr(7).split(","))
		if a=="--cut":cut=true
		if a.begins_with("--char="):who=a.substr(7);out+="_"+who
	DisplayServer.window_set_size(Vector2i(1440,900))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	if want("rally"):await rally()
	if want("bumper"):await bumper()
	print("SEAT_SHOTS_DONE");quit()
func rally():
	game=load("res://main.tscn").instantiate();game.selected_character="naifrog";root.add_child(game);game.port=28812;game.host_game(9);game.step_volume=0
	r=game.party.rally
	cam=Camera3D.new();cam.far=1700;game.add_child(cam)
	game.round_modes=[10,1,1,1,1,1,1,1];game.round_maps=[];game.round_number=0
	game._next_round();await physics_frame;game._begin_round();await physics_frame
	for p in game.players.values():p.bot=false;p.last_input=1e9;frog(p)
	for car in r.cars:
		for k in car.members.size():
			var p=game.players[car.members[k]];p.position=r.spawn_for(p.pid);r.board(p,car,"driver" if k==0 else "passenger")
	game.ui.hide();game.third_person=true
	for i in 60:await physics_frame
	for car in r.cars:
		var drv=game.players[car.driver];var pas=game.players[car.passenger]
		print("CAR ",car.model," driver MISS ",misses(drv))
		var model:Node3D=car.node.get_node("Tilt/Model");var md=model.find_child("SeatDriver",true,false);var ms=model.find_child("Sunroof",true,false);var mw=model.find_child("SteeringWheel",true,false)
		var h=drv.laugh_pose.human
		if h:print("  cabin: roof %.2f over the seat marker; wheel %.2f ahead, %.2f up; frog head top %.2f up, shoulders %.2f up %.2f ahead"%[ms.position.y-md.position.y,-(mw.position.z-md.position.z),mw.position.y-md.position.y,
			(model.global_transform.affine_inverse()*(h.sk.global_transform*(h.head_xf.origin+Vector3(0,.30,0)))).y-md.position.y,
			(model.global_transform.affine_inverse()*(h.sk.global_transform*h.hands.L.shoulder)).y-md.position.y,-((model.global_transform.affine_inverse()*(h.sk.global_transform*h.hands.L.shoulder)).z-md.position.z)])
		var f=r.forward(car.yaw);var rt=Vector3(-f.z,0,f.x);var sd=r.seat_point(car,"driver");var sp=r.seat_point(car,"passenger")
		for other in r.cars:   # (the grid packs the cars side by side: show one at a time)
			other.node.visible=other==car
			for pid in [other.driver,other.passenger]:
				if pid!=0:game.players[pid].visible=other==car
		var body=car.node.get_node("Tilt/Model").find_child("Body",true,false)
		for c in ([false,true] if cut else [false]):
			if body:body.visible=not c
			var tag="_cut" if c else ""
			# driver side (left), level with the seat; three-quarter front; passenger side; inside, from behind the passenger
			view(sd-rt*6.0+f*1.0+Vector3.UP*2.2,sd+Vector3.UP*1.3+f*.5,44);await shot("%s_driver_side%s"%[car.model,tag])
			view(sd+f*7.0-rt*3.0+Vector3.UP*2.8,sd+Vector3.UP*1.3+rt*.8,44);await shot("%s_front%s"%[car.model,tag])
			view(sp+rt*6.0+f*1.0+Vector3.UP*2.2,sp+Vector3.UP*1.3+f*.5,44);await shot("%s_passenger_side%s"%[car.model,tag])
			if c:view(sp+Vector3.UP*3.4-f*2.4+rt*.6,sd+Vector3.UP*1.1+f*1.0,58);await shot("%s_inside_cut"%car.model)
			else:view(sd-rt*4.0+f*1.6+Vector3.UP*2.2,sd+Vector3.UP*2.0,40);await shot("%s_head_roof"%car.model)   # (the head under the roof, through the side glass)
		if body:body.visible=true
	for other in r.cars:
		other.node.visible=true
		for pid in [other.driver,other.passenger]:
			if pid!=0:game.players[pid].visible=true
	for car in r.cars:
		car.node.visible=car==r.cars[0]
		for pid in [car.driver,car.passenger]:
			if pid!=0:game.players[pid].visible=car==r.cars[0]
	# steering: the wheel turns and the fists go with it
	var car0=r.cars[0];var d0=game.players[car0.driver]
	var f0=r.forward(car0.yaw);var rt0=Vector3(-f0.z,0,f0.x);var s0=r.seat_point(car0,"driver")
	var body0=car0.node.get_node("Tilt/Model").find_child("Body",true,false);body0.visible=false
	for st in [-1.0,-.5,.5,1.0]:
		car0.steer=st
		for i in 4:await physics_frame
		car0.steer=st
		view(s0+f0*5.0-rt0*1.2+Vector3.UP*2.3,s0+Vector3.UP*1.2+f0*.6,44);await shot("steer_%+.1f"%st,2)
		print("STEER ",st," MISS ",misses(d0))
	car0.steer=0.0;body0.visible=true
	# the passenger stands up through the sunroof, then sits again
	car0.standing=true
	for i in 30:await physics_frame
	var su=r.seat_point(car0,"standing")
	view(su+rt0*9+f0*5+Vector3.UP*2.4,su+Vector3.UP*1.4,46);await shot("standing")
	car0.standing=false
	for i in 30:await physics_frame
	# the laugh, seated
	d0.laugh_left=3.0;game.players[car0.passenger].laugh_left=3.0
	for k in 6:
		for i in 14:await physics_frame
		view(s0+f0*7.0+rt0*1.5+Vector3.UP*2.6,s0+Vector3.UP*1.7+rt0*1.0,44);await shot("laugh_seated_%d"%k,1)
	body0.visible=false
	for k in 4:
		for i in 14:await physics_frame
		view(s0-rt0*6.0+f0*1.0+Vector3.UP*2.2,s0+Vector3.UP*1.3+f0*.5+rt0*1.0,44);await shot("laugh_seated_cut_%d"%k,1)
	body0.visible=true
	d0.laugh_left=0;game.players[car0.passenger].laugh_left=0
	game.leave_game();game.queue_free();await process_frame;await process_frame
var p
func step(wish:Vector2):
	## (the park harness of tools/frog_human_demo_v124.gd: the game's own loop is off, the player is stepped here)
	await physics_frame
	p.wish=wish;p.simulate(1.0/60,true);game.elapsed+=1.0/60;game.attractions.tick(1.0/60)
	p.animate(1.0/60,true,true,game.mode,false,0)
	await process_frame
func bumper():
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28813;game.host_game(0);game.step_volume=0
	game.set_process(false);game.set_physics_process(false);game.set_process_unhandled_input(false)
	game.ui.hide();game.phase="playing";game.guardian.hide();game.lamp.hide()
	for n in game.redlight_props:n.hide()
	game.load_map("奶蛙游乐园")
	game.attractions.refresh();game.arcade.refresh();game.arena_features.refresh();game.party.map_changed()
	game.mode=9;game.light_state=0;game.apply_graphics(2);game.third_person=true
	var d=game.party.dark;d.lights_on=true;d.set_process(false);d.torch.visible=false;d.lightning.visible=false
	for i in 6:await physics_frame
	cam=game.camera
	p=game.local_player();p.alive=true;p.nickname="";frog(p)
	var b=game.attractions.bumper
	if b.cars.is_empty():print("NO BUMPER CARS");return
	var car=b.cars[0]
	p.position=car.node.global_position+Vector3.UP*.2;b.interact(p)
	for i in 40:await step(Vector2.ZERO)
	print("BUMPER driver MISS ",misses(p))
	var n:Node3D=car.node;var f=n.global_basis.x;var rt=n.global_basis.z
	var at=n.global_position
	for v in [["side",-rt*5.0+Vector3.UP*2.2],["front",f*5.0-rt*1.6+Vector3.UP*2.6],["other_side",rt*5.0+f*1.2+Vector3.UP*2.2],["above",-f*2.2+Vector3.UP*4.6]]:
		for i in 2:await step(Vector2.ZERO)
		view(at+v[1],at+Vector3.UP*1.7+f*.3,46);await shot("bumper_"+v[0],2)
	# driving round the rink (W toward where it looks)
	for i in 90:await step(Vector2(0,-1))
	at=n.global_position;f=n.global_basis.x;rt=n.global_basis.z
	view(at-rt*5.5+f*2.0+Vector3.UP*2.4,at+Vector3.UP*1.6,50);await shot("bumper_driving",2)
	print("BUMPER driving MISS ",misses(p))
	game.leave_game();game.queue_free();await process_frame;await process_frame
