extends SceneTree
## V61 奶蛙游乐园 rebuilt (传传爆 / 谁是狙神 / 抢夺帽子): the lagoon with its island and humped bridges,
## wading and ramps, the log-flume tower and flume, the mirror maze, mirrored team ends for 谁是狙神, and
## bots playing all three modes on it. (The rides, bumper cars included, are covered by park_rides_v37.)
var game
var p
var results=[]
func _initialize():run.call_deferred()
func check(ok,label,data=""):
	results.append({"ok":ok,"label":label,"data":str(data)});print("PARK ",("PASS " if ok else "FAIL "),label," ",data)
func step(n):
	for i in n:
		game.elapsed+=1.0/60;await physics_frame
		for q in game.players.values():
			if q.alive:q.simulate(1.0/60,true)
func place(q,pos,yaw=0.0):
	q.alive=true;q.finished=false;q.position=pos+Vector3.UP*.06;q.velocity=Vector3.ZERO;q.push=Vector3.ZERO;q.wish=Vector2.ZERO;q.jump_queued=false;q.collision_layer=2;q.yaw=yaw
func walk(q,path:Array,limit:int,hop:=false)->Dictionary:
	var i=0;var low=INF;var high=-INF;var last=q.position
	for f in limit:
		low=minf(low,q.position.y);high=maxf(high,q.position.y)
		if i>=path.size():q.wish=Vector2.ZERO;return {"ok":true,"low":low,"high":high}
		var t:Vector3=path[i];var d=Vector2(t.x-q.position.x,t.z-q.position.z)
		if d.length()<.8 and absf(t.y-q.position.y)<1.6:i+=1;continue
		q.yaw=atan2(-d.x,-d.y);q.wish=Vector2(0,-1);q.sprint=true
		if hop and q.grounded and f%12==0 and q.position.distance_to(last)<.08:q.jump_queued=true
		last=q.position
		await step(1)
	q.wish=Vector2.ZERO;return {"ok":false,"low":low,"high":high}
