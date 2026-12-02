extends SceneTree
## V82: first-person views on a map from given spots (training mode, no bots). Run windowed.
## Args: -- <map> <name> x y z yaw pitch [<name> x y z yaw pitch ...]  (yaw in degrees, 0 looks toward -z)
var game
func _initialize():run.call_deferred()
func frames(n):
	for i in n:await process_frame
func run():
	var a=OS.get_cmdline_user_args()
	root.size=Vector2i(1280,800);DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://captures/v82"))
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28591;game.step_volume=0;game.selected_character="maodie"
	await frames(3);game.apply_graphics(2);game.start_training(a[0]);await frames(10)
	var p=game.local_player();game.third_person=false
	for i in range(1,a.size(),6):
		p.position=Vector3(float(a[i+1]),float(a[i+2]),float(a[i+3]));p.velocity=Vector3.ZERO
		game.camera_yaw=deg_to_rad(float(a[i+4]));p.yaw=game.camera_yaw;game.camera_pitch=deg_to_rad(float(a[i+5]))
		await frames(12);await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://captures/v82/%s.png"%a[i])
	print("VIEW_SHOTS_DONE");game.leave_game();game.free();await process_frame;quit()
