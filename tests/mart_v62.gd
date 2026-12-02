extends SceneTree
## V62 小超市 rebuilt (传传爆 / 谁是狙神 / 抢夺帽子): stock ladders up to the gondola tops, a sprint jump from
## top to top across an aisle, the checkout belts, the stockroom racking climb, drinkable coolers, the nav
## graph, mirrored team ends and bots playing all three modes on it.
var game
var p
var results=[]
func _initialize():run.call_deferred()
func check(ok,label,data=""):
	results.append({"ok":ok,"label":label,"data":str(data)});print("MART ",("PASS " if ok else "FAIL "),label," ",data)
func step(n):
	for i in n:
		game.elapsed+=1.0/60;game.arena_features.tick(1.0/60);await physics_frame
		for q in game.players.values():
			if q.alive:q.simulate(1.0/60,true)
func place(q,pos,yaw=0.0):
	q.alive=true;q.finished=false;q.position=pos+Vector3.UP*.06;q.velocity=Vector3.ZERO;q.push=Vector3.ZERO;q.wish=Vector2.ZERO;q.jump_queued=false;q.collision_layer=2;q.yaw=yaw
func walk(q,path:Array,limit:int,hop:=false)->bool:
	var i=0;var last=q.position
	for f in limit:
		if i>=path.size():q.wish=Vector2.ZERO;return true
		var t:Vector3=path[i];var d=Vector2(t.x-q.position.x,t.z-q.position.z)
		if d.length()<.8 and absf(t.y-q.position.y)<1.0:i+=1;continue
		q.yaw=atan2(-d.x,-d.y);q.wish=Vector2(0,-1);q.sprint=true
		if hop and q.grounded and f%12==0 and q.position.distance_to(last)<.08:q.jump_queued=true
		last=q.position
		await step(1)
	q.wish=Vector2.ZERO;return false
