extends SceneTree
## V65: screenshots of the arcade machines in action, for the report. Run windowed.
var game
var p
func _initialize():run.call_deferred()
func shot(name):
	for i in 3:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://captures/maps_v35/arcade_action_%s.png"%name)
func advance(seconds:float):
	for i in int(seconds*60):
		game.elapsed+=1.0/60;game.arcade.tick(1.0/60);game.attractions.tick(1.0/60);p.simulate(1.0/60,true)
		await physics_frame
func machine(kind:String,index:=0):
	var found=[]
	for key in game.arcade.machines:
		if game.arcade.machines[key].kind==kind:found.append(key)
	return found[index]
func look(from:Vector3,at:Vector3):game.camera.global_position=from;game.camera.look_at(at,Vector3.UP);game.camera.fov=62
func run():
	root.size=Vector2i(1280,800)
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28695;game.host_game(0);game.set_process(false);game.set_physics_process(false);game.ui.hide();game.step_volume=0
	game.load_map("电玩城");game.phase="playing";game.mode=3;game.apply_graphics(2);await process_frame
	game.arcade.refresh();game.attractions.refresh();p=game.local_player();p.set_character("maodie");p.alive=true;p.collision_layer=2
	# The giant claw lifting a player out.
	var key=machine("crane");var m=game.arcade.machines[key];game.arcade.cycles.erase(key)
	p.position=m.node.to_global(Vector3(-2.0,.06,-1.5));p.velocity=Vector3.ZERO;await advance(.1)
	game.arcade.start_cycle(key,0);await advance(4.6)
	look(m.node.to_global(Vector3(-1,6,13)),m.node.to_global(Vector3(-1,5,-1)));await shot("crane")
	await advance(3.2)
	# Whack-a-mole with moles up.
	key=machine("moles");m=game.arcade.machines[key];game.arcade.start_cycle(key,0)
	var pops=game.arcade.cycles[key].pops;await advance(float(pops[2][0])+.3)
	look(m.node.to_global(Vector3(0,7.5,7)),m.node.to_global(Vector3(0,3,0)));await shot("moles")
	# The punch bag out.
	key=machine("boxing");m=game.arcade.machines[key];game.arcade.start_cycle(key,0);await advance(.72)
	look(m.node.to_global(Vector3(5.5,4.5,3.5)),m.node.to_global(Vector3(0,3.6,1.2)));await shot("boxing")
	# Basketballs rolling down the lane.
	key=machine("hoops",3);m=game.arcade.machines[key];game.arcade.start_cycle(key,0);await advance(2.6)
	look(m.node.to_global(Vector3(5.5,7,4)),m.node.to_global(Vector3(0,3,0)));await shot("hoops")
	# Coins spilling out of a coin pusher.
	key=machine("pusher");m=game.arcade.machines[key];game.arcade.start_cycle(key,0);await advance(.9)
	look(m.node.to_global(Vector3(-4,4,7)),m.node.to_global(Vector3(0,1.5,2.5)));await shot("coins")
	print("ARCADE_SHOTS_DONE")
	quit()
