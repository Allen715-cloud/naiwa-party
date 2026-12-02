extends SceneTree
## V82: the bathhouse staircases turn toward the lobby and walk up to the gallery; the mahjong chairs face the
## table; the BBQ steel stair walks up to the roof and has room under it (no air wall); the depot's open stairs walk
## up without hopping; railings hold you on the stairs. Real player physics, headless.
var game
var p
var results=[]
func _initialize():run.call_deferred()
func check(ok,label,data=""):
	results.append({"ok":ok,"label":label,"data":str(data)});print("COLL82 ",("PASS " if ok else "FAIL "),label," ",data)
func step(n:int):
	for i in n:
		game.elapsed+=1.0/60;game.attractions.tick(1.0/60)
		for q in game.players.values():q.simulate(1.0/60,true)
		await physics_frame
func place(at:Vector3,yaw:=0.0):
	p.position=at;p.velocity=Vector3.ZERO;p.push=Vector3.ZERO;p.yaw=yaw;p.wish=Vector2.ZERO;p.alive=true;p.collision_layer=2
func face(d:Vector3)->float:return atan2(-d.x,-d.z)
func open(name):
	game.load_map(name);game.attractions.refresh();game.arcade.refresh();game.arena_features.refresh();game.party.map_changed()
	for body in game.guardian_bodies:body.collision_layer=0
	await physics_frame;await physics_frame
## Walk through waypoints (turning toward each), no jumping. Returns [reached, jumped, max_y, final position].
func walk(points:Array,limit:=14.0)->Array:
	var jumped=false;var top=-99.0;var t=0.0;var k=0
	while k<points.size() and t<limit:
		var d=points[k]-p.position;d.y=0
		if d.length()<.9:k+=1;continue
		p.yaw=face(d);p.wish=Vector2(0,-1)
		await step(1);t+=1.0/60;top=maxf(top,p.position.y)
		if p.velocity.y>6.0:jumped=true
	p.wish=Vector2.ZERO
	return [k>=points.size(),jumped,top,p.position]
func capsule_clear(at:Vector3,h:=2.98)->bool:
	var q=PhysicsShapeQueryParameters3D.new();var s=CapsuleShape3D.new();s.radius=.47;s.height=h;q.shape=s
	q.transform=Transform3D(Basis.IDENTITY,at+Vector3.UP*(h/2+.04));q.collision_mask=1
	return game.room.get_world_3d().direct_space_state.intersect_shape(q,1).is_empty()
func run():
	Engine.physics_ticks_per_second=60
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28593;game.host_game(0);game.set_physics_process(false);game.set_process(false);game.ui.hide();game.step_volume=0
	game.mode=3;game.phase="playing"
	for prop in game.redlight_props:prop.visible=false
	p=game.local_player()
	for who in ["maodie","naifrog"]:
		p.set_character(who)
		# --- bathhouse: lobby -> lower flight -> landing -> upper flight -> gallery, both sides
		await open("奶蛙洗浴中心")
		for s in [-1,1]:
			place(Vector3(s*20.5,.06,37.4))
			var r=await walk([Vector3(s*25.0,0,37.4),Vector3(s*28.6,0,37.4),Vector3(s*29.0,0,34.6),Vector3(s*29.0,0,21.5),Vector3(s*27.0,0,19.0)],18.0)
			check(r[0] and not r[1] and r[3].y>11.9,"%s walks up the %s bathhouse staircase from the lobby, round the landing, to the gallery"%[who,"east" if s>0 else "west"],"reached %s top y %.2f at %s"%[r[0],r[2],str(r[3].snapped(Vector3.ONE*.1))])
			# the banister holds you on the upper flight: push toward the lobby from mid-flight
			place(Vector3(s*29.0,0,28.0)+Vector3.UP*7.4,face(Vector3(-s,0,0)));await step(10);p.wish=Vector2(0,-1);await step(90);p.wish=Vector2.ZERO
			check(absf(p.position.x)>26.2 and p.position.y>5.0,"%s can't step off the %s staircase through its banister"%[who,"east" if s>0 else "west"],"at %s"%str(p.position.snapped(Vector3.ONE*.1)))
	# mahjong chairs: the back of every chair is on the outside (rays from the table centre out at back height)
	var mj=game.room.get_node("Furniture").get_children().filter(func(n):return str(n.get_meta("module_key",""))=="mahjong_table")[0]
	var space=game.room.get_world_3d().direct_space_state;var dists=[]
	for d in [Vector3(1,0,0),Vector3(-1,0,0),Vector3(0,0,1),Vector3(0,0,-1)]:
		var from=mj.global_position+Vector3(0,3.2,0)+d*2.5
		var hit=space.intersect_ray(PhysicsRayQueryParameters3D.create(from,from+d*3.0,1))
		dists.append(snappedf(mj.global_position.distance_to(Vector3(hit.position.x,mj.global_position.y,hit.position.z)),.01) if hit else -1.0)
	check(dists.all(func(x):return x>3.9 and x<4.4),"all four mahjong chairs have their backs on the outside, facing the table","back at %s from the table centre"%str(dists))
	# --- BBQ: up the steel stair to the roof terrace; room under it
	for who in ["maodie","naifrog"]:
		p.set_character(who)
		await open("曼巴烧烤摊")
		place(Vector3(15.5,.06,-15.5))
		var r=await walk([Vector3(15.5,0,-20.0),Vector3(15.5,0,-34.6),Vector3(13.0,0,-35.0)],12.0)
		check(r[0] and not r[1] and r[3].y>10.4,"%s walks up the street stair to the roof terrace"%who,"reached %s y %.2f at %s"%[r[0],r[3].y,str(r[3].snapped(Vector3.ONE*.1))])
	var under=[]
	for z in [-29.0,-31.0,-33.0]:under.append(capsule_clear(Vector3(15.5,.05,z)))
	place(Vector3(19.5,.06,-31.0));var u=await walk([Vector3(15.5,0,-31.0)],4.0)
	check(under.all(func(x):return x) and u[0],"no air wall under the street stair: you can walk in under its high end","capsule clear %s, walked in %s"%[str(under),u[0]])
	place(Vector3(15.5,.06,-26.0)+Vector3.UP*6.0,face(Vector3(1,0,0)));await step(10);p.wish=Vector2(0,-1);await step(90);p.wish=Vector2.ZERO
	check(absf(p.position.x-15.5)<1.6 and p.position.y>3.0,"the street stair's railing holds you on the stair","at %s"%str(p.position.snapped(Vector3.ONE*.1)))
	# --- depot: the mezzanine's open steel stair (angle 180: foot toward -z)
	await open("快递分拣中心")
	var st=game.room.get_node("Furniture").get_children().filter(func(n):return str(n.get_meta("module_key",""))=="steel_stairs10")[0]
	place(st.to_global(Vector3(0,0,9.3))+Vector3.UP*.06)
	var r2=await walk([st.to_global(Vector3(0,0,6.0)),st.to_global(Vector3(0,0,-8.2))],10.0)
	check(r2[0] and not r2[1] and r2[3].y>9.9,"the depot mezzanine stairs walk straight up (no hopping each 1.25 step)","reached %s y %.2f"%[r2[0],r2[3].y])
	var fails=results.filter(func(x):return not x.ok)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://captures/v82"))
	FileAccess.open("res://captures/v82/collisions_v82.json",FileAccess.WRITE).store_string(JSON.stringify(results,"  "))
	print("COLLISIONS_V82 ",results.size()," checks, ",fails.size()," failures")
	game.leave_game();game.free();await process_frame;quit()
