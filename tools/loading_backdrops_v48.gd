extends SceneTree
## V48 loading-screen backdrops: one wide, name-free shot of every map at 1920 x 1200.
## Run windowed (headless can't render): Godot --path HaqiParty -s res://tools/loading_backdrops_v48.gd [-- --only=玻璃桥]
## Writes res://assets/loading/<file>.jpg; ui.gd shows them full screen behind the mode card.
const OUT="res://assets/loading/"
# map file -> [camera position, look target, fov]
const VIEWS={
	"xiaobai_living_room":[Vector3(-15,12.5,24),Vector3(6,4,-12),64.0],
	"naifrog_park":[Vector3(22,13,31),Vector3(-4,2.5,-8),62.0],
	"night_cafe":[Vector3(13,8.5,21),Vector3(-5,3,-6),64.0],
	"frog_bathhouse":[Vector3(10,15.5,4.6),Vector3(-4,5,-20),66.0],
	"cat_night_market":[Vector3(21,11,6.5),Vector3(-6,4,-20),64.0],
	"climbing_summit":[Vector3(44,30,62),Vector3(0,20,0),60.0],
	"arcade":[Vector3(-14.5,11.5,30.5),Vector3(6,3,1),64.0],
	"glass_bridge":[Vector3(5.5,19,26),Vector3(0,11,-10),62.0],
	"mini_mart":[Vector3(-21,13.5,33),Vector3(3,4,-4),64.0],
	"ice_field":[Vector3(5,32,27.5),Vector3(-1,13,-4),62.0],
	"ice_plaza":[Vector3(14,22,40),Vector3(0,4,0),60.0],
	"depot":[Vector3(3,16,26),Vector3(-2,5,-30),64.0],
	"yomi_shrine":[Vector3(0,4.6,42.5),Vector3(0,7.5,0),64.0],
	"rally_track":[Vector3(-250,70,470),Vector3(40,40,120),62.0],   # V108 车车爆: the valley, the hairpins and the snowy ridge
}
var game
func _initialize():run.call_deferred()
func run():
	var only=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):only=a.substr(7)
	DirAccess.make_dir_recursive_absolute(OUT)
	root.size=Vector2i(1920,1200);root.content_scale_size=Vector2i(1920,1200)
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28356;game.host_game(0)
	game.set_process(false);game.set_physics_process(false);game.set_process_unhandled_input(false)
	game.ui.hide();game.phase="playing";game.mode=3;game.guardian.hide();game.lamp.hide();game.step_volume=0
	for n in game.redlight_props:n.hide()
	game.local_player().hide()
	game.apply_graphics(2)
	for name in game.Maps.NAMES:
		if only!="" and name!=only:continue
		game.load_map(name);game.apply_graphics(2);game.attractions.refresh();game.arcade.refresh();game.arena_features.refresh();game.party.map_changed()
		var key=game.Maps.FILES[game.Maps.NAMES.find(name)]
		game.mode=3;game.light_state=0;game.guardian.hide()
		if key=="yomi_shrine":
			game.mode=0;game.light_state=2;game.guardian.show();game.guardian.rotation.y=0;game.party.shrine.eye_open=1.0;game.party.shrine.rise=1.0
		if key=="depot":
			game.mode=5;game.party.team_count=4;game.party.depot.team_count=4;game.party.depot.layout_key="";game.party.depot.ensure_layout()
		var view=VIEWS[key]
		game.camera.position=view[0];game.camera.look_at(view[1]);game.camera.fov=view[2];game.camera.far=1700 if key=="rally_track" else 200
		for i in 20:await process_frame
		await RenderingServer.frame_post_draw
		var img=root.get_texture().get_image()
		img.save_jpg(OUT+key+".jpg",.9)
		print("BACKDROP ",key)
	game.free();await process_frame;print("BACKDROPS_V48_COMPLETE");quit()
