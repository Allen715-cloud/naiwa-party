extends SceneTree
## V37 奶蛙游乐园 rides, with the real player body and physics:
##  slide tower (walk up the stairs, slide down the chute), trampolines (bounce height),
##  teacups (turning deck carries riders), pirate ship (swings and carries riders),
##  V45 bumper cars (E to drive at 2.5x run speed, the 4th crash blows the car up).
var game
var p
var results=[]
func _initialize():run.call_deferred()
func check(ok,label,data=""):
	results.append({"ok":ok,"label":label,"data":str(data)});print("RIDE ",("PASS " if ok else "FAIL "),label," ",data)
func step(n,ride=false):
	for i in n:
		if ride:game.elapsed+=1.0/60;game.attractions.tick(1.0/60)
		await physics_frame;p.simulate(1.0/60,true)
func reset(pos):
	p.alive=true;p.finished=false;p.position=pos+Vector3.UP*.05;p.velocity=Vector3.ZERO;p.push=Vector3.ZERO;p.wish=Vector2.ZERO;p.sprint=false;p.crouch_wish=false;p.crouching=false;p.apply_body();p.jump_queued=false;p.carry_kind=0;p.collision_layer=2
	game.attractions.flights.clear();game.attractions.launch_until.clear();p.floor_snap_length=.2
	await step(4)
func face(target:Vector3):
	var d=target-p.position;p.yaw=atan2(-d.x,-d.z);p.wish=Vector2(0,-1)
