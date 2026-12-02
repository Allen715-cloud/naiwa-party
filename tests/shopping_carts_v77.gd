extends SceneTree
## V77 小超市 shopping carts: three carts; E pushes one (you walk behind the handle) at 2.5x the run speed,
## toward where you look; shelves and counters stop it (it never ends up inside one); hard crashes count and
## the 4th blows it up (pusher let go, cart gone, back home after 6 s); a player on foot in the way is bowled
## over; E again lets go. Also screenshots (run windowed for them).
var game
var p
var results=[]
func _initialize():run.call_deferred()
func check(ok,label,data=""):
	results.append({"ok":ok,"label":label,"data":str(data)});print("CARTS ",("PASS " if ok else "FAIL "),label," ",data)
func step(n:int):
	for i in n:
		game.elapsed+=1.0/60;game.attractions.tick(1.0/60)
		for q in game.players.values():q.simulate(1.0/60,true)
		await physics_frame
func shot(name):
	for i in 3:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://captures/v77/%s.png"%name)
func run():
	Engine.physics_ticks_per_second=60
	root.size=Vector2i(1440,900);DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://captures/v77"))
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28550;game.host_game(0);game.set_physics_process(false);game.set_process(false);game.ui.hide();game.step_volume=0;game.apply_graphics(2)
	game.mode=3;game.phase="playing";game.load_map("小超市");game.attractions.refresh();game.arena_features.refresh();await physics_frame
	p=game.local_player();p.set_character("maodie");p.alive=true;p.collision_layer=2
	var carts=game.attractions.carts
	check(carts.carts.size()==3 and carts.carts.all(func(c):return not carts.blocked(c,c.pos,c.yaw)),"three carts in the store, each parked clear",carts.carts.size())
	var c=carts.carts[0]
	p.position=Vector3(c.pos.x-3.0,.06,c.pos.y);p.velocity=Vector3.ZERO;await step(3)
	var took=game.attractions.interact(p)
	await step(2)
	var behind=c.node.to_local(p.position)
	check(took and carts.pushing(p)==c and absf(behind.x-carts.PUSHER.x)<.3 and absf(behind.z)<.3,"E behind a cart: you push it, walking behind the handle","local %s"%str(behind.snapped(Vector3.ONE*.01)))
	# Push along the power aisle (+x here: look that way) and time the speed.
	p.yaw=-PI/2;p.wish=Vector2(0,-1);var speed=0.0
	for i in 70:
		await step(1);speed=maxf(speed,c.vel.length())
		if i==20:
			p.animate(1.0/60,false,true,3,false,0.0)
			game.camera.global_position=c.node.to_global(Vector3(-4,7.5,9));game.camera.look_at(c.node.to_global(Vector3(-1.2,1.6,0)));await shot("cart_push")
		if c.hits>0:break
	check(speed>10.4 and speed<10.8,"pushing runs at 2.5x the walking speed (10.75)","%.1f"%speed)
	var eye=carts.view_point(p);var eye_local=c.node.to_local(eye) if eye!=null else Vector3.ZERO
	check(eye!=null and eye_local.y>4.5 and eye_local.x<-2.15,"the pusher looks from above the handle (3.7 high), so the aisle ahead shows","eye at cart-local %s"%str(eye_local.snapped(Vector3.ONE*.01)))
	# Ram things with the cross-aisle cart: push along the aisle until it hits something, pull back, again; 4th explodes.
	p.wish=Vector2.ZERO;game.attractions.interact(p);await step(2)
	c=carts.carts[2];p.position=c.node.to_global(carts.PUSHER);p.velocity=Vector3.ZERO;await step(2);game.attractions.interact(p)
	var crashes=[];var t=0;var exploded=false;var overlap=false
	p.yaw=-PI/2
	while t<60*40:
		var before=c.hits
		p.wish=Vector2(0,-1);await step(1);t+=1
		if c.dead>0:exploded=true;break
		if carts.blocked(c,c.pos,c.yaw):overlap=true
		if t%30==0 and OS.get_cmdline_user_args().has("--trace"):print("TRACE t=%d pos %s yaw %.2f vel %s hits %d blocked %s driver %d"%[t,str(c.pos.snapped(Vector2.ONE*.01)),c.yaw,str(c.vel.snapped(Vector2.ONE*.1)),c.hits,carts.blocked(c,c.pos,c.yaw),c.driver])
		if c.hits>before:
			crashes.append(c.hits);p.wish=Vector2(0,1);await step(40);t+=40
	check(not overlap,"a cart never ends up inside a shelf or counter")
	check(exploded and crashes.size()>=3 and carts.pushing(p).is_empty() and p.collision_layer==2 and not c.node.visible,"the 4th hard crash blows the cart up and lets the pusher go","crashes %s"%str(crashes))
	var home=Vector2(c.home.x,c.home.y)
	await step(60*7)
	check(c.node.visible and c.dead==0.0 and c.pos.distance_to(home)<.05 and c.hits==0,"6 s later the cart is back where it was parked")
	# Bowling over a player on foot.
	var other=game._add_player(-70,"路人",true,"naifrog");other.alive=true;other.collision_layer=2
	var c2=carts.carts[2]  # back home in the open cross aisle
	p.position=c2.node.to_global(carts.PUSHER);p.velocity=Vector3.ZERO;await step(2)
	game.attractions.interact(p);var fwd=c2.node.global_basis.x;fwd.y=0;fwd=fwd.normalized()
	other.position=c2.node.global_position+fwd*7.0;other.position.y=.06;other.velocity=Vector3.ZERO
	p.yaw=atan2(-fwd.x,-fwd.z);p.wish=Vector2(0,-1);var start=other.position;var hits0=c2.hits
	for i in 90:
		await step(1)
		if other.position.distance_to(start)>2.5:break
	p.wish=Vector2.ZERO
	check(other.position.distance_to(start)>2.5 and c2.hits>hits0,"a player on foot in the way is bowled over (and it counts)","moved %.1f"%other.position.distance_to(start))
	game.attractions.interact(p);await step(2)
	check(carts.pushing(p).is_empty() and p.collision_layer==2,"E again lets go of the cart")
	# V78: E at the front or side climbs into the basket (one rider); E behind still pushes - and takes the rider along.
	other.position=c2.node.to_global(Vector3(2.4,0,0));other.position.y=.06;other.velocity=Vector3.ZERO;await step(2)
	var climbed=game.attractions.interact(other);await step(2)
	var third=game._add_player(-71,"第三个",true,"maodie");third.alive=true;third.collision_layer=2
	third.position=c2.node.to_global(Vector3(0,0,2.4));third.position.y=.06;await step(2)
	var full=not game.attractions.interact(third)
	check(climbed and carts.riding(other)==c2 and other.position.distance_to(c2.node.to_global(carts.SEAT))<.1 and full and carts.pushing(other).is_empty(),"E at the front climbs into the basket (only one rider fits)")
	p.position=c2.node.to_global(Vector3(-3.2,0,0));p.position.y=.06;p.velocity=Vector3.ZERO;await step(2)
	game.attractions.interact(p)
	var rode_from=other.position;fwd=c2.node.global_basis.x;fwd.y=0;fwd=fwd.normalized();p.yaw=atan2(-fwd.x,-fwd.z);p.wish=Vector2(0,-1)
	await step(30);p.wish=Vector2.ZERO;await step(20)
	check(carts.pushing(p)==c2 and other.position.distance_to(rode_from)>3.0 and other.position.distance_to(c2.node.to_global(carts.SEAT))<.15 and carts.view_point(other)==null,"E behind pushes, and the rider goes along in the basket","rider moved %.1f"%other.position.distance_to(rode_from))
	game.attractions.interact(other);await step(3)
	check(carts.riding(other).is_empty() and other.collision_layer==2 and other.position.distance_to(c2.node.global_position)<4.5,"E again climbs out beside the cart","at %s"%str(other.position.snapped(Vector3.ONE*.1)))
	game.attractions.interact(p);await step(2);game._remove_player(-71)
	# State round trip (what peers receive).
	var s=carts.state();carts.apply_state(s)
	check(s.size()==3 and carts.carts[2].target.distance_to(Vector3(c2.pos.x,c2.pos.y,c2.yaw))<.02,"cart state goes over the network",str(s[1]))
	game._remove_player(-70)
	var fails=results.filter(func(r):return not r.ok)
	FileAccess.open("res://captures/maps_v35/shopping_carts_v77.json",FileAccess.WRITE).store_string(JSON.stringify(results,"  "))
	print("SHOPPING_CARTS_V77 ",results.size()," checks, ",fails.size()," failures")
	game.free();await process_frame;quit()
