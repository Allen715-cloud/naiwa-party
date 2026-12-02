extends SceneTree
## V110 车车爆 shots (windowed): the six-lane grid with the crowd, crew tents, the icy stretch, windsocks, a falling
## rock, the dark tunnel with headlights (third and first person). -> captures/v110/*.png
var game
var r
var tr
var cam:Camera3D
func _initialize():run.call_deferred()
func shot(name:String,frames:=8):
	for i in frames:await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("res://captures/v110/%s.png"%name);print("SHOT ",name)
func wait(seconds:float):
	var t=game.elapsed
	while game.elapsed-t<seconds:await physics_frame
func park(car,i:int,lane:=0.0):
	var h=r.heading(i);var side=Vector3(-h.z,0,h.x)
	car.pos=r.line[i]+side*lane+Vector3.UP*.4;car.yaw=r.yaw_of(h);car.vel=Vector3.ZERO;car.speed=0.0;car.i=i;car.dur=20
	car.node.global_position=car.pos;car.node.rotation.y=car.yaw
func own(at:Vector3,look:Vector3,fov:=60.0):cam.global_position=at;cam.look_at(look);cam.fov=fov;cam.current=true
func section(bit:int)->Array:
	var out=[]
	for i in r.line.size():
		if r.flag_at(i,bit):out.append(i)
	return out
func run():
	DisplayServer.window_set_size(Vector2i(1440,900))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://captures/v110"))
	game=load("res://main.tscn").instantiate();game.selected_character="naifrog";root.add_child(game);game.port=28798;game.host_game(11);game.step_volume=0
	r=game.party.rally;tr=r.traps
	cam=Camera3D.new();cam.far=1700;game.add_child(cam)
	game.round_modes=[10,1,1,1,1,1,1,1];game.round_maps=[];game.round_number=0
	game._next_round();await physics_frame;game._begin_round();await physics_frame
	for p in game.players.values():p.bot=false;p.last_input=1e9
	for car in r.cars:
		for pid in car.members:game.players[pid].position=r.spawn_for(pid);r.board(game.players[pid],car)
	game.ui.hide();await wait(1.0)
	var g0=r.grid[0];var f=-g0.basis.z;var side=g0.basis.x
	own(g0.origin-f*42+Vector3.UP*20,g0.origin+f*10,58)
	await shot("grid_six")
	var si=r.index_at(r.start_d+10);var sq=r.line[si];var sh=r.heading(si);var ss=Vector3(-sh.z,0,sh.x)
	own(sq+ss*(r.half_w+2)+sh*-18+Vector3.UP*3.5,sq+ss*(r.half_w+9)+sh*14+Vector3.UP*1.5,55)
	await shot("crowd_start")
	var ci=r.index_at(r.start_d+40);var cq=r.line[ci];var ch=r.heading(ci);var cs=Vector3(-ch.z,0,ch.x)
	own(cq+cs*(r.half_w+4)+ch*-16+Vector3.UP*6,cq+cs*(r.half_w+16),55)
	await shot("crew_tent")
	r.stage="race";r.stage_at=game.elapsed-10
	# ice and windsocks, with a car on them
	var ice=section(4);var car=r.cars[0]
	park(car,ice[int(ice.size()/2)],-3.0)
	own(car.pos+Vector3.UP*12-r.forward(car.yaw)*26+Vector3(0,0,8),car.pos+r.forward(car.yaw)*12,60)
	await shot("ice")
	var wind=section(8);park(car,wind[int(wind.size()/2)],0.0)
	own(car.pos+Vector3.UP*7-r.forward(car.yaw)*24+Vector3(0,0,-14),car.pos+r.forward(car.yaw)*20+Vector3.UP*3,60)
	await shot("windsocks")
	# a rock coming down onto the road
	var ri=tr.rock_idx[int(tr.rock_idx.size()/2)];park(car,ri,0.0);var rh=r.heading(ri);var up_side=Vector3(-rh.z,0,rh.x)*tr.side_up(ri)
	tr.rocks.clear();tr.next_rock=game.elapsed+99
	tr.rocks.append({"id":901,"p":car.pos+up_side*20.0+Vector3.UP*7.0+rh*4,"v":-up_side*16.0,"t":0.0,"hit":{}})
	own(car.pos-up_side*24+Vector3.UP*8-rh*10,car.pos+up_side*8+Vector3.UP*3,58)
	await wait(.45)
	await shot("rockfall",1)
	# the tunnel: dark, headlights
	var tun=section(2);var mid:int=tun[int(tun.size()/2)]
	var me=game.local_player();var mine=r.cars[r.team_for(me.pid)]
	park(mine,mid,-3.0);mine.standing=false
	game.ui.show();game.camera.current=true;game.third_person=true;game.camera_yaw=mine.yaw;game.camera_pitch=-.18
	await wait(2.0)
	await shot("tunnel_tp")
	game.third_person=false;game.camera_yaw=mine.yaw;game.camera_pitch=-.05
	await wait(.6)
	await shot("tunnel_fp")
	park(mine,r.index_at(r.finish_d-40),0.0);game.third_person=true;game.camera_yaw=mine.yaw+PI*.85;game.camera_pitch=-.15
	await wait(2.5)
	await shot("finish_crowd")
	print("V110_SHOTS_DONE");game.leave_game();quit()
