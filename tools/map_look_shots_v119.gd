extends SceneTree
## V119 check for maps in the new art direction, as the game builds them: fixed cameras (the lookdev ones),
## each graphics setting, average frame time at 1920x1200 (vsync off) from the first camera. Run windowed:
## Godot --path HaqiParty -s res://tools/map_look_shots_v119.gd -- --map=<file> [--quality=N]
## Writes res://captures/map_look_v119/<file>_q<quality>_<shot>.png and prints PERF lines.
const OUT="res://captures/map_look_v119/"
# shot: [camera, look at, fov]; "group" also places two frogs and two cats like the lookdev group shots.
const SHOTS={
	"depot":{"cover":[Vector3(3,16,26),Vector3(-2,5,-30),64.0],"floor":[Vector3(14,2.7,18),Vector3(-6,6,-34),70.0],"chars":[Vector3(-0.6,3.3,38.5),Vector3(-0.2,2.1,29.0),46.0]},
	"naifrog_park":{"cover":[Vector3(22,13,31),Vector3(-4,2.5,-8),62.0],"eye":[Vector3(12,2.4,14),Vector3(2,5,-28),74.0],"group":[Vector3(-12,0,-18),210.0]},
	"mini_mart":{"cover":[Vector3(-21,13.5,33),Vector3(3,4,-4),64.0],"eye":[Vector3(-16,2.4,33),Vector3(-6,3,-20),74.0],"group":[Vector3(-16,0,31),240.0]},
	"xiaobai_living_room":{"cover":[Vector3(-15,12.5,24),Vector3(6,4,-12),64.0],"eye":[Vector3(-8,2.4,-18),Vector3(2,3,20),74.0],"group":[Vector3(-8,0,-22),30.0]},
	"frog_bathhouse":{"cover":[Vector3(10,15.5,4.6),Vector3(-4,5,-20),66.0],"eye":[Vector3(-20,2.4,4),Vector3(0,3,-30),74.0],"group":[Vector3(-24,0,-1.54),180.0]},
}
var game

func _initialize():run.call_deferred()

func run():
	DirAccess.make_dir_recursive_absolute(OUT)
	var key="depot";var qs=[2,1,0]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--map="):key=a.substr(6)
		if a.begins_with("--quality="):qs=[int(a.substr(10))]
	root.size=Vector2i(1920,1200);root.content_scale_size=Vector2i(1920,1200)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28372;game.host_game(0)
	game.set_process(false);game.set_physics_process(false);game.set_process_unhandled_input(false)
	game.ui.hide();game.phase="playing";game.guardian.hide();game.lamp.hide();game.step_volume=0
	for n in game.redlight_props:n.hide()
	game.local_player().hide()
	game.load_map(game.Maps.NAMES[game.Maps.FILES.find(key)])
	game.attractions.refresh();game.arcade.refresh();game.arena_features.refresh();game.party.map_changed()
	if key=="depot":
		game.mode=5;game.party.team_count=4;game.party.depot.team_count=4;game.party.depot.layout_key="";game.party.depot.ensure_layout()
		cast([["naifrog",Vector3(-1.9,0,29.0),10.0],["maodie",Vector3(1.3,0,29.4),-20.0]])
	else:
		game.mode=3;game.light_state=0;game.guardian.hide()
	var shots:Dictionary=SHOTS[key].duplicate()
	if shots.has("group"):
		var p:Vector3=shots.group[0];var ang:=deg_to_rad(shots.group[1])
		cast([["naifrog",p+Vector3(-2.5,0,.2).rotated(Vector3.UP,ang),12.0+shots.group[1]],["maodie",p+Vector3(.9,0,.7).rotated(Vector3.UP,ang),-15.0+shots.group[1]],
			["naifrog",p+Vector3(3.2,0,-2.0).rotated(Vector3.UP,ang),-30.0+shots.group[1]],["maodie",p+Vector3(-.6,0,-2.6).rotated(Vector3.UP,ang),25.0+shots.group[1]]])
		shots.group=[p+Vector3(.8,3.4,10.5).rotated(Vector3.UP,ang),p+Vector3(0,1.6,-.6).rotated(Vector3.UP,ang),44.0]
	for q in qs:
		game.apply_graphics(q)
		var first=true
		for s in shots:
			var v=shots[s]
			game.camera.position=v[0];game.camera.look_at(v[1]);game.camera.fov=v[2];game.camera.far=150
			for i in 90:await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(OUT+"%s_q%d_%s.png"%[key,q,s]);print("SHOT %s q%d %s"%[key,q,s])
			if first:
				first=false
				var t0=Time.get_ticks_usec()
				for i in 240:await process_frame
				print("PERF %s q%d %s ms=%.2f"%[key,q,s,(Time.get_ticks_usec()-t0)/240000.0])
	game.free();await process_frame;print("MAP_LOOK_COMPLETE");quit()

func cast(list:Array):
	for c in list:
		var m:Node3D=load("res://assets/models/"+c[0]+".glb").instantiate()
		m.scale=Vector3.ONE*(1.370 if c[0]=="naifrog" else 1.462);m.position=c[1];m.rotation.y=deg_to_rad(c[2]);game.room.add_child(m)