func run():
	Engine.physics_ticks_per_second=240;Engine.time_scale=4.0
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28621;game.host_game(0);game.set_process(false);game.set_physics_process(false);game.phase="playing";game.mode=3;game.ui.hide();game.step_volume=0
	game.vfx.set_process(false);p=game.local_player();p.set_character("maodie")
	game.load_map("奶蛙游乐园");game.party.map_changed();game.attractions.refresh();game.arena_features.refresh();await physics_frame;await physics_frame
	check(game.Maps.MODES_FOR["奶蛙游乐园"]==[1,2,3,9] and game.room.get_meta("half_size")==Vector2(36,44),"the rebuilt park hosts 传传爆, 谁是狙神 and 抢夺帽子 (72 x 88)")
	# Across the lagoon by the north bridge, round the island, out by the south bridge - dry all the way.
	place(p,Vector3(0,0,-18.5),PI)
	var r=await walk(p,[Vector3(0,1.4,-10),Vector3(0,0,-4.2),Vector3(3.6,0,0),Vector3(0,0,4.2),Vector3(0,1.4,10),Vector3(0,0,18.5)],60*20)
	check(r.ok and r.low>-.2 and r.high>1.2,"over a humped bridge to the island and off the other side without getting wet","low %.2f high %.2f end %s"%[r.low,r.high,str(p.position.snapped(Vector3.ONE*.1))])
	# Wading is slow; the ramps lead out.
	place(p,Vector3(-13.2,-1.4,4.5),-PI/2);await step(5);var a=p.position;p.wish=Vector2(0,-1);p.sprint=true;await step(60);p.wish=Vector2.ZERO
	var wade=Vector2(p.position.x-a.x,p.position.z-a.z).length()
	place(p,Vector3(-11,-1.4,8.5),PI);var out=await walk(p,[Vector3(-11,-.6,12.6),Vector3(-11,0,17.5)],60*8)
	check(wade<4.6 and out.ok and p.position.y>-.05,"wading in the lagoon is slow; the ramps take you out","wade %.2f u/s"%wade)
	# Up the flume tower and down the flume into the lagoon.
	place(p,Vector3(30.5,0,13.0),0.0)
	var up=await walk(p,[Vector3(30.5,2.5,8.2),Vector3(30.5,6.3,2.8),Vector3(30.5,10,-2.6),Vector3(30.5,10,-6.0)],60*15,true)
	var deck=p.position.y
	place(p,Vector3(28.6,10,-6.0),PI/2);p.wish=Vector2(0,-1);var t0=game.elapsed;var landed=false
	for i in 60*6:
		await step(1)
		if p.position.y<-.9 and p.position.x<14.0:landed=true;break
	p.wish=Vector2.ZERO
	check(up.ok and deck>9.8 and landed,"climb the flume tower, ride the log flume down into the lagoon","deck %.2f, flume %.1f s"%[deck,game.elapsed-t0])
	# Nav graph: the maze, the island and the tower deck all join the rest of the park.
	var nv=game.bot_nav;nv.ready()
	var comp={};var start=nv.nearest_node(Vector3(0,.05,30));var st=[start];comp[start]=true
	while not st.is_empty():
		var c=st.pop_back()
		for e in nv.links[c]:
			if not comp.has(e[0]):comp[e[0]]=true;st.append(e[0])
	var maze_in=0;var maze_all=0;var island=false;var tower=false
	for i in nv.nav.size():
		var q:Vector3=nv.nav[i]
		if absf(q.x+26.5)<8 and absf(q.z-4)<8 and q.y<1:
			maze_all+=1
			if comp.has(i):maze_in+=1
		if absf(q.x)<4 and absf(q.z)<4 and q.y>-.5 and comp.has(i):island=true
		if q.y>9 and comp.has(i):tower=true
	check(maze_in>=12 and island and tower,"the mirror maze, the island and the flume tower are all reachable (bots can path there)","maze %d/%d"%[maze_in,maze_all])
	# Mirrored ends for 谁是狙神.
	var red=[];var blue=[]
	for i in 6:
		var a0=game.room.get_node("Gameplay/Team0Spawn%d"%i).global_position;var b0=game.room.get_node("Gameplay/Team1Spawn%d"%i).global_position
		red.append(a0.z);blue.append(b0.z)
	var mr=red.reduce(func(x,y):return x+y,0.0)/6.0;var mb=blue.reduce(func(x,y):return x+y,0.0)/6.0
	check(mr>30 and mb<-30 and absf(mr+mb)<4,"谁是狙神 teams start at opposite ends (main gate / castle), mirrored","red z %.1f, blue z %.1f"%[mr,mb])
	# Bots play each mode on the park; between them they use both the west and the east lands.
	var any_west=false;var any_east=false
	for mode in [1,2,3]:
		game.free();await process_frame
		game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28622+mode;game.host_game(7);game.set_process(false);game.ui.hide();game.step_volume=0
		game.phase="lobby";game.fixed_mode=mode;game.start_match();game._finish_select()
		game.round_number=0;game.round_maps=[];for i in 8:game.round_maps.append("奶蛙游乐园")
		game.round_modes=[];for i in 8:game.round_modes.append(mode)  # V120: the 60 s of play may span rounds; keep them all this mode
		game._next_round();game.phase_time=0
		while game.phase!="playing":await physics_frame
		# V120: 60 s of *play*, across rounds if needed. A 谁是狙神 round ends as soon as one team is out (often after
		# 15-30 s), so one round alone made the distance a coin toss around the 60 threshold (seeded runs showed the
		# map look has no effect on it). Positions jump at round starts, so only playing frames count.
		var moved={};var last={};var west=false;var east=false;var dead=0;var played=0.0;var prev=game.elapsed;var guard=game.elapsed
		while played<60.0 and game.phase!="ended" and game.elapsed-guard<240.0:
			await physics_frame
			var dt=game.elapsed-prev;prev=game.elapsed
			if game.phase!="playing":last.clear();continue
			played+=dt
			dead=maxi(dead,game.players.values().filter(func(q):return not q.alive).size())
			for q in game.players.values():
				if not q.bot or not q.alive:continue
				if q.position.x<-18:west=true
				if q.position.x>18:east=true
				if last.has(q.pid):moved[q.pid]=float(moved.get(q.pid,0))+q.position.distance_to(last[q.pid])
				last[q.pid]=q.position
		var walked=moved.values().reduce(func(x,y):return x+y,0.0)/maxf(moved.size(),1)
		var extra=(dead>0) if mode==2 else (west or east)
		any_west=any_west or west;any_east=any_east or east
		check(game.map_name=="奶蛙游乐园" and walked>60 and extra,"bots play %s across the whole park"%["传传爆","谁是狙神","抢夺帽子"][mode-1],"mean distance %.0f in %.0f s of play, west %s east %s, eliminated %d, phase %s"%[walked,played,west,east,dead,game.phase])
	check(any_west and any_east,"bots use both the west land (bumper cars, maze, pirate ship) and the east land (wheel, flume, teacups)","west %s east %s"%[any_west,any_east])
	var fails=results.filter(func(x):return not x.ok)
	FileAccess.open("res://captures/maps_v35/park.json",FileAccess.WRITE).store_string(JSON.stringify(results,"  "))
	print("PARK_V61 ",results.size()," checks, ",fails.size()," failures")
	game.free();await process_frame;quit()
