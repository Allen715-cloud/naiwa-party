extends SceneTree
## V73 冲冲榜 course: with the real player body, every hop trap needs its platforms - a full sprint jump
## (jumping as late as coyote time allows) from the takeoff edge never lands on the platform after next,
## while a plain walking jump does reach the next one; the spinning disc and the swing cannot be jumped
## past; no thin post (stilt, support) stands where anyone walks; no pennants or deck corner posts.
var game
var p
var results=[]
func _initialize():run.call_deferred()
func check(ok,label,data=""):
	results.append({"ok":ok,"label":label,"data":str(data)});print("COURSE ",("PASS " if ok else "FAIL "),label," ",data)
func flat(v:Vector3)->Vector3:return Vector3(v.x,0,v.z)
func ground(at:Vector3,drop:=1.2)->Dictionary:
	return game.room.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*.5,at-Vector3.UP*drop,1))
func owner_of(hit:Dictionary,node:Node)->bool:
	return not hit.is_empty() and (hit.collider==node or node.is_ancestor_of(hit.collider))
func edge(from:Vector3,u:Vector3,surface:Node,inside:bool)->Vector3:
	## Walk along u from `from` until the ground under the point stops (inside=true) or starts (false) being `surface`.
	for i in 400:
		var q=from+u*(i*.05)
		var on=owner_of(ground(q),surface) if surface else not ground(q).is_empty()
		if on!=inside:return from+u*((maxf(0,i-1) if inside else i)*.05)  # last point on it / first point with ground
	return from
func jump(takeoff:Vector3,u:Vector3,sprint:bool)->Dictionary:
	## Stand just inside the edge, run at it (speed is instant) and jump: walking, right at the edge; sprinting,
	## as late as possible (the frame the floor goes, inside coyote time). Return where it lands.
	var g=ground(takeoff+Vector3.UP*.8,3.0)
	if not g.is_empty():takeoff.y=g.position.y
	p.alive=true;p.finished=false;p.position=takeoff-u*.6+Vector3.UP*.05;p.velocity=Vector3.ZERO;p.push=Vector3.ZERO
	p.sprint=sprint;p.crouch_wish=false;p.crouching=false;p.apply_body();p.collision_layer=2;p.yaw=atan2(-u.x,-u.z)
	for i in 4:
		await physics_frame;p.wish=Vector2.ZERO;p.simulate(1.0/60,true)
	var y0=takeoff.y;var jumped=false;var left=false
	for i in 60*4:
		p.wish=Vector2(0,-1)
		if not jumped and (not p.grounded or (not sprint and flat(p.position-takeoff).dot(u)>-.02)):
			p.jump_queued=true;jumped=true
		await physics_frame;p.simulate(1.0/60,true)
		if jumped and not p.grounded:left=true
		if left and p.grounded:break
		if p.position.y<y0-4.0:break
	p.wish=Vector2.ZERO
	var hit=ground(p.position,.6) if p.grounded else {}
	return {"hit":hit,"at":p.position,"travel":flat(p.position-takeoff).dot(u)}
