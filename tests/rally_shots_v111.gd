extends SceneTree
## V111 车车爆 shots (windowed): the lane hazards (mound, oil, roadblock), item boxes with question marks in random
## lanes, a big rolling rock, the snow switchbacks and cliffs, the broken road on the way down, the yurts, the HUD
## (repair prompt on foot, off-course countdown, checkpoint). -> captures/v111/*.png
var game
var r
var tr
var cam:Camera3D
func _initialize():run.call_deferred()
func shot(name:String,frames:=8):
	for i in frames:await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("res://captures/v111/%s.png"%name);print("SHOT ",name)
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
func run():
	DisplayServer.window_set_size(Vector2i(1440,900))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://captures/v111"))
	game=load("res://main.tscn").instantiate();game.selected_character="naifrog";root.add_child(game);game.port=28797;game.host_game(11);game.step_volume=0
	r=game.party.rally;tr=r.traps
	cam=Camera3D.new();cam.far=1700;game.add_child(cam)
	game.round_modes=[10,1,1,1,1,1,1,1];game.round_maps=[];game.round_number=0
	game._next_round();await physics_frame;game._begin_round();await physics_frame
	for p in game.players.values():p.bot=false;p.last_input=1e9
	for car in r.cars:
		for pid in car.members:game.players[pid].position=r.spawn_for(pid);r.board(game.players[pid],car)
	game.ui.hide();await wait(1.0)
	r.stage="race";r.stage_at=game.elapsed-10;tr.next_rock=game.elapsed+1e6
	# a straight stretch for the hazards
	var D=r.start_d+700.0
	for dd in range(int(r.start_d)+400,int(r.finish_d)-400,10):
		var a0=r.yaw_of(r.heading(r.index_at(dd-60.0)));var a1=r.yaw_of(r.heading(r.index_at(dd+30.0)))
		if absf(angle_difference(a0,a1))<.02:D=float(dd);break
	var saved=tr.haz.duplicate(true)
	tr.haz=[{"k":"mound","d":D,"lane":1,"down":0.0},{"k":"oil","d":D+30.0,"lane":3,"down":0.0},{"k":"block","d":D+60.0,"lane":5,"down":0.0},{"k":"block","d":D+12.0,"lane":4,"down":0.0}]
	for car in r.cars:park(car,r.index_at(10.0+r.cars.find(car)*20.0),0.0)
	var car0=r.cars[0];park(car0,r.index_at(D-14.0),r.lane_x(2))
	await wait(.5)
	var h=r.heading(r.index_at(D));var s=Vector3(-h.z,0,h.x)
	own(at_d(D-34.0,-2.0,10.0),at_d(D+30.0,3.0,0.0),58)
	await shot("hazards_row")
	own(at_d(D-9.0,r.lane_x(1)-5.0,4.0),at_d(D,r.lane_x(1),.5),55);await shot("mound")
	own(at_d(D+20.0,r.lane_x(3)-6.0,4.5),at_d(D+30.0,r.lane_x(3),0.0),55);await shot("oil")
	own(at_d(D+50.0,r.lane_x(5)-6.0,3.0),at_d(D+60.0,r.lane_x(5),1.0),55);await shot("roadblock")
	# a car going through the oil, sideways
	park(car0,r.index_at(D+12.0),r.lane_x(3));car0.speed=28.0;car0.vel=r.forward(car0.yaw)*28.0
	var dp=game.players[car0.driver]
	for f in 50:
		dp.wish=Vector2(0,-1);dp.last_input=1e9;await physics_frame
	own(car0.pos+Vector3.UP*9-r.forward(car0.yaw)*20+s*6,car0.pos+r.forward(car0.yaw)*6,60)
	await shot("oil_slide",2)
	dp.wish=Vector2.ZERO
	tr.haz=saved
	# item boxes: a row with question marks
	var row=float(r.items.row_ds[1])
	park(car0,r.index_at(row-60.0),0.0)
	own(at_d(row-16.0,0.0,5.0),at_d(row,0.0,1.6),62)
	await shot("boxes_row")
	var b=r.items.boxes.filter(func(x):return int(x.row)==1)[0]
	own(Vector3(b.p)+Vector3(3.6,2.0,3.6),Vector3(b.p),50);await shot("box_close")
	# a big rolling rock
	var ri=tr.rock_idx[int(tr.rock_idx.size()/2)];park(car0,ri,r.lane_x(2));var rh=r.heading(ri);var up_side=Vector3(-rh.z,0,rh.x)*tr.side_up(ri)
	var start=car0.pos+up_side*26.0;var g=game._ray(start+Vector3.UP*60,start+Vector3.DOWN*60);if g:start.y=g.position.y
	tr.rocks=[{"id":901,"p":start+Vector3.UP*tr.ROCK_R+rh*10,"v":-up_side*13.0,"t":0.0,"hit":{},"floor":car0.pos.y}]
	own(car0.pos-up_side*26+Vector3.UP*9-rh*16,car0.pos+up_side*10+Vector3.UP*3,60)
	await wait(.7)
	await shot("rock_rolling",1)
	tr.rocks.clear()
	# the snow switchbacks and the cliffs, with a car on them
	var me=game.local_player();var mine=r.cars[r.team_for(me.pid)]
	for c in r.cars:
		if c!=mine:park(c,r.index_at(10.0+r.cars.find(c)*20.0),0.0)
	park(mine,r.index_at(2860.0),r.lane_x(3))
	game.ui.show();game.camera.current=true;game.third_person=true;game.camera_yaw=mine.yaw;game.camera_pitch=-.2
	await wait(1.5)
	await shot("switchback_tp")
	park(mine,r.index_at(3180.0),r.lane_x(2));game.camera_yaw=mine.yaw+.5;game.camera_pitch=-.25
	await wait(1.5)
	await shot("switchback_cliff")
	park(mine,r.index_at(r.gap_from-60.0),r.lane_x(2));game.camera_yaw=mine.yaw;game.camera_pitch=-.15
	await wait(1.5)
	await shot("broken_road")
	# HUD: a flat tyre, the driver on foot (no gauges, the prompt), then the off-course countdown, a checkpoint
	park(mine,r.index_at(r.start_d+300.0),0.0);mine.flat=1;mine.dur=8
	var drv=game.players[mine.driver] if mine.driver!=0 else me
	if r.car_of(me)==mine:r.leave(me,mine,true)
	game.camera_yaw=mine.yaw+2.4;game.camera_pitch=-.25
	await wait(1.2)
	await shot("hud_flat_on_foot")
	mine.flat=-1;mine.dur=20;r.board(me,mine)
	park(mine,r.index_at(r.start_d+900.0),0.0);var off=mine.pos+Vector3(-r.heading(mine.i).z,0,r.heading(mine.i).x)*60.0
	var gg=game._ray(off+Vector3.UP*80,off+Vector3.DOWN*80);if gg:off.y=gg.position.y+.5
	mine.pos=off;mine.node.global_position=off;game.camera_yaw=mine.yaw;game.camera_pitch=-.2
	await wait(2.6)
	await shot("hud_off_course")
	park(mine,r.index_at(float(r.checkpoints[3])-30.0),0.0);mine.cp=2
	var t=game.elapsed
	while game.elapsed-t<1.6:
		var p=game.players[mine.driver];p.wish=Vector2(0,-1);p.last_input=1e9;await physics_frame
	game.camera_yaw=mine.yaw;await shot("hud_checkpoint",2)
	# the yurts by the finish
	game.ui.hide()
	var yc=Vector3(-446,0,-226);var gy=game._ray(yc+Vector3.UP*200,yc+Vector3.DOWN*100);yc.y=(gy.position.y if gy else 72.0)+7.0
	var yl=Vector3(-390,0,-214);var gl=game._ray(yl+Vector3.UP*200,yl+Vector3.DOWN*100);yl.y=(gl.position.y if gl else 72.0)+2.5
	own(yc,yl,55);await shot("yurts")
	print("V111_SHOTS_DONE");game.leave_game();quit()
