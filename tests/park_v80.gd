extends SceneTree
## V80 奶蛙乐园: no queue rails by the pirate ship; one trampoline, on the lawn left of the flume tower's stairs;
## the pirate ship, teacups and frog carousel speed up while someone rides them (and settle back when empty);
## you walk straight up the flume tower's stairs; launched off a trampoline you can steer and brake in the air.
var game
var p
var results=[]
func _initialize():run.call_deferred()
func check(ok,label,data=""):
	results.append({"ok":ok,"label":label,"data":str(data)});print("PARK80 ",("PASS " if ok else "FAIL "),label," ",data)
func step(n:int):
	for i in n:
		game.elapsed+=1.0/60;game.attractions.tick(1.0/60)
		for q in game.players.values():q.simulate(1.0/60,true)
		await physics_frame
func place(at:Vector3,yaw:=0.0):
	p.position=at;p.velocity=Vector3.ZERO;p.push=Vector3.ZERO;p.yaw=yaw;p.wish=Vector2.ZERO;p.alive=true;p.collision_layer=2
	game.attractions.flights.erase(p.pid);game.attractions.launch_until.erase(p.pid)
func on_body(body:Node3D,offset:Vector3)->Vector3:
	var top=body.global_position+offset+Vector3.UP*12
	var hit=game._ray(top,top-Vector3.UP*20,[p.get_rid()])
	return hit.position+Vector3.UP*.05 if hit else body.global_position+offset
func run():
	Engine.physics_ticks_per_second=60
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28580;game.host_game(0);game.set_physics_process(false);game.set_process(false);game.ui.hide();game.step_volume=0
	game.mode=3;game.phase="playing";game.load_map("奶蛙游乐园");game.attractions.refresh();await physics_frame
	p=game.local_player();p.set_character("maodie")
	var f=game.room.get_node("Furniture")
	var rails=f.get_children().filter(func(n):return str(n.get_meta("module_key","")).begins_with("queue_rail"))
	var tramps=f.get_children().filter(func(n):return str(n.get_meta("module_key",""))=="trampoline")
	var stairs:Node3D=f.get_children().filter(func(n):return str(n.get_meta("module_key",""))=="wood_stairs10")[0]
	var left=stairs.to_local(tramps[0].global_position) if tramps.size()>0 else Vector3.ZERO
	check(rails.is_empty() and tramps.size()==1 and left.x<-7.0 and left.x>-10.0 and absf(left.z)<6.0,"no queue rails; one trampoline, on the lawn left of the flume tower's stairs","trampoline at stairs-local %s"%str(left.snapped(Vector3.ONE*.1)))
	# Rides speed up while ridden.
	var a=game.attractions
	# (V82: onto the open deck between the benches - the boat's hanger arms at z +-1.6 are solid now)
	for spec in [["pirate_ship","Boat",Vector3(2.0,0,.6)],["teacups","Deck",Vector3(3.0,0,0)],["carousel","Deck",Vector3(3.0,0,0)]]:
		var ride:Node3D=f.get_children().filter(func(n):return str(n.get_meta("module_key",""))==spec[0])[0]
		var key=str(game.room.get_path_to(ride))
		await step(2);place(on_body(ride.get_node(spec[1]),ride.global_basis*spec[2]));await step(3)
		var calm=float(a.ride_speed.get(key,1.0))
		await step(60*3);var busy=float(a.ride_speed.get(key,1.0))
		place(Vector3(0,.06,30));await step(60*3);var after=float(a.ride_speed.get(key,1.0))
		check(calm<1.1 and busy>1.8 and after<busy-.5,"%s speeds up while someone rides it, and settles back after"%spec[0],"speed %.2f -> %.2f -> %.2f"%[calm,busy,after])
	# The flume tower's stairs: walk up, no jumping.
	var bottom=stairs.to_global(Vector3(0,0,9.5));bottom.y=.06
	var up=-stairs.global_basis.z;place(bottom,atan2(-up.x,-up.z));p.wish=Vector2(0,-1)
	var jumped=false;var top_y=0.0
	for i in 60*6:
		await step(1);top_y=maxf(top_y,p.position.y)
		if p.velocity.y>6.0:jumped=true
	p.wish=Vector2.ZERO
	var on_deck=stairs.to_local(p.position).z<-7.6
	check(top_y>9.95 and on_deck and not jumped,"the flume tower's stairs walk straight up onto the deck (no hopping at the top)","reached y %.2f, stairs-local z %.2f"%[top_y,stairs.to_local(p.position).z])
	# Trampoline: steer in the air.
	var t:Node3D=tramps[0];var dist={}
	for hold in ["none","forward","back"]:
		place(t.global_position+Vector3.UP*1.25,0.0);await step(2)
		var start=p.position;var air=false;var landed=false
		for i in 60*4:
			p.wish={"none":Vector2.ZERO,"forward":Vector2(0,-1),"back":Vector2(0,1)}[hold] if a.flights.has(p.pid) else Vector2.ZERO
			await step(1)
			if a.flights.has(p.pid):air=true
			elif air and p.grounded:landed=true;break
		dist[hold]=Vector2(p.position.x-start.x,p.position.z-start.z).dot(Vector2(0,-1))
	p.wish=Vector2.ZERO
	check(dist.forward>dist.none+5.0 and dist.back<dist.none-8.0 and absf(dist.none)<6.0,"off the trampoline you steer in the air: push to go further, pull back to come back, let go for its own small hop","forward %.1f, none %.1f, back %.1f"%[dist.forward,dist.none,dist.back])
	var fails=results.filter(func(x):return not x.ok)
	FileAccess.open("res://captures/maps_v35/park_v80.json",FileAccess.WRITE).store_string(JSON.stringify(results,"  "))
	print("PARK_V80 ",results.size()," checks, ",fails.size()," failures")
	game.free();await process_frame;quit()
