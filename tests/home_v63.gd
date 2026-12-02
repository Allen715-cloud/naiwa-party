extends SceneTree
## V63 小白客厅 rebuilt (传传爆 / 抢夺帽子): the 博古架 手纸 egg kept exactly, the TV remote, the balcony loop
## through both sliding doors, wall cat cubes up to the catwalk over the TV and down again, the crouch-only
## cat tunnel, the rideable robot vacuum, the nav graph and bots playing both modes.
var game
var p
var results=[]
func _initialize():run.call_deferred()
func check(ok,label,data=""):
	results.append({"ok":ok,"label":label,"data":str(data)});print("HOME ",("PASS " if ok else "FAIL "),label," ",data)
func step(n):
	for i in n:
		game.elapsed+=1.0/60;game.arena_features.tick(1.0/60);await physics_frame
		for q in game.players.values():
			if q.alive:q.simulate(1.0/60,true)
func place(q,pos,yaw=0.0):
	q.alive=true;q.finished=false;q.position=pos+Vector3.UP*.06;q.velocity=Vector3.ZERO;q.push=Vector3.ZERO;q.wish=Vector2.ZERO;q.jump_queued=false;q.collision_layer=2;q.yaw=yaw;q.crouch_wish=false
func walk(q,path:Array,limit:int,hop:=false)->bool:
	var i=0;var last=q.position
	for f in limit:
		if i>=path.size():q.wish=Vector2.ZERO;return true
		var t:Vector3=path[i];var d=Vector2(t.x-q.position.x,t.z-q.position.z)
		if d.length()<.7 and absf(t.y-q.position.y)<.9:i+=1;continue
		q.yaw=atan2(-d.x,-d.y);q.wish=Vector2(0,-1);q.sprint=d.length()>1.5
		if hop and q.grounded and t.y>q.position.y+.6:q.jump_queued=true
		elif hop and q.grounded and f%12==0 and q.position.distance_to(last)<.08:q.jump_queued=true
		last=q.position
		await step(1)
	q.wish=Vector2.ZERO;return false
