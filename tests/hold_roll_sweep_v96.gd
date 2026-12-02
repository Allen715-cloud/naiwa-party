extends SceneTree
## V96: the first-person hand at a range of roll angles while holding the stick and the pistol, to pick the one
## with the hand on its side, thumb up. Run windowed. Args: -- <maodie|naifrog> -> captures/v96/roll_<char>_<item>_<deg>.png
var game
func _initialize():run.call_deferred()
func frames(n):
	for i in n:await process_frame
func run():
	var who=OS.get_cmdline_user_args()[0]
	root.size=Vector2i(960,600);DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://captures/v96"))
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28695;game.step_volume=0;game.selected_character=who
	await frames(3);game.apply_graphics(2);game.host_game(0);await frames(3)
	var d=game.party.dark;game.third_person=false;var me=game.local_player();me.set_character(who)
	game.round_modes=[9,9,9,9,9,9,9,9];game.round_maps=["小白客厅","小白客厅","小白客厅","小白客厅","小白客厅","小白客厅","小白客厅","小白客厅"];game.round_number=0
	game._next_round();await frames(2);game._begin_round();game.ui.show_phase("playing")
	d.lights_on=true
	game.camera_yaw=0;game.camera_pitch=-.15
	for k in ["stick","pistol"]:
		for id in d.items.keys():d.items.erase(id)
		d.next_item+=1;d.items[d.next_item]={"k":k,"h":me.pid,"p":Vector3.ZERO,"a":20}
		for r in [-150,-120,-90,-60,-30,0,30,60,90]:
			me.feedback.roll_test=float(r);await frames(6);await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://captures/v96/roll_%s_%s_%d.png"%[who,k,r])
	print("ROLL_SWEEP_DONE");game.leave_game();game.free();await process_frame;quit()
