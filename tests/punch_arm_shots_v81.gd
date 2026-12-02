extends SceneTree
## V81: the 奶蛙 first-person arm through a left-click punch, frame by frame (dark streaks on the forearm?).
## Run windowed.
var game
func _initialize():run.call_deferred()
func frames(n):
	for i in n:await process_frame
func shot(name):
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://captures/v81/%s.png"%name)
func run():
	root.size=Vector2i(1280,800);DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://captures/v81"))
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28590;game.step_volume=0;game.selected_character="naifrog"
	await frames(3);game.apply_graphics(int(OS.get_cmdline_user_args()[2]) if OS.get_cmdline_user_args().size()>2 else 2);game.start_training(OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size()>0 else "小超市");await frames(10)
	var p=game.local_player();p.set_character("naifrog");await frames(4)
	game.third_person=false;game.camera_yaw=float(OS.get_cmdline_user_args()[1]) if OS.get_cmdline_user_args().size()>1 else 0.0;game.camera_pitch=-.1;await frames(6)
	await shot("rest")
	for k in 7:
		p.attack_left=.38;p.attack_dir=Vector3.FORWARD.rotated(Vector3.UP,p.yaw)
		var t=.04+k*.05
		# hold the punch at a fixed phase for a couple of frames
		for i in 3:
			p.attack_left=.38*(1.0-t);await process_frame
		await shot("punch_%d"%k)
	print("PUNCH_SHOTS_DONE");game.leave_game();game.free();await process_frame;quit()