func run():
	Engine.physics_ticks_per_second=240;Engine.time_scale=4.0
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28651;game.host_game(0);game.set_process(false);game.set_physics_process(false);game.phase="playing";game.mode=3;game.ui.hide();game.step_volume=0
	game.vfx.set_process(false);p=game.local_player();p.set_character("maodie")
	game.load_map("小白客厅");game.party.map_changed();game.attractions.refresh();game.arena_features.refresh();game.furniture.relink();game.skills.reset_round();await physics_frame;await physics_frame
	check(game.Maps.MODES_FOR["小白客厅"]==[1,3,9] and game.room.get_meta("half_size")==Vector2(24,32),"the rebuilt living room hosts 传传爆 and 抢夺帽子 (48 x 64)")
	# The 手纸 egg: same shelf, same spiral, paper at the same spot relative to the shelf.
	var shelf=game.room.find_child("PaperParkour",true,false);var paper=game.room.find_child("PaperSpawn",true,false)
	var rel=shelf.to_local(paper.global_position)
	check(shelf!=null and rel.distance_to(Vector3(2.2,11.2,1.3))<.05 and game.skills.PAPER_POS.distance_to(paper.global_position)<.05 and game.skills.paper_available,"the 博古架 and its 手纸 egg are kept exactly (paper at the top of the spiral)","paper in shelf space %s"%str(rel.snapped(Vector3.ONE*.01)))
	# The TV is switched with the remote on the coffee table.
	place(p,Vector3(13.6,0,-9.6),-PI/2);await step(3)
	var hint=game.furniture.prompt(p);var on=game.furniture.interact(p)
	check(hint.contains("电视") and on and game.furniture.tv_on,"the remote on the coffee table switches the TV on","%s"%hint)
	game.furniture.set_tv(false);game.furniture.update_visuals()
	# Out through one balcony door, along the balcony, back in through the other.
	place(p,Vector3(8.5,0,-20.0),PI)
	var loop=await walk(p,[Vector3(8.5,0,-23.0),Vector3(8.5,0,-26.6),Vector3(-12.5,0,-26.6),Vector3(-12.5,0,-22.6),Vector3(-12.5,0,-21.0)],60*20)
	check(loop,"the balcony makes a loop through both sliding doors")
	# (The wall cat cubes and the catwalk are a climb route: maps_physics_v35 jumps every step of it.)
	# The cat tunnel: standing you can't get in, crouching you can crawl through.
	p.set_character("naifrog");place(p,Vector3(-15.2,0,23.2),-PI/2);p.wish=Vector2(0,-1);await step(90);var blocked=p.position.x<-13.6
	place(p,Vector3(-15.2,0,23.2),-PI/2);p.crouch_wish=true;p.wish=Vector2(0,-1);await step(60*5);var through=p.position.x>-7.6;p.wish=Vector2.ZERO;p.crouch_wish=false;await step(10)
	check(blocked and through,"the cat tunnel is crouch-only","standing x stops %s, crouching through %s"%[blocked,through])
	p.set_character("maodie")
	# The robot vacuum carries whoever sits on it.
	var vac=null
	for n in game.room.find_children("*","Node3D",true,false):
		if n.has_meta("moving_platform"):vac=n;break
	await step(2);place(p,vac.global_position+Vector3.UP*.42);await step(3);var a=p.position;var va=vac.global_position;await step(60*3)
	var carried=Vector2(p.position.x-a.x,p.position.z-a.z).length();var moved=Vector2(vac.global_position.x-va.x,vac.global_position.z-va.z).length()
	check(vac!=null and moved>2.0 and carried>1.5 and p.position.y<1.0,"ride the robot vacuum","vacuum moved %.1f, rider moved %.1f"%[moved,carried])
	# Nav graph: the whole floor joins up, and so does the catwalk.
	var nv=game.bot_nav;nv.ready()
	var comp={};var start=nv.nearest_node(Vector3(0,.05,0));var st=[start];comp[start]=true
	while not st.is_empty():
		var c=st.pop_back()
		for e in nv.links[c]:
			if not comp.has(e[0]):comp[e[0]]=true;st.append(e[0])
	var ground=0;var ground_in=0;var high=0;var missing=[]
	for i in nv.nav.size():
		var q:Vector3=nv.nav[i]
		if q.y<1:
			ground+=1
			if comp.has(i):ground_in+=1
			else:missing.append(q)
		elif q.y>10 and comp.has(i):high+=1
	print("HOME_NAV_MISSING ",missing)
	# A bot following the waypoints climbs the cubes to the catwalk (from either end of the room).
	p.set_character("naifrog");var climbed=0
	for from in [Vector3(17,0,-24.0),Vector3(10,0,-2.0)]:
		place(p,from);var goal=Vector3(23.0,10.45,-13.0)
		for i in 60*20:
			var target=nv.steer(p,goal);var d=target-p.position
			if Vector2(d.x,d.z).length()>.3:p.yaw=atan2(-d.x,-d.z);p.wish=Vector2(0,-1)
			else:p.wish=Vector2.ZERO
			p.sprint=true;await step(1)
			if p.position.y>10.2:climbed+=1;break
	p.wish=Vector2.ZERO;p.set_character("maodie")
	check(climbed==2,"bots can climb the wall cubes to the catwalk (both ends)","climbed %d/2"%climbed)
	check(ground_in==ground and high>=3,"the whole floor, the balcony and the catwalk join up for bots","floor %d/%d, catwalk %d"%[ground_in,ground,high])
	# Bots play both modes.
	var any_north=false;var any_south=false;var any_high=false
	for mode in [1,3]:
		game.free();await process_frame
		game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28652+mode;game.host_game(7);game.set_process(false);game.ui.hide();game.step_volume=0
		game.phase="lobby";game.fixed_mode=mode;game.start_match();game._finish_select()
		game.round_number=0;game.round_maps=[];for i in 8:game.round_maps.append("小白客厅")
		game._next_round();game.phase_time=0
		while game.phase!="playing":await physics_frame
		var t1=game.elapsed;var moved_by={};var last={};var north=false;var south=false;var high_seen=false
		while game.phase=="playing" and game.elapsed-t1<60:
			await physics_frame
			for q in game.players.values():
				if not q.bot or not q.alive:continue
				if q.position.z<-20:north=true
				if q.position.z>20:south=true
				if q.position.y>6.0:high_seen=true
				if last.has(q.pid):moved_by[q.pid]=float(moved_by.get(q.pid,0))+q.position.distance_to(last[q.pid])
				last[q.pid]=q.position
		var walked=moved_by.values().reduce(func(x,y):return x+y,0.0)/maxf(moved_by.size(),1)
		any_north=any_north or north;any_south=any_south or south;any_high=any_high or high_seen
		check(game.map_name=="小白客厅" and walked>60 and (north or south),"bots play %s across the flat"%["传传爆","","抢夺帽子"][mode-1],"mean distance %.0f, balcony end %s, entrance end %s, up high %s, phase %s"%[walked,north,south,high_seen,game.phase])
	check(any_north and any_south,"bots use both the balcony end and the entrance end","north %s south %s (up high in these rounds: %s)"%[any_north,any_south,any_high])
	var fails=results.filter(func(x):return not x.ok)
	FileAccess.open("res://captures/maps_v35/home.json",FileAccess.WRITE).store_string(JSON.stringify(results,"  "))
	print("HOME_V63 ",results.size()," checks, ",fails.size()," failures")
	game.free();await process_frame;quit()
