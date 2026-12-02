extends SceneTree
## V73: 冲冲榜 course screenshots - each reworked trap seen from the station before it (player eye height,
## like the reports), plus overviews. Run windowed.
var game
func _initialize():run.call_deferred()
func shot(name):
	for i in 3:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://captures/v73/race_%s.png"%name)
func run():
	root.size=Vector2i(1280,800);DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://captures/v73"))
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28394;game.host_game(0);game.set_process(false);game.set_physics_process(false);game.ui.hide();game.step_volume=0
	game.mode=4;game.load_map("攀登顶峰");game.attractions.refresh();game.arena_features.refresh();game.party.map_changed();game.party.reset();game.phase="playing";game.apply_graphics(2)
	for prop in game.redlight_props:prop.visible=false
	game.guardian.visible=false;game.local_player().position=Vector3(30,-1,30)
	game.party.sync_visuals();await process_frame
	var st:Array=game.party.station_points
	game.camera.fov=75
	var names={0:"pillars",2:"shuttle",4:"spinner",5:"discs",7:"sink",9:"spinner2",10:"swing",11:"blink",14:"rocks",15:"double",18:"shuttle2",19:"blink2",22:"sink2"}
	for k in names:
		var a:Vector3=st[k];var b:Vector3=st[k+1];var u=Vector3(b.x-a.x,0,b.z-a.z).normalized()
		game.camera.global_position=a-u*1.2+Vector3.UP*2.25;game.camera.look_at(a.lerp(b,.55)+Vector3.UP*.4);await shot("%02d_%s"%[k,names[k]])
	game.camera.fov=55
	game.camera.global_position=Vector3(0,9,44);game.camera.look_at(Vector3(0,8,-8));await shot("overview_beach")
	game.camera.global_position=Vector3(-58,30,-30);game.camera.look_at(Vector3(0,18,-8));await shot("overview_west")
	game.camera.global_position=Vector3(52,40,-46);game.camera.look_at(Vector3(0,24,-8));await shot("overview_east")
	print("RACE_SHOTS_V73_DONE");quit()
