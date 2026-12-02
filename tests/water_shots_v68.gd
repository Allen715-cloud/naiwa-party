extends SceneTree
## V68: screenshots for the report - the flowing fountain, wading at shoulder depth, a jump-in splash, the
## park fountain, the depot docks without light beams (the 木头人 start comes from maps_render). Run windowed.
var game
var p
func _initialize():run.call_deferred()
func shot(name):
	for i in 3:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://captures/maps_v35/v68_%s.png"%name)
func advance(seconds:float):
	for i in int(seconds*60):
		game.elapsed+=1.0/60;p.simulate(1.0/60,true)
		await physics_frame
func look(from:Vector3,at:Vector3):game.camera.global_position=from;game.camera.look_at(at,Vector3.UP);game.camera.fov=62
func load_map(name):
	game.load_map(name);game.party.map_changed();game.attractions.refresh();game.arena_features.refresh();await process_frame
	for prop in game.redlight_props:
		prop.visible=false
		if prop is StaticBody3D:prop.collision_layer=0
	for body in game.guardian_bodies:body.collision_layer=0
	game.guardian.visible=false
func run():
	root.size=Vector2i(1280,800)
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28761;game.host_game(0);game.set_process(false);game.set_physics_process(false);game.ui.hide();game.step_volume=0
	game.phase="playing";game.mode=1;game.apply_graphics(2);p=game.local_player();p.set_character("maodie");p.alive=true;p.collision_layer=2
	await load_map("奶蛙洗浴中心")
	p.position=Vector3(-20,0,-2);await advance(1.0)
	look(Vector3(7.5,3.2,0.5),Vector3(0,1.6,-7.2));await shot("fountain")
	look(Vector3(3.5,.9,-1.5),Vector3(0,.6,-6.5));await shot("fountain_close")
	# Wading at shoulder depth (耄耋, then 奶蛙).
	p.position=Vector3(-4.5,-1.44,-4.0);p.velocity=Vector3.ZERO;p.yaw=PI*.75;await advance(.6)
	look(Vector3(-1.6,1.4,-.6),Vector3(-4.5,-.1,-4.0));await shot("wade_maodie")
	p.set_character("naifrog");p.position=Vector3(-4.5,-1.44,-4.0);await advance(.6)
	look(Vector3(-1.6,1.6,-.6),Vector3(-4.5,.2,-4.0));await shot("wade_naifrog")
	p.set_character("maodie");p.position=Vector3(-4.5,-1.44,-4.0);p.yaw=0.0;await advance(.6)
	look(Vector3(-4.5,.9,-8.2),Vector3(-4.5,.5,-4.0));await shot("wade_front")
	# Walking through the water: wake rings and kicked-up spray.
	p.set_character("maodie");p.position=Vector3(-9.0,-1.44,-14.0);p.yaw=-PI/2;p.wish=Vector2(0,-1);p.sprint=true;await advance(1.1)
	look(p.position+Vector3(2.5,2.6,4.5),p.position+Vector3(0,.4,0));await shot("wade_move")
	p.wish=Vector2.ZERO
	# Jumping in: the entry splash a moment after hitting the water.
	p.position=Vector3(-4.0,2.5,-12.0);p.velocity=Vector3(0,-6,0)
	for i in 120:
		await advance(1.0/60)
		if p.position.y<-.35:break
	await advance(.12)
	look(Vector3(-8.5,2.6,-6.5),Vector3(-4.0,.2,-12.0));await shot("splash")
	await load_map("奶蛙游乐园");p.position=Vector3(-20,0,-30);await advance(1.0)
	look(Vector3(15,6.5,13),Vector3(3.5,2.6,3.5));await shot("park_fountain")
	await load_map("快递分拣中心");p.position=Vector3(-40,0,30);await advance(.5)
	look(Vector3(0,9,0),Vector3(0,3,-28));await shot("depot_docks")
	look(Vector3(-24,6,-6),Vector3(-24,3,-24));await shot("depot_stairs")
	print("WATER_SHOTS_DONE")
	quit()