func run():
	Engine.physics_ticks_per_second=240;Engine.time_scale=4.0
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28395;game.host_game(0);game.set_process(false);game.set_physics_process(false);game.ui.hide();game.step_volume=0
	game.party.set_process(false);game.vfx.set_process(false);p=game.local_player();p.set_character("maodie")
	game.mode=4;game.load_map("攀登顶峰");game.attractions.refresh();game.arena_features.refresh();game.party.map_changed();game.party.reset();game.phase="playing"
	await physics_frame;await physics_frame
	var furn=game.room.get_node("Furniture")
	# Flags and corner posts are gone (the summit flag by the finish stays: it is part of the peak).
	var flags=[];var posts=[]
	for n in game.room.find_children("*","Node3D",true,false):
		var nm=str(n.name).to_lower()
		if "pennant" in nm:flags.append(n.name)
		if "corner post" in nm or "post cap" in nm:posts.append(n.name)
	check(flags.is_empty() and posts.is_empty(),"no pennants along the course and no deck corner posts","flags %d, corner posts %d"%[flags.size(),posts.size()])
	# No thin post in anyone's way: sample the course every 0.4 and test each body-sized column against every
	# thin upright mesh that has no collision.
	var route:Array=game.party.tide_routes[0];var samples=[]
	for i in route.size()-1:
		var a:Vector3=route[i];var b:Vector3=route[i+1];var n=maxi(1,ceili(a.distance_to(b)/.4))
		for j in n:samples.append(a.lerp(b,float(j)/n))
	var thin=[]
	for m in game.room.find_children("*","MeshInstance3D",true,false):
		if not m.is_visible_in_tree() or not m.find_children("*","StaticBody3D",false,false).is_empty():continue
		var box:AABB=m.global_transform*m.get_aabb()
		if box.size.x<.8 and box.size.z<.8 and box.size.y>1.0:thin.append([m,box])
	var in_way=[]
	for s in samples:
		for e in thin:
			var box:AABB=e[1]
			if s.x>box.position.x-.47 and s.x<box.end.x+.47 and s.z>box.position.z-.47 and s.z<box.end.z+.47 and box.end.y>s.y+.1 and box.position.y<s.y+2.6:
				in_way.append("%s at %s"%[e[0].name,str(s.snapped(Vector3.ONE*.1))]);break
	check(in_way.is_empty(),"no thin post stands in the walkway anywhere on the course","%d thin uprights, %d course samples, in the way: %s"%[thin.size(),samples.size(),str(in_way.slice(0,5))])
	# Hop traps.
	var kinds={"Pillars":1.2,"Shuttle":1.5,"Sink":1.0,"Blink":1.2,"Rocks":1.4,"Disc":2.0}
	var sections={}
	for n in furn.get_children():
		var nm=str(n.name)
		for kind in kinds:
			if nm.begins_with(kind) and nm.contains("_"):
				var key=nm.substr(0,nm.find("_"));if not sections.has(key):sections[key]=[]
				sections[key].append(n)
	var skip_bad=[];var hop_bad=[];var notes=[]
	for key in sections:
		var els:Array=sections[key];els.sort_custom(func(a,b):return str(a.name)<str(b.name))
		var e0:Node3D=els[0];var e1:Node3D=els[1];var u=flat(e1.global_position-e0.global_position).normalized()
		# Takeoff edge before e0 (the deck / approach ramp): scan back from e0 past its edge and the gap.
		var past0=edge(e0.global_position,-u,e0,true);var approach=edge(past0-u*.1,-u,null,false)
		var far0=edge(e0.global_position,u,e0,true);var near1=edge(e1.global_position,-u,e1,true);var far1=edge(e1.global_position,u,e1,true)
		var exit_edge=edge(far1+u*.1,u,null,false)
		var a=await jump(approach,u,true)
		if owner_of(a.hit,e1):skip_bad.append("%s deck->2nd"%key)
		var b=await jump(far0,u,true)
		if not b.hit.is_empty() and not owner_of(b.hit,e1) and not owner_of(b.hit,e0) and b.at.y>e1.global_position.y+.1:skip_bad.append("%s 1st->exit (landed %s)"%[key,b.hit.collider.name])
		var h1=await jump(approach,u,false);var h2=await jump(far0,u,false);var h3=await jump(far1,u,false)
		if not owner_of(h1.hit,e0):hop_bad.append("%s deck->1st"%key)
		if not owner_of(h2.hit,e1):hop_bad.append("%s 1st->2nd"%key)
		if h3.hit.is_empty() or owner_of(h3.hit,e1):hop_bad.append("%s 2nd->exit"%key)
		notes.append("%s gaps %.1f/%.1f/%.1f sprint %.1f"%[key,flat(e0.global_position-approach).dot(u)-kinds.get(key.rstrip("0123456789"),1.2),flat(near1-far0).length(),flat(exit_edge-far1).length(),a.travel])
	check(sections.size()==9 and skip_bad.is_empty(),"no sprint jump skips a platform in any hop trap (pillars, rafts, planks, tiles, rocks, discs)","%d sections, skips: %s"%[sections.size(),str(skip_bad)])
	check(hop_bad.is_empty(),"each single hop is an ordinary walking jump","misses: %s; %s"%[str(hop_bad),str(notes)])
	# The rides: from the approach end, a sprint jump can't reach the far side.
	var ride_bad=[]
	for nm in ["Spinner04","Spinner09","Swing10"]:
		var r:Node3D=furn.get_node_or_null(nm)
		if r==null:
			for n in game.room.find_children(nm+"*","",true,false):r=n
		if r==null:ride_bad.append(nm+" missing");continue
		var body:Node=r.find_child("Deck",true,false) if nm.begins_with("Spinner") else r.find_child("Boat",true,false)
		var k=int(nm.right(2));var st:Array=game.party.station_points
		var u=flat(st[k+1]-st[k]).normalized();var centre=r.global_position
		var near=edge(centre,-u,body,true);var takeoff=edge(near-u*.1,-u,null,false)
		var s=await jump(takeoff,u,true)
		if not s.hit.is_empty() and not owner_of(s.hit,body) and s.at.y>centre.y+.2:ride_bad.append("%s jumped past (landed %s)"%[nm,s.hit.collider.name])
		notes.append("%s landing gap %.1f"%[nm,flat(near-takeoff).length()])
	check(ride_bad.is_empty(),"the spinning discs and the swing can't be jumped past: you have to ride them",str(ride_bad)+" "+str(notes.slice(-3)))
	FileAccess.open("res://captures/maps_v35/race_course_v73.json",FileAccess.WRITE).store_string(JSON.stringify(results,"  "))
	var fails=results.filter(func(r):return not r.ok)
	print("RACE_COURSE_V73 ",results.size()," checks, ",fails.size()," failures")
	game.free();await process_frame;quit()
