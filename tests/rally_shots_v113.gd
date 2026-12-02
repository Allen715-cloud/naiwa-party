extends SceneTree
## V113 车车爆 shots (windowed): guardrails on the switchbacks, the oil slick with its fallen drum, a big rolling rock,
## the crew tents by the finish, the seat chooser and the hold-E repair banner. -> captures/v113/*.png
var game
var r
var tr
var cam:Camera3D
func _initialize():run.call_deferred()
func shot(name:String,frames:=8):
	for i in frames:await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("res://captures/v113/%s.png"%name);print("SHOT ",name)
func wait(seconds:float):
	var t=game.elapsed
	while game.elapsed-t<seconds:await physics_frame
func park(car,i:int,lane:=0.0):
	var h=r.heading(i);var side=Vector3(-h.z,0,h.x)
	car.pos=r.line[i]+side*lane+Vector3.UP*.4;car.yaw=r.yaw_of(h);car.vel=Vector3.ZERO;car.speed=0.0;car.i=i;car.d=r.dist[i];car.dur=20;car.flat=-1;car.lost=0.0
	car.node.global_position=car.pos;car.node.rotation.y=car.yaw
func own(at:Vector3,look:Vector3,fov:=60.0):cam.global_position=at;cam.look_at(look);cam.fov=fov;cam.current=true
func at_d(d:float,lane:=0.0,up:=0.0)->Vector3:
	var i=r.index_at(d);var h=r.heading(i);return r.line[i]+Vector3(-h.z,0,h.x)*lane+Vector3.UP*up
func ground(p:Vector3)->Vector3:
	var g=game._ray(p+Vector3.UP*200,p+Vector3.DOWN*200);return Vector3(p.x,g.position.y if g else p.y,p.z)
func run():
	DisplayServer.window_set_size(Vector2i(1440,900))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://captures/v113"))
	game=load("res://main.tscn").instantiate();game.selected_character="naifrog";root.add_child(game);game.port=28796;game.host_game(11);game.step_volume=0
	r=game.party.rally;tr=r.traps
	cam=Camera3D.new();cam.far=1700;game.add_child(cam)
	game.round_modes=[10,1,1,1,1,1,1,1];game.round_maps=[];game.round_number=0
	game._next_round();await physics_frame;game._begin_round();await physics_frame
	for p in game.players.values():p.bot=false;p.last_input=1e9
	for car in r.cars:
		for pid in car.members:game.players[pid].position=r.spawn_for(pid);r.board(game.players[pid],car)
	game.ui.hide();await wait(1.0)
	r.stage="race";r.stage_at=game.elapsed-10;tr.next_rock=game.elapsed+1e6
	for car in r.cars:park(car,r.index_at(10.0+r.cars.find(car)*20.0),0.0)
	# guardrails on the switchbacks
	var car0=r.cars[0]
	park(car0,r.index_at(2830.0),r.lane_x(4))
	own(at_d(2780.0,-4.0,9.0),at_d(2870.0,8.0,1.0),62);await shot("rails_switchback")
	own(at_d(2900.0,-30.0,30.0),at_d(2900.0,30.0,0.0),60);await shot("rails_above")
	# the oil slick and its drum
	var D=r.start_d+700.0
	for dd in range(int(r.start_d)+400,int(r.finish_d)-400,10):
		var a0=r.yaw_of(r.heading(r.index_at(dd-60.0)));var a1=r.yaw_of(r.heading(r.index_at(dd+30.0)))
		if absf(angle_difference(a0,a1))<.02:D=float(dd);break
	var saved=tr.haz.duplicate(true)
	tr.haz=[{"k":"oil","d":D,"lane":2,"down":0.0},{"k":"mound","d":D+40.0,"lane":4,"down":0.0}]
	await wait(.3)
	own(at_d(D+14.0,r.lane_x(2)+5.0,4.0),at_d(D,r.lane_x(2),.3),55);await shot("oil_drum")
	own(at_d(D+40.0,r.lane_x(2)-2.0,7.0),at_d(D,r.lane_x(2),0.0),55);await shot("oil_drum_far")
	tr.haz=saved
	# a big rock rolling down
	var ri=tr.rock_idx[int(tr.rock_idx.size()/2)];park(car0,ri,r.lane_x(2));var rh=r.heading(ri);var up_side=Vector3(-rh.z,0,rh.x)*tr.side_up(ri)
	var start=ground(car0.pos+up_side*30.0)
	tr.rocks=[{"id":901,"p":start+Vector3.UP*tr.ROCK_R+rh*12,"v":-up_side*25.0,"t":0.0,"hit":{},"floor":car0.pos.y}]
	own(car0.pos-up_side*30+Vector3.UP*10-rh*18,car0.pos+up_side*12+Vector3.UP*3,62)
	await wait(.35)
	await shot("rock_big",1)
	tr.rocks.clear()
	# crew tents by the finish (no yurts)
	own(ground(Vector3(-448,0,-232))+Vector3.UP*7,ground(Vector3(-390,0,-214))+Vector3.UP*2.5,58);await shot("tents_finish")
	# HUD: the seat chooser, then hold E to repair
	var me=game.local_player();var mine=r.cars[r.team_for(me.pid)]
	for c in r.cars:
		if c!=mine:park(c,r.index_at(10.0+r.cars.find(c)*20.0),0.0)
	park(mine,r.index_at(r.start_d+300.0),0.0)
	for pid in mine.members:
		var p=game.players[pid]
		if not r.car_of(p).is_empty():r.leave(p,mine,true)
	me.position=mine.pos+Vector3(-sin(mine.yaw+PI/2),0,-cos(mine.yaw+PI/2))*4.0
	game.ui.show();game.camera.current=true;game.third_person=true;game.camera_yaw=mine.yaw+2.2;game.camera_pitch=-.25
	await wait(.6)
	r.local_e(true);r.local_e(false)
	await wait(.4)
	await shot("hud_seat_choice")
	r.chooser=false
	r.damage(mine,10,1);var wp=r.wheel_point(mine,1);var out=(wp-mine.pos);out.y=0;me.position=wp+out.normalized()*2.0
	await wait(.5)
	await shot("hud_flat")
	r.local_e(true)
	await wait(1.5)
	await shot("hud_repairing")
	r.local_e(false)
	print("V113_SHOTS_DONE");game.leave_game();quit()
