extends SceneTree
## V97: the 奶蛙's first-person fist with an empty hand (at rest, through a punch), and the basketball held in both
## hands in third person by each character. Run windowed. -> captures/v97/*.png
var game
func _initialize():run.call_deferred()
func frames(n):
	for i in n:await process_frame
func shot(name):
	await frames(2);await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://captures/v97/%s.png"%name)
func run():
	root.size=Vector2i(1280,800);DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://captures/v97"))
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28698;game.step_volume=0;game.selected_character="naifrog"
	await frames(3);game.apply_graphics(2);game.host_game(2);await frames(3)
	for p in game.players.values():p.bot=false
	var me=game.local_player();me.set_character("naifrog");game.third_person=false
	game.round_modes=[9,9,9,9,9,9,9,9];game.round_maps=["小白客厅","小白客厅","小白客厅","小白客厅","小白客厅","小白客厅","小白客厅","小白客厅"];game.round_number=0
	game._next_round();await frames(2);game._begin_round();game.ui.show_phase("playing")
	var d=game.party.dark;d.lights_on=true
	for id in d.items.keys():d.items.erase(id)
	var spot=Vector3(0,.08,6);var hit=game._ray(Vector3(0,6,6),Vector3(0,-3,6))
	if hit:spot=hit.position+Vector3.UP*.08
	me.position=spot;me.target_pos=spot;game.camera_yaw=0;game.camera_pitch=-.1;me.yaw=0
	var t1=game.elapsed
	while game.elapsed-t1<4.0:await process_frame
	for id in d.items.keys():d.items.erase(id)
	await frames(4)
	await shot("fp_empty")
	for t in [.12,.24,.40,.70]:
		me.attack_left=.38*(1-t);await frames(1);me.attack_left=.38*(1-t);await shot("fp_punch_%02d"%int(t*100))
	me.attack_left=0
	var t0=game.elapsed
	while game.elapsed-t0<4.0:await process_frame
	var others=game.players.values().filter(func(q):return q!=me)
	for who in ["maodie","naifrog"]:
		var b=others[0];b.set_character(who);game.arcade.held[b.pid]=true
		var at=spot+Vector3(0,0,-3.2);b.position=at;b.target_pos=at;b.velocity=Vector3.ZERO;b.yaw=-PI*.9;b.pitch=0
		game.third_person=false;me.visible=false
		var dir=at+Vector3(0,b.body_height()*.5,0)-(spot+Vector3.UP*me.eye_height());game.camera_yaw=atan2(-dir.x,-dir.z);me.yaw=game.camera_yaw
		game.camera_pitch=atan2(dir.y,Vector2(dir.x,dir.z).length())
		await frames(12);await shot("tp_ball_%s"%who)
		b.yaw=-PI*.5;await frames(8);await shot("tp_ball_%s_side"%who)
		game.arcade.held.erase(b.pid)
	print("FIST_SHOTS_DONE");game.leave_game();game.free();await process_frame;quit()
