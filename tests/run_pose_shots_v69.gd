extends SceneTree
## V69: 奶蛙 (and 耄耋) running, frozen at several points of the stride, side and front views. Run windowed.
var game
var p
var tag=""
func _initialize():run.call_deferred()
func _args():
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--tag="):tag=a.substr(6)
func shot(name):
	for i in 2:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://captures/v69/run_%s%s.png"%[name,tag])
func run():
	_args();DirAccess.make_dir_recursive_absolute("res://captures/v69")
	root.size=Vector2i(960,720)
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28771;game.host_game(0);game.set_process(false);game.set_physics_process(false);game.ui.hide();game.step_volume=0
	game.load_map("奶蛙洗浴中心");game.party.map_changed();game.phase="playing";game.mode=1;game.apply_graphics(2);await process_frame
	for prop in game.redlight_props:prop.visible=false
	game.guardian.visible=false
	p=game.local_player();p.alive=true;game.third_person=true
	for ch in ["naifrog","maodie"]:
		p.set_character(ch)
		for sprint in [false,true]:
			p.position=Vector3(0,0,28);p.yaw=PI/2;p.velocity=Vector3(-(7.0 if sprint else 4.3),0,0);p.grounded=true;p.sprint=sprint
			for i in 60:p.animate(1.0/60,false,true,1,false,0)
			for k in 4:
				p.step_time=k*.25+.06
				p.animate(.0001,false,true,1,false,0);await process_frame;p.step_time=k*.25+.06;p.animate(.0001,false,true,1,false,0)
				game.camera.global_position=p.position+Vector3(0,1.6,6.2);game.camera.look_at(p.position+Vector3(0,1.3,0));game.camera.fov=50
				await shot("%s_%s_side_%d"%[ch,"sprint" if sprint else "walk",k])
				game.camera.global_position=p.position+Vector3(-6.2,1.6,0);game.camera.look_at(p.position+Vector3(0,1.3,0))
				await shot("%s_%s_front_%d"%[ch,"sprint" if sprint else "walk",k])
	print("RUN_SHOTS_DONE");quit()
