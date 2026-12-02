extends SceneTree
## V116 车车爆 shots (windowed): the repair prompts on the held left button - 长按左键进行补胎 / 长按左键进行维修, and
## the seconds while someone holds it. -> captures/v116/*.png
var game
var r
func _initialize():run.call_deferred()
func shot(name:String,frames:=8):
	for i in frames:await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("res://captures/v116/%s.png"%name);print("SHOT ",name)
func wait(seconds:float):
	var t=game.elapsed
	while game.elapsed-t<seconds:await physics_frame
func park(car,i:int):
	var h=r.heading(i)
	car.pos=r.line[i]+Vector3.UP*.4;car.yaw=r.yaw_of(h);car.vel=Vector3.ZERO;car.speed=0.0;car.i=i;car.d=r.dist[i];car.dur=20;car.flat=-1;car.repair=0.0
	car.node.global_position=car.pos;car.node.rotation.y=car.yaw
func run():
	DisplayServer.window_set_size(Vector2i(1440,900))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://captures/v116"))
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28795;game.host_game(5);game.step_volume=0
	r=game.party.rally
	game.round_modes=[10,1,1,1,1,1,1,1];game.round_maps=[];game.round_number=0
	game._next_round();await physics_frame;game._begin_round();await physics_frame
	for p in game.players.values():p.bot=false;p.last_input=1e9
	var me=game.local_player();me.set_character("naifrog")
	for car in r.cars:
		for pid in car.members:game.players[pid].position=r.spawn_for(pid);r.board(game.players[pid],car)
	r.stage="race";r.stage_at=game.elapsed-10;r.traps.next_rock=game.elapsed+1e6
	for c in r.cars:park(c,r.index_at(10.0+r.cars.find(c)*20.0))
	var mine=r.cars[r.team_for(me.pid)];park(mine,r.index_at(r.start_d+300.0))
	for pid in mine.members:
		var p=game.players[pid]
		if not r.car_of(p).is_empty():r.leave(p,mine,true)
	r.damage(mine,10,1);var wp=r.wheel_point(mine,1);var out=(wp-mine.pos);out.y=0;me.position=wp+out.normalized()*2.0
	game.ui.show();game.camera.current=true;game.third_person=true;game.camera_yaw=mine.yaw+2.2;game.camera_pitch=-.25
	await wait(.8)
	await shot("flat_prompt")
	game._action(me.pid,"primary",0,0)
	await wait(1.3)
	await shot("flat_repairing")
	game._action(me.pid,"release",0,0)
	mine.flat=-1;r.damage(mine,20)
	await wait(.5)
	await shot("broken_prompt")
	print("V116_SHOTS_DONE");game.leave_game();quit()
