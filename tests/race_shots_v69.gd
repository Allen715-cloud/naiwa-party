extends SceneTree
## V69: 冲冲榜 screenshots - the finish gate on the summit and the start on the beach. Run windowed.
var game
func _initialize():run.call_deferred()
func shot(name):
	for i in 3:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://captures/v69/race_%s.png"%name)
func run():
	root.size=Vector2i(1280,800)
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28393;game.host_game(0);game.set_process(false);game.set_physics_process(false);game.ui.hide();game.step_volume=0
	game.mode=4;game.load_map("攀登顶峰");game.attractions.refresh();game.arena_features.refresh();game.party.map_changed();game.party.reset();game.phase="playing";game.apply_graphics(2)
	for prop in game.redlight_props:prop.visible=false
	game.guardian.visible=false;game.local_player().position=Vector3(30,0,30)
	game.party.sync_visuals();await process_frame
	var arch:Node3D=game.party.finish_arch
	game.camera.global_position=arch.global_transform*Vector3(1.5,2.6,-6.5);game.camera.look_at(arch.global_position+Vector3.UP*2.2);game.camera.fov=62;await shot("finish_gate")
	game.camera.global_position=Vector3(0,6,38);game.camera.look_at(Vector3(0,14,-8));await shot("start")
	print("RACE_SHOTS_DONE");quit()
