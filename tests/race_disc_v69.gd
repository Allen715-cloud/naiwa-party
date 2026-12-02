extends SceneTree
## V69 debug: one 冲冲榜 bot from a given course point, logged every 0.1 s (position, step, ground, jump, sweeper).
var game
func _initialize():run.call_deferred()
func run():
	var start=64;var seconds=12.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--start="):start=int(a.substr(8))
		if a.begins_with("--seconds="):seconds=float(a.substr(10))
	Engine.physics_ticks_per_second=240;Engine.time_scale=4.0
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28391;game.host_game(1);game.set_process(false);game.set_physics_process(false);game.ui.hide();game.step_volume=0
	game.mode=4;game.load_map("攀登顶峰");game.attractions.refresh();game.arena_features.refresh();game.party.map_changed();game.party.reset();game.phase="playing";game.duration=180;game.time_left=180
	var b=null
	for q in game.players.values():
		if q.bot:b=q
		else:q.alive=false;q.position=Vector3(30,0,30)
	var pts=game.party.tide_routes[0];b.alive=true;b.position=pts[start]+Vector3.UP*.1;b.velocity=Vector3.ZERO;b.collision_layer=2
	await physics_frame
	var frames=int(seconds*60);var tick=0.0
	for f in frames:
		var dt=1.0/60;game.elapsed+=dt;game.time_left-=dt
		game.party.tick(dt);game.arena_features.tick(dt);game.attractions.tick(dt)
		tick+=dt
		if tick>.11:tick=0;game._bots()
		var jq=b.jump_queued
		b.simulate(dt,true);await physics_frame
		if f%6==0:print("DISC t=%.1f k=%d pos=%s g=%s jump=%s sweep=%s v=%s"%[f/60.0,int(game.party.race_step.get(b.pid,-1)),str(b.position.snapped(Vector3.ONE*.01)),b.grounded,jq,game.party.sweeper_coming(b),str(b.velocity.snapped(Vector3.ONE*.1))])
	game.free();await process_frame;quit()
