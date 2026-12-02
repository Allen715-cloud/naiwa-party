extends SceneTree
## V83: the 奶蛙 first-person arm at rest and through a punch, for several arm rolls. Run windowed.
## Args: -- <roll> [<roll> ...]   writes captures/v83/roll<r>_rest.png and roll<r>_p<k>.png (k = 0..4)
var game
func _initialize():run.call_deferred()
func frames(n):
	for i in n:await process_frame
func shot(name):
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://captures/v83/%s.png"%name)
func run():
	root.size=Vector2i(1280,800);DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://captures/v83"))
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28595;game.step_volume=0;game.selected_character="naifrog"
	await frames(3);game.apply_graphics(2);game.start_training("小超市");await frames(10)
	var p=game.local_player();p.set_character("naifrog");await frames(4)
	game.third_person=false;game.camera_yaw=0.0;game.camera_pitch=-.1;await frames(6)
	for r in OS.get_cmdline_user_args():
		p.feedback.frog_roll=float(r)
		p.attack_left=0.0;await frames(4);await shot("roll%s_rest"%r)
		for k in 5:
			var t=[.12,.24,.34,.44,.56][k]
			for i in 3:
				p.attack_left=.38*(1.0-t);await process_frame
			await shot("roll%s_p%d"%[r,k])
		p.attack_left=0.0
	print("PUNCH_SHOTS_DONE");game.leave_game();game.free();await process_frame;quit()
