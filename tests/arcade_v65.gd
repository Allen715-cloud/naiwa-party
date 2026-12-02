extends SceneTree
## V65 电玩城 rebuilt (传传爆 / 谁是狙神 / 抢夺帽子): every machine works when you press E at it (claw machines,
## basketball, boxing, coin pusher, token machines, prize counter, photo booth, racing, fighting cabinets,
## whack-a-mole, air hockey, dance stage), the giant claw machine grabs a player and drops them out of the
## chute, the rides (VR spinner, jump pads), the nav graph, mirrored team ends and bots in all three modes.
var game
var p
var results=[]
func _initialize():run.call_deferred()
func check(ok,label,data=""):
	results.append({"ok":ok,"label":label,"data":str(data)});print("ARCADE ",("PASS " if ok else "FAIL "),label," ",data)
func step(n):
	for i in n:
		game.elapsed+=1.0/60;game.arcade.tick(1.0/60);game.attractions.tick(1.0/60);await physics_frame
		for q in game.players.values():
			if q.alive:q.simulate(1.0/60,true)
func place(q,pos,yaw=0.0):
	q.alive=true;q.finished=false;q.position=pos+Vector3.UP*.06;q.velocity=Vector3.ZERO;q.push=Vector3.ZERO;q.wish=Vector2.ZERO;q.jump_queued=false;q.collision_layer=2;q.yaw=yaw;q.laugh_left=0;q.carry_kind=0
func machines_of(kind:String)->Array:
	var out=[]
	for key in game.arcade.machines:
		if game.arcade.machines[key].kind==kind:out.append(key)
	return out
func press(key)->bool:
	## Stand in front of the machine's button and press E.
	var m=game.arcade.machines[key];var c=m.node.get_node("Control");var l=m.node.to_local(c.global_position)
	place(p,m.node.to_global(Vector3(l.x,0,l.z+.85)));await step(2)
	game.arcade.cycles.erase(key)
	return game.arcade.interact(p) and game.arcade.cycles.has(key)
func balls_of(kind:String)->int:
	return game.arcade.balls.values().filter(func(b):return b.kind==kind).size()
