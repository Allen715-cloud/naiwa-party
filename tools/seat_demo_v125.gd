extends SceneTree
## V125 demo: 奶蛙 seated in vehicles (scripts/frog_human.gd seat poses) - a 车车爆 race with the real game running
## (bots drive), then the park's bumper car. Record windowed at 1080p (override.cfg), silent:
##   Godot --path . --write-movie x.avi --fixed-fps 30 -s res://tools/seat_demo_v125.gd [-- --part=rally|bumper]
const DT=1.0/30
var game
var r
var cam:Camera3D
var caption:Label
var title:Label
var part=""
var cam_pos=Vector3.ZERO
var cam_look=Vector3.ZERO

func _initialize():run.call_deferred()
func overlay(text:String):
	var layer=CanvasLayer.new();layer.layer=50;root.add_child(layer)
	var font=preload("res://scripts/ui_fonts.gd").weight(800)
	title=Label.new();title.text=text;title.add_theme_font_override("font",font);title.add_theme_font_size_override("font_size",46)
	title.add_theme_color_override("font_outline_color",Color(0,0,0,.75));title.add_theme_constant_override("outline_size",14);title.position=Vector2(56,36);layer.add_child(title)
	caption=Label.new();caption.add_theme_font_override("font",font);caption.add_theme_font_size_override("font_size",40)
	caption.add_theme_color_override("font_color",Color("ffe9a8"));caption.add_theme_color_override("font_outline_color",Color(0,0,0,.75));caption.add_theme_constant_override("outline_size",12);caption.position=Vector2(60,104);layer.add_child(caption)
	var s=root.size.y/1080.0;title.scale=Vector2(s,s);caption.scale=Vector2(s,s);title.position*=s;caption.position*=s
func follow(at:Vector3,look:Vector3,cut:=false,fov:=50.0,ease_pos:=.12):
	if cut or cam_pos==Vector3.ZERO:cam_pos=at;cam_look=look
	cam_pos=cam_pos.lerp(at,ease_pos);cam_look=cam_look.lerp(look,.25 if ease_pos<1.0 else 1.0)
	cam.global_position=cam_pos;cam.look_at(cam_look);cam.fov=fov;cam.current=true
func run():
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--part="):part=a.substr(7)
	AudioServer.set_bus_mute(0,true)
	if part in ["","rally"]:await rally()
	if part in ["","bumper"]:await bumper()
	for i in 10:await process_frame
	print("DEMO_DONE");quit()

# ---------------------------------------------------------------- 车车爆
func rally():
	game=load("res://main.tscn").instantiate();game.selected_character="naifrog";root.add_child(game);game.port=28821;game.host_game(5);game.step_volume=0
	r=game.party.rally
	cam=Camera3D.new();cam.far=1700;game.add_child(cam)
	game.round_modes=[10,1,1,1,1,1,1,1];game.round_maps=[];game.round_number=0
	game._next_round();await physics_frame;game._begin_round();await physics_frame
	for q in game.players.values():
		q.nickname=""
		if q.character_id!="naifrog":q.set_character("naifrog")
	# (as tests/rally_bots_v108.gd: the bots board and drive on their own; the host rides as the passenger)
	var me=game.local_player();var car=r.cars[r.team_for(me.pid)]
	var mate=game.players[car.members[0] if car.members[0]!=me.pid else car.members[1]]
	mate.position=r.spawn_for(mate.pid);r.board(mate,car,"driver");r.board(me,car,"passenger")
	game.ui.hide();game.third_person=true
	overlay("奶蛙 · 坐车姿势  ·  车车爆")
	var model:Node3D=car.node.get_node("Tilt/Model");var body:Node3D=model.find_child("Body",true,false)
	var frames=0
	while r.stage!="race" or game.elapsed-r.stage_at<2.5:
		await process_frame;frames+=1;car.dur=r.DURABILITY;car.flat=-1
		follow(car.node.global_position+Vector3.UP*30,car.node.global_position,true,50)
	print("TRIM_FRAMES ",frames)   # (the boarding wait: cut from the video)
	var t0=game.elapsed
	var shots=[
		[6.5,"主驾驶：坐姿，双手向前握住方向盘（隔着挡风玻璃）","front"],
		[5.5,"主驾驶：侧面","driver_side"],
		[8.0,"主驾驶：双手跟着方向盘转  ·  演示用：隐藏车壳","cut_front"],
		[5.5,"侧面  ·  演示用：隐藏车壳","cut_side"],
		[5.5,"副驾驶：坐姿","passenger_side"],
		[7.0,"副驾驶按 W 探出天窗：正常站姿；按 S 坐回去","stand"],
		[5.0,"后方跟车视角","chase"]]
	for s in shots:
		caption.text=s[1];var kind:String=s[2];var start=game.elapsed;var first=true
		body.visible=not kind.begins_with("cut")
		while game.elapsed-start<float(s[0]):
			await process_frame
			car.dur=r.DURABILITY;car.flat=-1   # (the demo car never breaks down: the driver would get out to repair it)
			for pid in [car.driver,car.passenger]:
				if pid!=0:game.players[pid].laugh_left=0.0   # (other cars' bots laugh, and a laugh is catching: keep this pair plain)
			if kind=="stand":car.standing=game.elapsed-start<4.6
			elif car.passenger!=0:car.standing=false
			var f=r.forward(car.yaw);var rt=Vector3(-f.z,0,f.x);var c:Vector3=car.node.global_position
			var sd=r.seat_point(car,"driver");var sp=r.seat_point(car,"passenger")
			match kind:
				"front":follow(sd+f*10.0+rt*.4+Vector3.UP*2.1,sd+Vector3.UP*1.6+rt*.9,first,30,1.0)
				"driver_side":follow(sd-rt*4.4+f*1.4+Vector3.UP*2.2,sd+Vector3.UP*1.4+f*.4,first,50,1.0)
				"cut_front":follow(sd+f*4.6-rt*1.4+Vector3.UP*2.4,sd+Vector3.UP*1.2+f*.5+rt*.5,first,50,1.0)
				"cut_side":follow(sd-rt*5.0+f*1.0+Vector3.UP*2.0,sd+Vector3.UP*1.2+f*.6+rt*.6,first,50,1.0)
				"passenger_side":follow(sp+rt*5.2+f*1.6+Vector3.UP*2.2,sp+Vector3.UP*1.4+f*.4,first,48,1.0)
				"stand":follow(c+rt*12.5+f*4.0+Vector3.UP*4.6,c+Vector3.UP*3.9,first,48,1.0)
				"chase":follow(c-f*15.0+Vector3.UP*6.0,c+f*6.0+Vector3.UP*1.5,first,55,.15)
			first=false
	body.visible=true
	print("RALLY part ",snappedf(game.elapsed-t0,.1)," s, car progress ",snappedf(car.d,1))
	game.leave_game();game.queue_free();await process_frame;await process_frame
	cam_pos=Vector3.ZERO