func run():
	Engine.physics_ticks_per_second=240;Engine.time_scale=4.0
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28377;game.host_game(0);game.set_process(false);game.set_physics_process(false);game.phase="playing";game.mode=3;game.ui.hide();game.step_volume=0
	game.party.set_process(false);game.vfx.set_process(false);game.arena_features.set_process(false);p=game.local_player()
	game.load_map("奶蛙游乐园");game.attractions.refresh();game.elapsed=0;await physics_frame;await physics_frame
	var a=game.attractions
	check(a.slides.size()==2 and a.carousels.size()==2 and a.swings.size()==1 and a.wheels.size()==1 and a.pads.size()==1,"rides registered (V80: one trampoline)","slides=%d carousels=%d swings=%d wheels=%d pads=%d"%[a.slides.size(),a.carousels.size(),a.swings.size(),a.wheels.size(),a.pads.size()])
	check(game.arena_half.x>27 and game.finish_z<-29,"map size follows the layout","half=%s finish=%s guardian=%s"%[game.arena_half,game.finish_z,game.guardian.position])
	for ch in ["maodie","naifrog"]:
		p.set_character(ch)
		# Slide: from the foot of the stairs walk up to the deck, then onto the chute.
		var tower=game.room.get_node("Furniture").find_child("park_slide*",false,false)
		await reset(tower.to_global(Vector3(-12.2,0,0)))
		var top=tower.to_global(Vector3(0,6,0));var best_y=0.0
		for i in 240:
			face(top);await step(1);best_y=maxf(best_y,p.position.y)
			if p.position.y>5.9 and tower.to_local(p.position).x>-1.0:break
		check(p.position.y>5.9,ch+" walks up the slide stairs to the 1.5 m deck","y=%.2f best=%.2f"%[p.position.y,best_y])
		var bottom=tower.to_global(Vector3(11.5,0,0));var max_speed=0.0
		for i in 360:
			face(bottom);await step(1);max_speed=maxf(max_speed,p.velocity.length())
			if tower.to_local(p.position).x>10.6 and p.position.y<1.0:break
		var q=tower.to_local(p.position)
		check(q.x>10.0 and p.position.y<1.0 and max_speed>6.0,ch+" slides down the chute to the run-out","local=%s max_speed=%.1f"%[q,max_speed])
	p.set_character("maodie")
	# Trampoline: hop onto the mat and get launched well above a normal jump.
	var tramp=game.room.get_node("Furniture").find_child("trampoline*",false,false)
	await reset(tramp.to_global(Vector3(0,1.15,0)))
	var peak=0.0
	for i in 150:
		await step(1);peak=maxf(peak,p.position.y)
	check(peak>9.8 and peak<11.0,"trampoline bounces a player to 2.5 m","peak=%.2f launches=%d"%[peak,a.launches])
	var cups=game.room.get_node("Furniture").find_child("teacups*",false,false);var ship0=game.room.get_node("Furniture").find_child("pirate_ship*",false,false)
	check(float(cups.get_meta("spin"))>=.9 and float(ship0.get_meta("period"))<=6.5,"teacups spin faster, pirate ship swings a little faster","spin=%s period=%s"%[cups.get_meta("spin"),ship0.get_meta("period")])
	# Turning decks: stand on a teacup / bumper car and get carried round.
	for key in ["teacups"]:
		var ride=game.room.get_node("Furniture").find_child(key+"*",false,false);var deck=ride.get_node("Deck")
		game.elapsed=0;a.tick(0)
		var shape_pos=Vector3.ZERO;var top_y=0.0
		for c in deck.get_children():
			if c is CollisionShape3D and c.position.length()>2.5:shape_pos=c.global_position;top_y=c.global_position.y+(c.shape.height/2 if c.shape is CylinderShape3D else c.shape.size.y/2);break
		await reset(Vector3(shape_pos.x,top_y,shape_pos.z))
		var start=p.position
		await step(150,true)
		check(p.position.distance_to(start)>1.5 and p.position.y>top_y-.3,key+" carries a rider","moved=%.2f y=%.2f top=%.2f"%[p.position.distance_to(start),p.position.y,top_y])
	# Bumper cars: get in with E, drive at 2.5x run speed, crash four times and the car blows up.
	var rink=game.room.get_node("Furniture").find_child("bumper_cars*",false,false);var b=a.bumper
	check(b.cars.size()==4 and b.rink==rink,"bumper rink has four drivable cars","cars=%d"%b.cars.size())
	var car=b.cars[0]
	await reset(car.node.global_position+rink.global_basis*Vector3(0,0,2.2))
	var got_in=a.interact(p);var seated=b.driving(p)==car
	var got_out=a.interact(p)
	check(got_in and seated and got_out and b.driving(p).is_empty() and p.collision_layer==2,"E gets into a bumper car and E gets out again","in=%s out=%s at=%s"%[got_in,got_out,rink.to_local(p.position)])
	await reset(car.node.global_position+rink.global_basis*Vector3(0,0,2.2));a.interact(p)
	var dirw=rink.global_basis*Vector3(1,0,0);var top_speed=0.0;var max_hits=0
	# Ram the far wall, back off a little after each crash, ram it again.
	var reverse_left=0
	for i in 1500:
		p.look_yaw=atan2(-dirw.x,-dirw.z);p.look_ready=true;p.wish=Vector2(0,1) if reverse_left>0 else Vector2(0,-1);reverse_left-=1
		var hits_before=car.hits
		await step(1,true);top_speed=maxf(top_speed,car.vel.length());max_hits=maxi(max_hits,car.hits)
		if car.hits>hits_before:reverse_left=50
		if b.explosions>0:break
	check(top_speed>16.5,"bumper car reaches 2.5x running speed","top=%.1f (run 7.0)"%top_speed)
	check(b.explosions==1 and car.dead>0 and not car.node.visible,"the 4th crash blows the car up","explosions=%d hits=%d"%[b.explosions,max_hits])
	check(b.cars[1].dead==0 and b.cars[1].hits==0,"an empty car that gets rammed never blows up","hits=%d"%b.cars[1].hits)
	check(b.driving(p).is_empty() and p.collision_layer==2 and (p.velocity.y>8 or p.push.length()>8),"the blast throws the driver","vy=%.1f push=%.1f"%[p.velocity.y,p.push.length()])
	await step(400,true)
	check(car.dead==0 and car.node.visible and car.hits==0,"the car comes back after the blast")
	# Pirate ship: stand on the deck and swing with it.
	var ship=game.room.get_node("Furniture").find_child("pirate_ship*",false,false)
	game.elapsed=0;a.tick(0)
	await reset(ship.to_global(Vector3(2.0,2.85,0)))
	var lowest=99.0;var highest=-99.0
	for i in 300:
		await step(1,true);lowest=minf(lowest,p.position.y);highest=maxf(highest,p.position.y)
	var boat=ship.get_node("Boat")
	check(highest-lowest>1.0 and p.position.y>2.0 and boat.global_position.distance_to(ship.to_global(ship.get_meta("pivot")))<.01,"pirate ship swings with a rider aboard","y range %.2f..%.2f"%[lowest,highest])
	var fails=results.filter(func(r):return not r.ok)
	FileAccess.open("res://captures/maps_v35/park_rides.json",FileAccess.WRITE).store_string(JSON.stringify(results,"  "))
	print("PARK_RIDES_V37 ",results.size()," checks, ",fails.size()," failures")
	game.free();await process_frame;quit()
