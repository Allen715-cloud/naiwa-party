extends SceneTree
## V109 车车爆 item shots (windowed): the boxes on the road, every item in hand out of the sunroof (first person),
## one in third person, a rocket in flight and its blast, the 耄耋 wind barrier, a flashbang. -> captures/v109/*.png
var game
var r
var it
var cam:Camera3D
func _initialize():run.call_deferred()
func shot(name:String,frames:=6):
	for i in frames:await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("res://captures/v109/%s.png"%name);print("SHOT ",name)
func wait(seconds:float):
	var t=game.elapsed
	while game.elapsed-t<seconds:await physics_frame
func park(car,d:float,lane:=0.0):
	var i=r.index_at(d);var h=r.heading(i);var side=Vector3(-h.z,0,h.x)
	car.pos=r.line[i]+side*lane+Vector3.UP*.4;car.yaw=r.yaw_of(h);car.vel=Vector3.ZERO;car.speed=0.0;car.i=i;car.dur=20
	car.node.global_position=car.pos;car.node.rotation.y=car.yaw
func run():
	DisplayServer.window_set_size(Vector2i(1440,900))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://captures/v109"))
	game=load("res://main.tscn").instantiate();game.selected_character="naifrog";root.add_child(game);game.port=28778;game.host_game(3);game.step_volume=0
	r=game.party.rally;it=r.items
	cam=Camera3D.new();cam.far=1700;game.add_child(cam)
	game.round_modes=[10,1,1,1,1,1,1,1];game.round_maps=[];game.round_number=0
	game._next_round();await physics_frame;game._begin_round();await physics_frame
	for p in game.players.values():p.bot=false;p.last_input=1e9
	var me=game.local_player();var mine=r.cars[r.team_for(me.pid)];var other=r.cars[1-r.cars.find(mine)]
	var mate=game.players[mine.members[0] if mine.members[0]!=me.pid else mine.members[1]]
	r.board(mate,mine);r.board(me,mine)
	for pid in other.members:r.board(game.players[pid],other)
	r.stage="race";r.stage_at=game.elapsed-10
	park(mine,it.BOX_ROWS[0]-26.0,-2.5);park(other,it.BOX_ROWS[0]+30.0,5.0)
	mine.standing=true;game.third_person=false;game.camera_yaw=mine.yaw;game.camera_pitch=-.12
	await wait(1.0)
	await shot("boxes_fp")
	cam.global_position=mine.pos+Vector3(0,9,0)-r.forward(mine.yaw)*14+Vector3(-r.forward(mine.yaw).z,0,r.forward(mine.yaw).x)*10;cam.look_at(it.boxes[1].p);cam.current=true
	await shot("boxes_side")
	game.camera.current=true
	# every item in hand, first person, out of the sunroof
	for k in it.KINDS:
		it.held[me.pid]={"k":k,"a":1,"arm":-1.0};game.camera_yaw=mine.yaw+.15;game.camera_pitch=-.05
		await wait(.4)
		await shot("hold_"+k)
	# third person, from the side, with the rocket launcher
	it.held[me.pid]={"k":"bazooka","a":1,"arm":-1.0};game.third_person=true
	var f=r.forward(mine.yaw);var side=Vector3(-f.z,0,f.x);var sp=r.seat_point(mine,"standing")
	cam.global_position=sp+side*9+f*5+Vector3.UP*2.5;cam.look_at(sp+Vector3.UP*1.4);cam.fov=46;cam.current=true
	await wait(.5)
	await shot("hold_tp_bazooka")
	it.held[me.pid]={"k":"pistol","a":10,"arm":-1.0}
	await wait(.3)
	await shot("hold_tp_pistol")
	# a rocket at the other car: in flight, then the blast
	game.third_person=false;game.camera.current=true;game.camera_yaw=mine.yaw;game.camera_pitch=-.05
	it.held[me.pid]={"k":"bazooka","a":1,"arm":-1.0}
	var eye=me.position+Vector3.UP*me.eye_height();var to=other.pos+Vector3.UP*1.5-eye
	me.action_cd=0;game._action(me.pid,"primary",atan2(-to.x,-to.z),atan2(to.y,Vector2(to.x,to.z).length()))
	cam.global_position=mine.pos+side*-14+Vector3.UP*7+f*18;cam.look_at(mine.pos+f*28+Vector3.UP*2);cam.fov=60;cam.current=true
	await wait(.25)
	await shot("rocket_flight",1)
	await wait(.5)
	await shot("rocket_blast",1)
	await wait(2.0)
	# the 耄耋 barrier on the other car (its passenger stands and raises it)
	park(other,it.BOX_ROWS[0]+30.0,5.0);other.dur=20
	var op=game.players[other.passenger];op.set_character("maodie");other.standing=true
	await wait(.5);it.barrier_cd.clear();it.cast_barrier(op)
	cam.global_position=other.pos+Vector3(0,14,0)-r.forward(other.yaw)*22+side*10;cam.look_at(other.pos+Vector3.UP*2);cam.fov=55
	await wait(.6)
	await shot("barrier")
	game.camera.current=true;game.third_person=true;game.camera_yaw=mine.yaw;game.camera_pitch=-.2
	await wait(.3)
	await shot("barrier_from_car")
	# a flashbang on the other car
	await wait(5.0);it.barrier.clear()
	it.held[me.pid]={"k":"flash","a":1,"arm":-1.0};game.third_person=false
	eye=me.position+Vector3.UP*me.eye_height();to=other.pos+Vector3.UP*.8-eye
	me.action_cd=0;game._action(me.pid,"primary",atan2(-to.x,-to.z),atan2(to.y,Vector2(to.x,to.z).length())+.08)
	cam.global_position=mine.pos+side*-14+Vector3.UP*7+f*18;cam.look_at(other.pos+Vector3.UP*2);cam.current=true
	for i in 90:
		await physics_frame
		if float(other.stun)>game.elapsed:break
	await shot("flashbang",1)
	game.camera.current=true;game.ui.show()
	it.held[me.pid]={"k":"c4","a":1,"arm":game.elapsed-1.8};game.camera_yaw=mine.yaw+.15
	await wait(.3)
	await shot("hud_c4")
	print("ITEM_SHOTS_DONE");game.leave_game();quit()
