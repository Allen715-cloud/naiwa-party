extends SceneTree
## V118 check: the depot as the game builds it (no lookdev script), from the lookdev cameras, at each graphics
## setting, with the average frame time at 1920x1200 (vsync off). Run windowed:
## Godot --path HaqiParty -s res://tools/depot_look_shots_v118.gd [-- --quality=2]
## Writes res://captures/depot_look_v118/q<quality>_<shot>.png and prints PERF lines.
const OUT="res://captures/depot_look_v118/"
const SHOTS={
	"cover":[Vector3(3,16,26),Vector3(-2,5,-30),64.0],
	"floor":[Vector3(14,2.7,18),Vector3(-6,6,-34),70.0],
	"chars":[Vector3(-0.6,3.3,38.5),Vector3(-0.2,2.1,29.0),46.0],
}
var game

func _initialize():run.call_deferred()

func run():
	DirAccess.make_dir_recursive_absolute(OUT)
	root.size=Vector2i(1920,1200);root.content_scale_size=Vector2i(1920,1200)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28371;game.host_game(0)
	game.set_process(false);game.set_physics_process(false);game.set_process_unhandled_input(false)
	game.ui.hide();game.phase="playing";game.guardian.hide();game.lamp.hide();game.step_volume=0
	for n in game.redlight_props:n.hide()
	game.local_player().hide()
	game.load_map(game.Maps.NAMES[game.Maps.FILES.find("depot")])
	game.attractions.refresh();game.arcade.refresh();game.arena_features.refresh();game.party.map_changed()
	game.mode=5;game.party.team_count=4;game.party.depot.team_count=4;game.party.depot.layout_key="";game.party.depot.ensure_layout()
	for id in ["naifrog","maodie"]:
		var m:Node3D=load("res://assets/models/"+id+".glb").instantiate()
		m.scale=Vector3.ONE*(1.370 if id=="naifrog" else 1.462);m.position=Vector3(-1.9,0,29.0) if id=="naifrog" else Vector3(1.3,0,29.4)
		m.rotation.y=deg_to_rad(10 if id=="naifrog" else -20);game.room.add_child(m)
	var qs=[2,1,0]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--quality="):qs=[int(a.substr(10))]
	if "--wallcheck" in OS.get_cmdline_user_args():
		# Why the back wall turns blue at 标准: sky reflections vs the fill colour.
		game.apply_graphics(1)
		var v=SHOTS["cover"];game.camera.position=v[0];game.camera.look_at(v[1]);game.camera.fov=v[2];game.camera.far=150
		var env:Environment=game.room.find_child("Environment",true,false).environment
		for step in ["base","no_probe","no_sky_reflect","neutral_fill"]:
			match step:
				"no_probe":game.room.find_child("Reflections",true,false).visible=false
				"no_sky_reflect":env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
				"neutral_fill":env.ambient_light_color=Color(.75,.75,.75)
			for i in 60:await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(OUT+"wall_%s.png"%step);print("SHOT ",step)
		game.free();await process_frame;print("DEPOT_LOOK_COMPLETE");quit();return
	if "--profile" in OS.get_cmdline_user_args():
		# Where the 标准 cost goes: haze, spot shadows, SSAO, each switched off in turn.
		game.apply_graphics(1)
		var v=SHOTS["floor"];game.camera.position=v[0];game.camera.look_at(v[1]);game.camera.fov=v[2];game.camera.far=150
		var env:Environment=game.room.find_child("Environment",true,false).environment
		var spots=game.room.find_children("PracticalLight*","SpotLight3D",true,false)
		for step in ["all","no_fog","no_spot_shadows","no_ssao","no_glow","sun_shadow_off"]:
			match step:
				"no_fog":env.volumetric_fog_enabled=false
				"no_spot_shadows":
					env.volumetric_fog_enabled=true
					for s in spots:s.shadow_enabled=false
				"no_ssao":
					for s in spots:s.shadow_enabled=true
					env.ssao_enabled=false
				"no_glow":env.ssao_enabled=true;env.glow_enabled=false
				"sun_shadow_off":env.glow_enabled=true;game.room.find_child("Sun",true,false).shadow_enabled=false
			for i in 60:await process_frame
			var t0=Time.get_ticks_usec()
			for i in 240:await process_frame
			print("PROFILE %s ms=%.2f"%[step,(Time.get_ticks_usec()-t0)/240000.0])
		game.free();await process_frame;print("DEPOT_LOOK_COMPLETE");quit();return
	for q in qs:
		game.apply_graphics(q)
		for key in SHOTS:
			var v=SHOTS[key]
			game.camera.position=v[0];game.camera.look_at(v[1]);game.camera.fov=v[2];game.camera.far=150
			for i in 90:await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(OUT+"q%d_%s.png"%[q,key]);print("SHOT q%d %s"%[q,key])
			if key=="floor":
				var t0=Time.get_ticks_usec()
				for i in 240:await process_frame
				print("PERF q%d floor ms=%.2f"%[q,(Time.get_ticks_usec()-t0)/240000.0])
	game.free();await process_frame;print("DEPOT_LOOK_COMPLETE");quit()