func run():
	Engine.physics_ticks_per_second=240;Engine.time_scale=4.0
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28631;game.host_game(0);game.set_process(false);game.set_physics_process(false);game.phase="playing";game.mode=3;game.ui.hide();game.step_volume=0
	game.vfx.set_process(false);p=game.local_player();p.set_character("maodie")
	game.load_map("小超市");game.party.map_changed();game.attractions.refresh();game.arena_features.refresh();await physics_frame;await physics_frame
	check(game.Maps.MODES_FOR["小超市"]==[1,2,3,9] and game.room.get_meta("half_size")==Vector2(28,36),"the rebuilt supermarket hosts 传传爆, 谁是狙神 and 抢夺帽子 (56 x 72)")
	# A stock ladder up to a gondola top.
	place(p,Vector3(-12.3,0,-2.6),PI)
	var up=await walk(p,[Vector3(-12.3,7.3,3.5)],60*8)
	check(up and p.position.y>7.1,"climb a stock ladder onto a gondola top","y %.2f"%p.position.y)
	# Sprint jump from one gondola top to the next across a 5-wide aisle.
	place(p,Vector3(-13.4,7.3,11.5),-PI/2);await step(3);p.wish=Vector2(0,-1);p.sprint=true;var jumped=false;var air=false;var landed=false
	for i in 60*4:
		if not jumped and p.position.x>-11.25 and p.grounded:p.jump_queued=true;jumped=true
		await step(1)
		if not p.grounded:air=true
		if air and p.grounded:landed=true;break
	p.wish=Vector2.ZERO
	check(landed and p.position.y>7.1 and p.position.x>-5.7 and p.position.x<-2.5,"sprint-jump from one gondola top to the next across an aisle","landed at %s"%str(p.position.snapped(Vector3.ONE*.1)))
	# The same jump at walking pace falls short (sprint is needed).
	place(p,Vector3(-13.4,7.3,11.5),-PI/2);await step(3);p.wish=Vector2(0,-1);p.sprint=false;jumped=false;air=false;var short=false
	for i in 60*4:
		if not jumped and p.position.x>-11.25 and p.grounded:p.jump_queued=true;jumped=true
		await step(1)
		if not p.grounded:air=true
		if air and p.grounded:short=p.position.y<1.0;break
	p.wish=Vector2.ZERO
	check(short,"at walking pace the same jump falls short, into the aisle","landed at %s"%str(p.position.snapped(Vector3.ONE*.1)))
	# Standing on a checkout belt carries you toward the exit.
	place(p,Vector3(-14.2,3.72,20.2),PI);await step(4);var a=p.position;await step(120)
	check(p.position.z-a.z>3.0 and p.position.y>3.5,"the checkout belts carry you along","moved %.1f in 2 s"%(p.position.z-a.z))
	# Stockroom: carton steps, rack deck, cartons, the top deck.
	place(p,Vector3(-19.0,0,-29.5),PI/2)
	var rack=await walk(p,[Vector3(-23.95,1.2,-30.6),Vector3(-26.55,2.4,-30.6),Vector3(-26.2,3.6,-33.4),Vector3(-24.3,4.8,-33.8),Vector3(-22.1,6.0,-33.8),Vector3(-18.0,7.2,-33.8)],60*20,true)
	check(rack and p.position.y>7.0,"climb the stockroom racking to its top deck","end %s"%str(p.position.snapped(Vector3.ONE*.1)))
	check(game.attractions.bottles.size()==56,"four drinks coolers with 14 drinkable bottles each","bottles %d"%game.attractions.bottles.size())
	# Nav graph: every floor waypoint joins up, and the gondola tops are reachable.
	var nv=game.bot_nav;nv.ready()
	var comp={};var start=nv.nearest_node(Vector3(0,.05,31));var st=[start];comp[start]=true
	while not st.is_empty():
		var c=st.pop_back()
		for e in nv.links[c]:
			if not comp.has(e[0]):comp[e[0]]=true;st.append(e[0])
	var ground=0;var ground_in=0;var tops=0;var stock=false
	for i in nv.nav.size():
		var q:Vector3=nv.nav[i]
		if q.y<1:
			ground+=1
			if comp.has(i):ground_in+=1
			if q.x<-14.5 and q.z<-25.5 and comp.has(i):stock=true
		elif comp.has(i):tops+=1
	var missing=[]
	for i in nv.nav.size():
		if nv.nav[i].y<1 and not comp.has(i):missing.append(nv.nav[i])
	print("MART_NAV_MISSING ",missing)
	check(ground_in==ground and stock and tops>=8,"the whole floor, the stockroom and the gondola tops join up for bots","floor %d/%d, tops %d"%[ground_in,ground,tops])
	# Mirrored ends for 谁是狙神.
	var red=[];var blue=[]
	for i in 6:
		red.append(game.room.get_node("Gameplay/Team0Spawn%d"%i).global_position.z);blue.append(game.room.get_node("Gameplay/Team1Spawn%d"%i).global_position.z)
	var mr=red.reduce(func(x,y):return x+y,0.0)/6.0;var mb=blue.reduce(func(x,y):return x+y,0.0)/6.0
	check(mr>28 and mb<-28 and absf(mr+mb)<4,"谁是狙神 teams start at opposite ends (entrance / fresh food), mirrored","red z %.1f, blue z %.1f"%[mr,mb])
	# Bots play each mode.
	var any_front=false;var any_back=false;var any_top=false
	for mode in [1,2,3]:
		game.free();await process_frame
		game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28632+mode;game.host_game(7);game.set_process(false);game.ui.hide();game.step_volume=0
		game.phase="lobby";game.fixed_mode=mode;game.start_match();game._finish_select()
		game.round_number=0;game.round_maps=[];for i in 8:game.round_maps.append("小超市")
		game._next_round();game.phase_time=0
		while game.phase!="playing":await physics_frame
		var t1=game.elapsed;var moved={};var last={};var front=false;var back=false;var top=false
		while game.phase=="playing" and game.elapsed-t1<60:
			await physics_frame
			for q in game.players.values():
				if not q.bot or not q.alive:continue
				if q.position.z>20:front=true
				if q.position.z<-20:back=true
				if q.position.y>7.0:top=true
				if last.has(q.pid):moved[q.pid]=float(moved.get(q.pid,0))+q.position.distance_to(last[q.pid])
				last[q.pid]=q.position
		print("MART_ROUND mode ",mode," lasted ",snappedf(game.elapsed-t1,.1))
		var walked=moved.values().reduce(func(x,y):return x+y,0.0)/maxf(moved.size(),1)
		var dead=game.players.values().filter(func(q):return not q.alive).size()
		any_front=any_front or front;any_back=any_back or back;any_top=any_top or top
		var extra=(dead>0) if mode==2 else (front or back)
		var need=20.0 if mode==2 else 60.0
		check(game.map_name=="小超市" and walked>need and extra,"bots play %s across the store"%["传传爆","谁是狙神","抢夺帽子"][mode-1],"mean distance %.0f, front %s back %s top %s, eliminated %d, phase %s"%[walked,front,back,top,dead,game.phase])
	check(any_front and any_back and any_top,"bots use the checkouts, the fresh-food end and the gondola tops","front %s back %s top %s"%[any_front,any_back,any_top])
	var fails=results.filter(func(x):return not x.ok)
	FileAccess.open("res://captures/maps_v35/mart.json",FileAccess.WRITE).store_string(JSON.stringify(results,"  "))
	print("MART_V62 ",results.size()," checks, ",fails.size()," failures")
	game.free();await process_frame;quit()
