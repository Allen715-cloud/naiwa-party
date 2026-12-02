extends SceneTree
## V83 big Ferris wheel in the park: 10 open cabins hanging between two rims; through a whole turn nothing that
## turns (rims, spokes) touches a cabin, and no cabin touches the frame or the ground; a rider standing in a cabin
## rides a full turn without being pushed about; near the top you can jump from one cabin into the next.
var game
var p
var results=[]
func _initialize():run.call_deferred()
func check(ok,label,data=""):
	results.append({"ok":ok,"label":label,"data":str(data)});print("WHEEL83 ",("PASS " if ok else "FAIL "),label," ",data)
func step(n:int):
	for i in n:
		game.elapsed+=1.0/60;game.attractions.tick(1.0/60)
		for q in game.players.values():q.simulate(1.0/60,true)
		await physics_frame
func place(at:Vector3,yaw:=0.0):
	p.position=at;p.velocity=Vector3.ZERO;p.push=Vector3.ZERO;p.yaw=yaw;p.wish=Vector2.ZERO;p.alive=true;p.collision_layer=2
func turn_to(w:Node3D,a:float):
	# wheel angle a (radians): elapsed = a / speed
	game.elapsed=a/float(w.get_meta("wheel_speed"));game.attractions.tick(0);await physics_frame;await physics_frame
func run():
	Engine.physics_ticks_per_second=60
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28596;game.host_game(0);game.set_physics_process(false);game.set_process(false);game.ui.hide();game.step_volume=0
	game.mode=3;game.phase="playing";game.load_map("奶蛙游乐园");game.attractions.refresh();await physics_frame
	for prop in game.redlight_props:prop.visible=false
	p=game.local_player()
	var a=game.attractions;var w:Node3D=a.wheels[0];var cabins=w.get_node("Cabins").get_children()
	check(str(w.get_meta("module_key"))=="big_wheel" and cabins.size()==10 and float(w.get_meta("wheel_radius"))>=10.0,"the park's Ferris wheel is the big one: 10 cabins on a radius of %.1f"%float(w.get_meta("wheel_radius")))
	# 1. clearance through a whole turn
	var space=game.room.get_world_3d().direct_space_state;var clashes={}
	for k in 72:
		await turn_to(w,k*TAU/72)
		for c in cabins:
			for s in c.get_children():
				if not s is CollisionShape3D or str(s.name).begins_with("Auto_Yoke"):continue   # the yoke rides on its hanger bar
				var q=PhysicsShapeQueryParameters3D.new();q.shape=s.shape;q.transform=s.global_transform;q.collision_mask=1;q.exclude=[c.get_rid()];q.margin=-.02
				for hit in space.intersect_shape(q,8):
					var other=hit.collider;var shape=other.shape_owner_get_owner(other.shape_find_owner(hit.shape)) if other is CollisionObject3D else null
					if shape and str(shape.name).begins_with("Auto_Hanger"):continue
					clashes[str(c.name)+" x "+str(other.name)+"/"+(str(shape.name) if shape else "?")]=true
	check(clashes.is_empty(),"through a whole turn no cabin touches the rims, spokes, frame, ground or another cabin","%d clashes %s"%[clashes.size(),str(clashes.keys().slice(0,6))])
	# 2. ride a whole turn standing in a cabin
	for who in ["maodie","naifrog"]:
		p.set_character(who)
		var cabin:Node3D=cabins[0];await turn_to(w,-PI/2)   # cabin 0 at the bottom
		place(cabin.to_global(Vector3(-.6,.08,-.2)));await step(10)
		var start=cabin.to_local(p.position);var drift=0.0;var jolt=0.0;var last=start
		for i in int(TAU/float(w.get_meta("wheel_speed"))*60):
			await step(1)
			var l=cabin.to_local(p.position);drift=maxf(drift,l.distance_to(start));jolt=maxf(jolt,l.distance_to(last));last=l
		check(drift<.5 and jolt<.08 and absf(last.x)<1.7 and absf(last.z)<1.5,"%s rides a whole turn standing in a cabin, not pushed about"%who,"drift %.2f, largest step %.3f, end %s"%[drift,jolt,str(last.snapped(Vector3.ONE*.01))])
	# 3. jump from cabin 1 into cabin 0 near the top (cabin 0 at 72 degrees, cabin 1 at 108: level, 6.5 apart)
	for who in ["maodie","naifrog"]:
		p.set_character(who)
		var from:Node3D=cabins[1];var to:Node3D=cabins[0];await turn_to(w,deg_to_rad(72.0))
		var dir=(to.global_position-from.global_position);dir.y=0;dir=dir.normalized()
		place(from.to_global(Vector3(0,.08,-.3))-dir*.9,atan2(-dir.x,-dir.z));await step(5)
		p.wish=Vector2(0,-1);p.sprint=true;var landed=false
		for i in 60*4:
			if i==14:p.jump_queued=true
			await step(1)
			var l=to.to_local(p.position)
			if p.grounded and i>20 and absf(l.x)<1.7 and absf(l.z)<1.5 and l.y>-.1 and l.y<1.6:landed=true;break
			if i>40 and p.grounded:p.wish=Vector2.ZERO
		p.wish=Vector2.ZERO;p.sprint=false
		check(landed,"%s jumps from one cabin into the next near the top"%who,"in the next cabin at %s"%str(to.to_local(p.position).snapped(Vector3.ONE*.01)))
	# 4. V85: the wheel broadside on to the park (east-west) where the old one stood, the carousel back by the flume
	var carousel=game.room.get_node("Furniture").get_children().filter(func(n):return str(n.get_meta("module_key",""))=="carousel")[0]
	check(absf(w.global_basis.z.normalized().x)<.05 and w.global_position.distance_to(Vector3(22.5,0,-32))<.1,"the wheel runs east-west where the old wheel stood",str(w.global_position))
	check(carousel.global_position.distance_to(Vector3(25,0,-17))<.1,"the frog carousel stands beside the flume tower again")
	var bins=game.room.get_node("Furniture").get_children().filter(func(n):return str(n.get_meta("module_key",""))=="trash_bin")
	check(bins.is_empty(),"the trash bins by the castle are gone","%d bins"%bins.size())
	var fails=results.filter(func(x):return not x.ok)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://captures/v83"))
	FileAccess.open("res://captures/v83/wheel_v83.json",FileAccess.WRITE).store_string(JSON.stringify(results,"  "))
	print("WHEEL_V83 ",results.size()," checks, ",fails.size()," failures")
	game.leave_game();game.free();await process_frame;quit()
