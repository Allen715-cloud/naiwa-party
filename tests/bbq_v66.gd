extends SceneTree
## V66 曼巴烧烤摊 rebuilt (传传爆 / 谁是狙神 / 抢夺帽子): up the steel stair and up the ladder to the roof
## terrace, loops through the shop (front, west door + alley, east door + passage), into the street court
## by a gate and out by an open back corner, grill smoke, the drinkable iced tea, the nav graph (roof
## included), mirrored team ends and bots playing all three modes.
var game
var p
var results=[]
func _initialize():run.call_deferred()
func check(ok,label,data=""):
	results.append({"ok":ok,"label":label,"data":str(data)});print("BBQ ",("PASS " if ok else "FAIL "),label," ",data)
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
		if d.length()<.8 and absf(t.y-q.position.y)<1.6:i+=1;continue
		q.yaw=atan2(-d.x,-d.y);q.wish=Vector2(0,-1);q.sprint=true
		await step(1)
	q.wish=Vector2.ZERO;return false
func run():
	Engine.physics_ticks_per_second=240;Engine.time_scale=4.0
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28701;game.host_game(0);game.set_process(false);game.set_physics_process(false);game.phase="playing";game.mode=3;game.ui.hide();game.step_volume=0
	game.vfx.set_process(false);p=game.local_player();p.set_character("naifrog")
	game.load_map("曼巴烧烤摊");game.party.map_changed();game.attractions.refresh();game.arena_features.refresh();await physics_frame;await physics_frame
	check(game.Maps.MODES_FOR["曼巴烧烤摊"]==[1,2,3,9] and game.room.get_meta("half_size")==Vector2(28,36),"the rebuilt BBQ street hosts 传传爆, 谁是狙神 and 抢夺帽子 (56 x 72)")
	# Up the steel stair onto the roof terrace.
	place(p,Vector3(15.5,0,-15.5),PI)
	var up=await walk(p,[Vector3(15.5,0,-17.6),Vector3(15.5,10.5,-34.6),Vector3(12.0,10.5,-35.0),Vector3(8.0,10.5,-34.0),Vector3(4.0,10.5,-30.0)],60*20)
	check(up and p.position.y>10.3,"up the steel stair onto the roof terrace","end %s"%str(p.position.snapped(Vector3.ONE*.1)))
	# Up the ladder at the front.
	place(p,Vector3(-20.6,0,-19.6),0.0)
	var ladder=await walk(p,[Vector3(-20.6,10.5,-21.2),Vector3(-20.6,10.5,-24.5),Vector3(-16.0,10.5,-25.0)],60*15)
	check(ladder and p.position.y>10.3,"up the ladder onto the roof terrace","end %s"%str(p.position.snapped(Vector3.ONE*.1)))
	# Through the shop: in at the front, out of the west door, round the alley.
	place(p,Vector3(-5.5,0,-17.0),0.0)
	var west=await walk(p,[Vector3(-5.5,0,-20.5),Vector3(-11.5,0,-23.4),Vector3(-20.0,0,-23.4),Vector3(-20.0,0,-30.0),Vector3(-24.6,0,-30.0),Vector3(-24.6,0,-18.0)],60*25)
	check(west,"through the shop and out of the west door into the alley")
	place(p,Vector3(-4.0,0,-24.5),0.0)
	var east=await walk(p,[Vector3(4.0,0,-25.0),Vector3(8.0,0,-27.0),Vector3(12.0,0,-27.0),Vector3(12.0,0,-18.0)],60*20)
	check(east,"out of the shop's east door and down the passage beside the stair")
	# Into the court through a gate and out by an open back corner.
	place(p,Vector3(-8.0,0,17.5),0.0)
	var court=await walk(p,[Vector3(-8.0,0,22.0),Vector3(-8.0,0,30.0),Vector3(-14.5,0,34.4),Vector3(-19.5,0,34.4),Vector3(-19.5,0,22.0)],60*20)
	check(court,"into the street court by a gate, out by an open back corner")
	check(game.party.shrine.steam_fx.get_child_count()>=4,"the charcoal grills smoke","%d plumes"%game.party.shrine.steam_fx.get_child_count())
	check(game.attractions.bottles.size()==12,"the iced-tea fridge still holds 12 drinkable bottles","%d"%game.attractions.bottles.size())
	# Nav graph.
	var nv=game.bot_nav;nv.ready()
	var comp={};var start=nv.nearest_node(Vector3(0,.05,0));var st=[start];comp[start]=true
	while not st.is_empty():
		var c=st.pop_back()
		for e in nv.links[c]:
			if not comp.has(e[0]):comp[e[0]]=true;st.append(e[0])
	var all=0;var joined=0;var roof=0;var missing=[]
	for i in nv.nav.size():
		all+=1
		if comp.has(i):
			joined+=1
			if nv.nav[i].y>10:roof+=1
		else:missing.append(nv.nav[i])
	print("BBQ_NAV_MISSING ",missing)
	check(joined==all and roof>=6,"the street, the shop, the court and the roof terrace join up for bots","%d/%d, roof %d"%[joined,all,roof])
	# A bot following the waypoints gets onto the roof.
	place(p,Vector3(4.5,0,-7.0));var reached=false
	for i in 60*25:
		var target=nv.steer(p,Vector3(-6.5,10.55,-30.0));var d=target-p.position
		if Vector2(d.x,d.z).length()>.3:p.yaw=atan2(-d.x,-d.z);p.wish=Vector2(0,-1)
		else:p.wish=Vector2.ZERO
		p.sprint=true;await step(1)
		if p.position.y>10.2:reached=true;break
	p.wish=Vector2.ZERO
	check(reached,"bots can find their way up to the roof terrace")
	# Mirrored ends for 谁是狙神.
	var red=[];var blue=[]
	for i in 6:
		red.append(game.room.get_node("Gameplay/Team0Spawn%d"%i).global_position.z);blue.append(game.room.get_node("Gameplay/Team1Spawn%d"%i).global_position.z)
	var mr=red.reduce(func(x,y):return x+y,0.0)/6.0;var mb=blue.reduce(func(x,y):return x+y,0.0)/6.0
	check(mr>26 and mb<-26 and absf(mr+mb)<5,"谁是狙神 teams start at opposite ends (court / shop)","red z %.1f, blue z %.1f"%[mr,mb])
	for mode in [1,2,3]:
		game.free();await process_frame
		game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28702+mode;game.host_game(7);game.set_process(false);game.ui.hide();game.step_volume=0
		game.phase="lobby";game.fixed_mode=mode;game.start_match();game._finish_select()
		game.round_number=0;game.round_maps=[];for i in 8:game.round_maps.append("曼巴烧烤摊")
		game._next_round();game.phase_time=0
		while game.phase!="playing":await physics_frame
		var t1=game.elapsed;var moved={};var last={};var front=false;var back=false;var high=false
		while game.phase=="playing" and game.elapsed-t1<60:
			await physics_frame
			for q in game.players.values():
				if not q.bot or not q.alive:continue
				if q.position.z>18:front=true
				if q.position.z<-18:back=true
				if q.position.y>9:high=true
				if last.has(q.pid):moved[q.pid]=float(moved.get(q.pid,0))+q.position.distance_to(last[q.pid])
				last[q.pid]=q.position
		var walked=moved.values().reduce(func(x,y):return x+y,0.0)/maxf(moved.size(),1)
		var dead=game.players.values().filter(func(q):return not q.alive).size()
		var need=20.0 if mode==2 else 60.0
		check(game.map_name=="曼巴烧烤摊" and walked>need and (dead>0 if mode==2 else (front or back)),"bots play %s along the street"%["传传爆","谁是狙神","抢夺帽子"][mode-1],"mean distance %.0f, court end %s, shop end %s, roof %s, eliminated %d, phase %s"%[walked,front,back,high,dead,game.phase])
	var fails=results.filter(func(x):return not x.ok)
	FileAccess.open("res://captures/maps_v35/bbq.json",FileAccess.WRITE).store_string(JSON.stringify(results,"  "))
	print("BBQ_V66 ",results.size()," checks, ",fails.size()," failures")
	game.free();await process_frame;quit()
