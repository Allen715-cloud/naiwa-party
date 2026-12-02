extends SceneTree
## V126: 奶蛙 (or --char=maodie) pushing a supermarket cart and sitting in its basket. Windowed:
##   Godot --path . -s res://tests/cart_shots_v126.gd -- [--char=maodie] [--tag=before]
## -> captures/v126/<tag><char>_*.png; MISS = how far each fist falls short of the handle (world units).
const DT=1.0/60
var game
var p
var cam:Camera3D
var who="naifrog"
var tag=""
var out="res://captures/v126"
func _initialize():run.call_deferred()
func step(wish:Vector2,q=null):
	await physics_frame
	for x in ([p] if q==null else [p,q]):
		x.wish=wish if x==p else Vector2.ZERO;x.simulate(DT,true);x.animate(DT,true,true,game.mode,false,0)
	game.elapsed+=DT;game.attractions.tick(DT)
	await process_frame
func view(at:Vector3,look:Vector3,fov:=46.0):cam.global_position=at;cam.look_at(look);cam.fov=fov;cam.current=true
func shot(name:String):
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s%s_%s.png"%[out,tag,who,name]);print("SHOT ",name)
func misses(x)->String:
	var h=x.laugh_pose.human
	if h==null:return "(no hands)"
	return "R %.3f  L %.3f"%[float(h.probe.get("missL",-1))*x.body_scale(),float(h.probe.get("missR",-1))*x.body_scale()]
func run():
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--char="):who=a.substr(7)
		if a.begins_with("--tag="):tag=a.substr(6)+"_"
	DisplayServer.window_set_size(Vector2i(1440,900))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28831;game.host_game(0);game.step_volume=0
	game.set_process(false);game.set_physics_process(false);game.set_process_unhandled_input(false)
	game.ui.hide();game.phase="playing";game.guardian.hide();game.lamp.hide()
	for n in game.redlight_props:n.hide()
	game.load_map("小超市")
	game.attractions.refresh();game.arcade.refresh();game.arena_features.refresh();game.party.map_changed()
	game.mode=9;game.light_state=0;game.apply_graphics(2);game.third_person=true
	var d=game.party.dark;d.lights_on=true;d.set_process(false);d.torch.visible=false;d.lightning.visible=false
	for i in 6:await physics_frame
	cam=game.camera
	p=game.local_player();p.alive=true;p.nickname=""
	if p.character_id!=who:p.set_character(who)
	var carts=game.attractions.carts
	if carts.carts.is_empty():print("NO CARTS");quit();return
	# the cart with the most room round it
	var cart=carts.carts[0];var best=-1.0
	for c in carts.carts:
		var room=0.0
		for k in 16:
			var dir=Vector3.FORWARD.rotated(Vector3.UP,k*TAU/16)
			var hit=game._ray(c.node.global_position+Vector3.UP*1.0,c.node.global_position+Vector3.UP*1.0+dir*9.0)
			room+=(hit.position-c.node.global_position).length() if hit else 9.0
		if room>best:best=room;cart=c
	var n:Node3D=cart.node;var fx:Vector3=n.global_basis.x;var rz:Vector3=n.global_basis.z
	# push: E from behind the handle
	p.position=n.to_global(Vector3(-3.0,0,0))+Vector3.UP*.05;p.yaw=atan2(-fx.x,-fx.z);p.look_ready=false;p.velocity=Vector3.ZERO
	for i in 5:await step(Vector2.ZERO)
	print("PUSHING ",carts.interact(p))
	for i in 40:await step(Vector2.ZERO)
	var at=n.global_position
	print("PUSH still MISS ",misses(p))
	for v in [["push_side",-rz*6.5+fx*-1.2+Vector3.UP*2.4,at-fx*2.4+Vector3.UP*1.9],["push_back",-fx*8.0-rz*2.5+Vector3.UP*3.4,at-fx*2.4+Vector3.UP*2.0],
			["push_front",fx*6.5+rz*3.0+Vector3.UP*4.8,at-fx*2.4+Vector3.UP*2.2],["push_hands",-rz*3.6-fx*3.4+Vector3.UP*3.2,at-fx*2.3+Vector3.UP*2.1]]:
		view(at+v[1],v[2]);await step(Vector2.ZERO);await shot(v[0])
	for i in 50:
		p.yaw=atan2(-fx.x,-fx.z);await step(Vector2(0,-.5))
	at=n.global_position;fx=n.global_basis.x;rz=n.global_basis.z
	view(at-rz*6.5-fx*1.5+Vector3.UP*2.4,at-fx*2.4+Vector3.UP*1.9);await shot("push_walking")
	print("PUSH walking MISS ",misses(p))
	carts.interact(p)
	for i in 30:await step(Vector2.ZERO)
	# ride: E from the side climbs into the basket
	p.position=n.global_position+rz*2.6+Vector3.UP*.05;p.velocity=Vector3.ZERO
	for i in 5:await step(Vector2.ZERO)
	print("RIDING ",carts.interact(p))
	for i in 40:await step(Vector2.ZERO)
	at=n.global_position
	for v in [["ride_side",-rz*6.5+Vector3.UP*3.4,at+Vector3.UP*2.6],["ride_front",fx*6.5+rz*2.0+Vector3.UP*4.2,at+Vector3.UP*2.6],
			["ride_back",-fx*6.5+rz*2.5+Vector3.UP*5.0,at+Vector3.UP*2.4],["ride_above",-fx*1.5+Vector3.UP*7.0+rz*.5,at+Vector3.UP*1.8]]:
		view(at+v[1],v[2]);await step(Vector2.ZERO);await shot(v[0])
	print("CART_SHOTS_DONE");quit()
