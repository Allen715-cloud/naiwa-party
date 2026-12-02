extends SceneTree
## V67 通宵网吧 rebuilt (谁是狙神): three lanes from the lobby to the esports area (private-room corridor,
## the PC hall's centre aisle, the east lane past the smoking room), no line of sight between the team
## spawns, the drinkable fridge, the nav graph, mirrored ends and bots playing a few rounds.
var game
var p
var results=[]
func _initialize():run.call_deferred()
func check(ok,label,data=""):
	results.append({"ok":ok,"label":label,"data":str(data)});print("CAFE ",("PASS " if ok else "FAIL "),label," ",data)
func step(n):
	for i in n:
		game.elapsed+=1.0/60;await physics_frame
		for q in game.players.values():
			if q.alive:q.simulate(1.0/60,true)
func place(q,pos,yaw=0.0):
	q.alive=true;q.finished=false;q.position=pos+Vector3.UP*.06;q.velocity=Vector3.ZERO;q.push=Vector3.ZERO;q.wish=Vector2.ZERO;q.jump_queued=false;q.collision_layer=2;q.yaw=yaw;q.crouch_wish=false
func walk(q,path:Array,limit:int)->bool:
	var i=0
	for f in limit:
		if i>=path.size():q.wish=Vector2.ZERO;return true
		var t:Vector3=path[i];var d=Vector2(t.x-q.position.x,t.z-q.position.z)
		if d.length()<.8:i+=1;continue
		q.yaw=atan2(-d.x,-d.y);q.wish=Vector2(0,-1);q.sprint=true
		await step(1)
	q.wish=Vector2.ZERO;return false
func run():
	Engine.physics_ticks_per_second=240;Engine.time_scale=4.0
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28721;game.host_game(0);game.set_process(false);game.set_physics_process(false);game.phase="playing";game.mode=2;game.ui.hide();game.step_volume=0
	game.vfx.set_process(false);p=game.local_player();p.set_character("naifrog")
	game.load_map("通宵网吧");game.party.map_changed();game.attractions.refresh();game.arena_features.refresh();await physics_frame;await physics_frame
	check(game.Maps.MODES_FOR["通宵网吧"]==[2,9] and game.room.get_meta("half_size")==Vector2(28,36),"the rebuilt net cafe hosts 谁是狙神 (56 x 72)")
	# Three lanes from the lobby to the esports area.
	var lanes={"west corridor":[Vector3(-12,0,31),Vector3(-19.2,0,25),Vector3(-18.3,0,10.5),Vector3(-20.3,0,-10.5),Vector3(-19.2,0,-20),Vector3(-24,0,-27.5)],
		"centre aisle":[Vector3(0,0,31),Vector3(0,0,23.5),Vector3(-2.6,0,18),Vector3(-2.6,0,7),Vector3(-2.9,0,0),Vector3(2.6,0,-7),Vector3(0,0,-18),Vector3(0,0,-23.5),Vector3(0,0,-27)],
		"east lane":[Vector3(12,0,31),Vector3(18.5,0,25),Vector3(18.5,0,-20),Vector3(24,0,-26)]}
	for name in lanes:
		place(p,lanes[name][0]);var ok=await walk(p,lanes[name],60*30)
		check(ok,"the %s runs from the lobby to the esports area"%name,"end %s"%str(p.position.snapped(Vector3.ONE*.1)))
	# Doors off the lanes into the hall.
	place(p,Vector3(-19.2,0,0));var side=await walk(p,[Vector3(-15.6,0,0),Vector3(-15.6,0,7.0)],60*8)
	place(p,Vector3(18.5,0,12));var east=await walk(p,[Vector3(15.6,0,12),Vector3(15.6,0,7.0)],60*8)
	check(side and east,"doorways join the corridor and the east lane to the hall")
	# No line of sight from any red spawn to any blue spawn (eye height).
	var seen=0;var seen_pair=""
	for i in 6:
		var a=game.room.get_node("Gameplay/Team0Spawn%d"%i).global_position+Vector3.UP*2.6
		for j in 6:
			var b=game.room.get_node("Gameplay/Team1Spawn%d"%j).global_position+Vector3.UP*2.6
			if game._ray(a,b,[]).is_empty():seen+=1;seen_pair="%s -> %s"%[str(a.snapped(Vector3.ONE*.1)),str(b.snapped(Vector3.ONE*.1))]
	check(seen==0,"no red spawn can see a blue spawn","%d of 36 pairs in sight %s"%[seen,seen_pair])
	var red=[];var blue=[]
	for i in 6:
		red.append(game.room.get_node("Gameplay/Team0Spawn%d"%i).global_position.z);blue.append(game.room.get_node("Gameplay/Team1Spawn%d"%i).global_position.z)
	var mr=red.reduce(func(x,y):return x+y,0.0)/6.0;var mb=blue.reduce(func(x,y):return x+y,0.0)/6.0
	check(mr>26 and mb<-26 and absf(mr+mb)<5,"teams start at opposite ends (lobby / esports area)","red z %.1f, blue z %.1f"%[mr,mb])
	check(game.attractions.bottles.size()==12,"the drinks fridge still holds 12 drinkable bottles","%d"%game.attractions.bottles.size())
	var nv=game.bot_nav;nv.ready()
	var comp={};var start=nv.nearest_node(Vector3(0,.05,3.5));var st=[start];comp[start]=true
	while not st.is_empty():
		var c=st.pop_back()
		for e in nv.links[c]:
			if not comp.has(e[0]):comp[e[0]]=true;st.append(e[0])
	var missing=[]
	for i in nv.nav.size():
		if not comp.has(i):missing.append(nv.nav[i])
	print("CAFE_NAV_MISSING ",missing)
	check(missing.is_empty(),"lobby, hall, corridor, east lane and esports area join up for bots","%d/%d"%[nv.nav.size()-missing.size(),nv.nav.size()])
	# Bots play a few rounds of 谁是狙神.
	var lengths=[];var walked_all=0.0;var dead_all=0
	for round_i in 3:
		game.free();await process_frame
		game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28722+round_i;game.host_game(7);game.set_process(false);game.ui.hide();game.step_volume=0
		game.phase="lobby";game.fixed_mode=2;game.start_match();game._finish_select()
		game.round_number=0;game.round_maps=[];for i in 8:game.round_maps.append("通宵网吧")
		game._next_round();game.phase_time=0
		while game.phase!="playing":await physics_frame
		var t1=game.elapsed;var moved={};var last={}
		while game.phase=="playing" and game.elapsed-t1<90:
			await physics_frame
			for q in game.players.values():
				if not q.bot or not q.alive:continue
				if last.has(q.pid):moved[q.pid]=float(moved.get(q.pid,0))+q.position.distance_to(last[q.pid])
				last[q.pid]=q.position
		lengths.append(snappedf(game.elapsed-t1,.1));walked_all+=moved.values().reduce(func(x,y):return x+y,0.0)/maxf(moved.size(),1)
		dead_all+=game.players.values().filter(func(q):return not q.alive).size()
	check(game.map_name=="通宵网吧" and dead_all>0 and walked_all/3.0>20,"bots play 谁是狙神 rounds in the net cafe","round lengths %s s, mean distance %.0f, eliminated %d"%[str(lengths),walked_all/3.0,dead_all])
	var fails=results.filter(func(x):return not x.ok)
	FileAccess.open("res://captures/maps_v35/cafe.json",FileAccess.WRITE).store_string(JSON.stringify(results,"  "))
	print("CAFE_V67 ",results.size()," checks, ",fails.size()," failures")
	game.free();await process_frame;quit()