# ---------------------------------------------------------------- the park's bumper car (the demo harness: the game's own loop off)
var p
func step(wish:Vector2):
	await physics_frame
	p.wish=wish;p.simulate(DT,true);game.elapsed+=DT;game.attractions.tick(DT)
	p.animate(DT,true,true,game.mode,false,0)
	await process_frame
func bumper():
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28822;game.host_game(0);game.step_volume=0
	game.set_process(false);game.set_physics_process(false);game.set_process_unhandled_input(false)
	game.ui.hide();game.phase="playing";game.guardian.hide();game.lamp.hide()
	for n in game.redlight_props:n.hide()
	game.load_map("奶蛙游乐园")
	game.attractions.refresh();game.arcade.refresh();game.arena_features.refresh();game.party.map_changed()
	game.mode=9;game.light_state=0;game.apply_graphics(2);game.third_person=true
	var d=game.party.dark;d.lights_on=true;d.set_process(false);d.torch.visible=false;d.lightning.visible=false
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_ULTRA)
	for i in 6:await physics_frame
	cam=game.camera;game.camera.far=160
	if title==null:overlay("")
	title.text="奶蛙 · 坐车姿势  ·  碰碰车"
	p=game.local_player();p.alive=true;p.nickname=""
	if p.character_id!="naifrog":p.set_character("naifrog")
	var b=game.attractions.bumper;var car=b.cars[0];var n:Node3D=car.node
	# walk up, get in (E), drive round the rink, get out
	var home=n.global_position;var fx=n.global_basis.x;var rz=n.global_basis.z
	p.position=home-rz*2.5+Vector3.UP*.1;p.yaw=atan2(-rz.x,-rz.z);p.look_ready=false;p.velocity=Vector3.ZERO   # (within bumper_cars.interact's 3 units)
	caption.text="按 E 坐进碰碰车：坐姿，双手握方向盘"
	for i in int(1.2/DT):await step(Vector2.ZERO);follow(home-rz*6.5+fx*2.5+Vector3.UP*2.8,home+Vector3.UP*1.6,i==0,48)
	b.interact(p)
	print("BUMPER boarded ",not b.driving(p).is_empty())
	for i in int(3.3/DT):await step(Vector2.ZERO);follow(home-rz*6.0+fx*3.0+Vector3.UP*2.8,home+Vector3.UP*1.8,false,48)
	caption.text="正面"
	for i in int(3.5/DT):await step(Vector2.ZERO);follow(home+fx*5.0-rz*1.2+Vector3.UP*2.8,home+Vector3.UP*2.0,i==0,46)
	caption.text="开车绕场（W 朝看的方向开）"
	var turn=0.0
	for i in int(9.0/DT):
		turn+=DT*1.8;p.yaw=atan2(-fx.x,-fx.z)+turn;car.hits=0   # (the car steers toward where you look; no crash count in the demo)
		await step(Vector2(0,-.45))
		var at=n.global_position;var f=n.global_basis.x;var side=n.global_basis.z
		follow(at-side*5.6+f*2.2+Vector3.UP*2.6,at+Vector3.UP*1.8,i==0,50,.12)
	caption.text="再按 E 下车：回到站姿"
	# (from over the rink's middle, toward the car: the camera stays inside the rink, clear of the buildings round it)
	var mid:Vector3=b.rink.global_position+Vector3.UP*5.5
	var away:Vector3=(mid-n.global_position)*Vector3(1,0,1);away=away.normalized() if away.length()>.5 else n.global_basis.x
	var spot:Vector3=n.global_position+away*7.0+Vector3.UP*4.2
	for i in int(1.2/DT):await step(Vector2.ZERO);follow(spot,n.global_position+Vector3.UP*1.5,i==0,46,.2)
	b.interact(p)
	for i in int(2.6/DT):await step(Vector2.ZERO);follow(spot,(n.global_position+p.position)*.5+Vector3.UP*1.5,false,46,.2)
	game.leave_game();game.queue_free();await process_frame;await process_frame