func run():
	Engine.physics_ticks_per_second=240;Engine.time_scale=4.0
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28681;game.host_game(0);game.set_process(false);game.set_physics_process(false);game.phase="playing";game.mode=3;game.ui.hide();game.step_volume=0
	game.vfx.set_process(false);p=game.local_player();p.set_character("maodie")
	game.load_map("电玩城");game.party.map_changed();game.attractions.refresh();game.arena_features.refresh();game.arcade.refresh();await physics_frame;await physics_frame
	check(game.Maps.MODES_FOR["电玩城"]==[1,2,3,9] and game.room.get_meta("half_size")==Vector2(28,36),"the rebuilt arcade hosts 传传爆, 谁是狙神 and 抢夺帽子 (56 x 72)")
	var kinds={}
	for key in game.arcade.machines:kinds[game.arcade.machines[key].kind]=int(kinds.get(game.arcade.machines[key].kind,0))+1
	check(kinds.get("claw",0)==20 and kinds.get("hoops",0)==4 and kinds.get("boxing",0)==2 and kinds.get("pusher",0)==2 and kinds.get("tokens",0)==2 and kinds.get("prize",0)==1 and kinds.get("photo",0)==2 and kinds.get("racing",0)==3 and kinds.get("fight",0)==6 and kinds.get("moles",0)==2 and kinds.get("hockey",0)==2 and kinds.get("dance",0)==2 and kinds.get("crane",0)==1,"every machine is wired up","%s"%str(kinds))
	# Every machine starts when you press E at its button.
	var dead=[]
	for key in game.arcade.machines:
		if game.arcade.machines[key].kind=="crane":continue
		if not await press(key):dead.append(str(key).get_file())
	check(dead.is_empty(),"pressing E at every machine's button starts it","not starting: %s"%str(dead))
	game.arcade.cycles.clear()
	# What each machine does.
	var key=machines_of("claw")[0];await press(key);await step(90)
	check(balls_of("prize")>=3,"claw machine: prize balls fly out","%d balls"%balls_of("prize"))
	for b in game.arcade.balls.values():b.node.queue_free()
	game.arcade.balls.clear()
	key=machines_of("hoops")[0];await press(key);var m=game.arcade.machines[key];var rolled=false
	for i in 60*3:
		await step(1)
		for b in game.arcade.balls.values():
			if b.kind=="basket" and m.node.to_local(b.node.position).z>4.5:rolled=true
	check(balls_of("basket")>=4 and rolled,"basketball machine: balls roll down the lane to the front","%d balls, reached the front %s"%[balls_of("basket"),rolled])
	for b in game.arcade.balls.values():b.node.queue_free()
	game.arcade.balls.clear()
	for kind in ["pusher","tokens","prize"]:
		key=machines_of(kind)[0];await press(key);await step(80)
		var want="plush" if kind=="prize" else "coin"
		check(balls_of(want)>=(3 if kind=="prize" else 6),"%s: %s come out"%[{"pusher":"coin pusher","tokens":"token machine","prize":"prize counter"}[kind],want+"s"],"%d"%balls_of(want))
		for b in game.arcade.balls.values():b.node.queue_free()
		game.arcade.balls.clear()
	# Boxing: whoever stands in front gets punched.
	key=machines_of("boxing")[0];m=game.arcade.machines[key];await press(key);place(p,m.node.to_global(Vector3(0,0,2.2)));var before=game.arcade.contacts;var thrown=0.0
	for i in 60*2:
		await step(1);thrown=maxf(thrown,Vector2(p.velocity.x,p.velocity.z).length())
	check(game.arcade.contacts>before and thrown>4,"boxing machine: the bag swings out and knocks you away","speed %.1f"%thrown)
	# Photo booth: three flashes.
	key=machines_of("photo")[0];await press(key);await step(60*2)
	check(game.arcade.cycles.has(key) and int(game.arcade.cycles[key].wave)==2,"photo booth: the camera flashes three times")
	# Racing: the seats jolt.
	key=machines_of("racing")[0];m=game.arcade.machines[key];await press(key);place(p,m.node.to_global(Vector3(-1.6,2.1,1.0)));var jolt=0.0
	for i in 60:
		await step(1);jolt=maxf(jolt,p.velocity.y)
	check(jolt>1.5,"racing simulator: the seats jolt during a race","vy %.1f"%jolt)
	# Whack-a-mole: stand on the table; a mole pops under you sooner or later.
	key=machines_of("moles")[0];m=game.arcade.machines[key];var launched=false
	for tries in 3:
		await press(key)
		var pops=game.arcade.cycles[key].pops;var hole=game.arcade.MOLE_HOLES[int(pops[0][1])]
		place(p,m.node.to_global(Vector3(hole.x,3.0,hole.y)))
		for i in 60*2:
			await step(1)
			if p.position.y>5.0 or p.velocity.y>8:launched=true;break
		if launched:break
	check(launched,"whack-a-mole: a mole popping up under you launches you")
	# Air hockey: the puck moves.
	key=machines_of("hockey")[0];m=game.arcade.machines[key];await press(key);var a=m.puck.position;await step(60)
	check(m.puck.position.distance_to(a)>1.0,"air hockey: the puck sweeps the table")
	# The giant claw machine grabs whoever is inside and drops them out of the chute.
	key=machines_of("crane")[0];m=game.arcade.machines[key];game.arcade.cycles.erase(key)
	var inside=m.node.to_global(Vector3(-2.0,0,-1.5));place(p,inside);await step(2)
	var grabbed=false;var top=0.0;var out=false
	for i in 60*13:
		await step(1)
		var c=game.arcade.cycles.get(key,{})
		if int(c.get("grab",0))==p.pid:grabbed=true
		if grabbed:top=maxf(top,p.position.y)
		var l=m.node.to_local(p.position)
		if grabbed and (absf(l.x)>6.4 or absf(l.z)>6.4):out=true;break
	check(grabbed and top>4.0 and out,"the giant claw grabs a player inside, lifts them and drops them out of the chute","grabbed %s, lifted to %.1f, out %s"%[grabbed,top,out])
	# Rides.
	check(game.attractions.carousels.size()==1 and game.attractions.pads.size()==3,"the VR spinner and three jump pads","carousels %d pads %d"%[game.attractions.carousels.size(),game.attractions.pads.size()])
	# Snapshot carries machine state and ball kinds to peers.
	var s=game.arcade.state()
	check(s.has("cycles") and s.has("grabs") and int(s.grabs)>=1,"machine cycles and the claw's grabs are in the snapshot")
	# Nav graph.
	var nv=game.bot_nav;nv.ready()
	var comp={};var start=nv.nearest_node(Vector3(0,.05,-5));var st=[start];comp[start]=true
	while not st.is_empty():
		var cc=st.pop_back()
		for e in nv.links[cc]:
			if not comp.has(e[0]):comp[e[0]]=true;st.append(e[0])
	var ground=0;var ground_in=0;var missing=[];var crane_in=false
	for i in nv.nav.size():
		var q:Vector3=nv.nav[i];ground+=1
		if comp.has(i):
			ground_in+=1
			var l=m.node.to_local(q)
			if absf(l.x)<5.5 and absf(l.z)<5.5:crane_in=true
		else:missing.append(q)
	print("ARCADE_NAV_MISSING ",missing)
	check(ground_in==ground and crane_in,"the whole hall joins up for bots, inside the giant claw machine too","%d/%d"%[ground_in,ground])
	# Mirrored ends for 谁是狙神.
	var red=[];var blue=[]
	for i in 6:
		red.append(game.room.get_node("Gameplay/Team0Spawn%d"%i).global_position.z);blue.append(game.room.get_node("Gameplay/Team1Spawn%d"%i).global_position.z)
	var mr=red.reduce(func(x,y):return x+y,0.0)/6.0;var mb=blue.reduce(func(x,y):return x+y,0.0)/6.0
	check(mr>26 and mb<-26 and absf(mr+mb)<5,"谁是狙神 teams start at opposite ends (entrance / sports corner)","red z %.1f, blue z %.1f"%[mr,mb])
	# Bots play each mode.
	for mode in [1,2,3]:
		game.free();await process_frame
		game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28682+mode;game.host_game(7);game.set_process(false);game.ui.hide();game.step_volume=0
		game.phase="lobby";game.fixed_mode=mode;game.start_match();game._finish_select()
		game.round_number=0;game.round_maps=[];for i in 8:game.round_maps.append("电玩城")
		game._next_round();game.phase_time=0
		while game.phase!="playing":await physics_frame
		var t1=game.elapsed;var moved={};var last={};var front=false;var back=false
		while game.phase=="playing" and game.elapsed-t1<60:
			await physics_frame
			for q in game.players.values():
				if not q.bot or not q.alive:continue
				if q.position.z>18:front=true
				if q.position.z<-18:back=true
				if last.has(q.pid):moved[q.pid]=float(moved.get(q.pid,0))+q.position.distance_to(last[q.pid])
				last[q.pid]=q.position
		var walked=moved.values().reduce(func(x,y):return x+y,0.0)/maxf(moved.size(),1)
		var deadn=game.players.values().filter(func(q):return not q.alive).size()
		var need=20.0 if mode==2 else 60.0
		check(game.map_name=="电玩城" and walked>need and (deadn>0 if mode==2 else (front or back)),"bots play %s across the arcade"%["传传爆","谁是狙神","抢夺帽子"][mode-1],"mean distance %.0f, entrance end %s, sports end %s, eliminated %d, grabs %d, phase %s"%[walked,front,back,deadn,game.arcade.grabs,game.phase])
	var fails=results.filter(func(x):return not x.ok)
	FileAccess.open("res://captures/maps_v35/arcade.json",FileAccess.WRITE).store_string(JSON.stringify(results,"  "))
	print("ARCADE_V65 ",results.size()," checks, ",fails.size()," failures")
	game.free();await process_frame;quit()
