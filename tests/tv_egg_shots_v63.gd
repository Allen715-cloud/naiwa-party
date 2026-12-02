extends SceneTree
## V63: screenshots of the TV egg on the CRT (programme, glitch, 耄耋 clip) for the report. Run windowed.
var game
func _initialize():run.call_deferred()
func shot(name):
	for i in 3:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://captures/maps_v35/tv_egg_%s.png"%name)
func run():
	root.size=Vector2i(1280,800)
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28671;game.host_game(0);game.set_process(false);game.set_physics_process(false);game.ui.hide();game.step_volume=0
	game.load_map("小白客厅");game.phase="results";game.apply_graphics(2);game.local_player().hide();await process_frame
	var fur=game.furniture;fur.relink();await process_frame
	game.camera.global_position=Vector3(13.0,5.0,-12.4);game.camera.look_at(Vector3(22.0,5.3,-13.0),Vector3.UP);game.camera.fov=55
	fur.tv_on=true;fur.tv_fx=0;fur.update_visuals()
	for i in 90:await process_frame
	await shot("programme")
	fur.tv_fx=1;fur.update_visuals()
	for i in 20:await process_frame
	await shot("glitch")
	fur.tv_fx=2;fur.egg_clip=0;fur.update_visuals()
	for i in 120:await process_frame
	await shot("clip1")
	fur.tv_fx=2;fur.egg_clip=2;fur.update_visuals()
	for i in 200:await process_frame
	await shot("clip3")
	print("TV_EGG_SHOTS_DONE")
	quit()
