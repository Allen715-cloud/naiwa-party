extends SceneTree
## V60 奶蛙洗浴中心 rebuilt (传传爆 / 抢夺帽子): two floors joined by two grand staircases, a ring gallery
## round the pool hall, a water slide into the big pool, wading, the swirl pool, pool steps, and bots that
## chase across both floors.
var game
var p
var results=[]
func _initialize():run.call_deferred()
func check(ok,label,data=""):
	results.append({"ok":ok,"label":label,"data":str(data)});print("SPA ",("PASS " if ok else "FAIL "),label," ",data)
func step(n):
	for i in n:
		game.elapsed+=1.0/60;await physics_frame
		for q in game.players.values():
			if q.alive:q.simulate(1.0/60,true)
func place(q,pos,yaw=0.0):
	q.alive=true;q.finished=false;q.position=pos+Vector3.UP*.06;q.velocity=Vector3.ZERO;q.push=Vector3.ZERO;q.wish=Vector2.ZERO;q.jump_queued=false;q.collision_layer=2;q.yaw=yaw
func walk(q,path:Array,limit:int,hop:=false)->bool:
	var i=0;var last=q.position;var still=0
	for f in limit:
		if i>=path.size():q.wish=Vector2.ZERO;return true
		var t:Vector3=path[i];var d=Vector2(t.x-q.position.x,t.z-q.position.z)
		if d.length()<.8 and absf(t.y-q.position.y)<1.6:i+=1;continue
		q.yaw=atan2(-d.x,-d.y);q.wish=Vector2(0,-1);q.sprint=true
		if hop and q.grounded and f%20==0 and q.position.distance_to(last)<.05:q.jump_queued=true
		last=q.position
		await step(1)
	q.wish=Vector2.ZERO;return false
func run():
	Engine.physics_ticks_per_second=240;Engine.time_scale=4.0
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28601;game.host_game(0);game.set_process(false);game.set_physics_process(false);game.phase="playing";game.mode=3;game.ui.hide();game.step_volume=0
	game.vfx.set_process(false);p=game.local_player();p.set_character("maodie")
	game.load_map("奶蛙洗浴中心");game.party.map_changed();game.attractions.refresh();game.arena_features.refresh();await physics_frame;await physics_frame
	check(game.Maps.MODES_FOR["奶蛙洗浴中心"]==[1,3,9] and game.room.get_meta("half_size")==Vector2(32,40),"the rebuilt bathhouse hosts 传传爆 and 抢夺帽子 (64 x 80, two floors)")
	# Up the west staircase, round the ring gallery, down the east staircase.
	# V82: the staircases turn - lower flight from the lobby (x 23.5 .. 26.5) to the corner landing, then up the wall.
	place(p,Vector3(-20.5,0,37.4),-PI/2)
	var up=await walk(p,[Vector3(-25,1,37.4),Vector3(-28.6,2.1,37.4),Vector3(-29,2.1,34.6),Vector3(-29,6,29.5),Vector3(-29,12,20.4),Vector3(-25,12,19.5)],60*14)
	var top_y=p.position.y
	var ring=await walk(p,[Vector3(-20,12,18),Vector3(-17.4,12,2),Vector3(-17.4,12,-22),Vector3(-17.4,12,-27.4),Vector3(-12,12,-27.4),Vector3(12,12,-27.4),Vector3(17.4,12,-27.4),Vector3(17.4,12,-22),Vector3(17.4,12,2),Vector3(20,12,18),Vector3(25,12,19.5)],60*40)
	var down=await walk(p,[Vector3(29,12,20.4),Vector3(29,6,29.5),Vector3(29,2.1,35.4),Vector3(28.4,2.1,37.4),Vector3(21,0,37.4)],60*14)
	check(up and top_y>11.8 and ring and down and p.position.y<.3,"up one grand staircase, all the way round the first-floor ring, down the other","top y %.2f, end %s"%[top_y,str(p.position.snapped(Vector3.ONE*.1))])
	# Water slide: from the gallery into the big pool in a couple of seconds.
	place(p,Vector3(-6,12,-27.6),PI);p.wish=Vector2(0,-1);var t0=game.elapsed;var landed=false
	for i in 60*6:
		await step(1)
		if p.position.y<-.9 and p.position.z>-10.0:landed=true;break
	p.wish=Vector2.ZERO
	check(landed and game.elapsed-t0<3.5,"the water slide drops you from the gallery into the big pool","%.1f s, at %s"%[game.elapsed-t0,str(p.position.snapped(Vector3.ONE*.1))])
	# Wading is slow; out by the pool steps.
	place(p,Vector3(-9.5,-1.5,-12),PI);await step(5);var a=p.position;p.wish=Vector2(0,-1);p.sprint=true;await step(60);p.wish=Vector2.ZERO
	var wade=Vector2(p.position.x-a.x,p.position.z-a.z).length()
	place(p,Vector3(9.5,-1.5,-7.0),PI);var out=await walk(p,[Vector3(9.5,-.9,-2.9),Vector3(9.5,0,2.0)],60*8)
	check(wade<4.6 and out and p.position.y>-.05,"wading is slow; the pool ramps take you back out","wade %.2f u/s, out at %s"%[wade,str(p.position.snapped(Vector3.ONE*.1))])
	# Swirl pool: standing still, the current carries you round.
	place(p,Vector3(26,-1.5,-6.0));await step(5);a=p.position;await step(120)
	var drift=p.position.distance_to(a)
	check(drift>3.0 and p.position.y<-1.0,"the swirl pool's current carries you round","drift %.1f in 2 s"%drift)
	# Locker rooms loop: lobby -> west lockers -> hall -> corridor -> lobby, all walkable.
	place(p,Vector3(-19.5,0,23),PI)
	# (V82: round the column at (-16.6, 3) - its marble base is solid now)
	var loop=await walk(p,[Vector3(-19.5,0,18.5),Vector3(-19.5,0,8),Vector3(-19.5,0,3),Vector3(-18.5,0,1.0),Vector3(-3,0,1.0),Vector3(0,0,9),Vector3(0,0,18),Vector3(0,0,23)],60*20)
	check(loop,"locker rooms and the corridor join the lobby and the hall in loops")
	# Bots chase across both floors, in both modes.
	for mode in [1,3]:
		game.free();await process_frame
		game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28602+mode;game.host_game(7);game.set_process(false);game.ui.hide();game.step_volume=0
		game.phase="lobby";game.fixed_mode=mode;game.start_match();game._finish_select()
		# Force this round onto the bathhouse.
		game.round_number=0;game.round_maps=[];for i in 8:game.round_maps.append("奶蛙洗浴中心")
		game._next_round();game.phase_time=0
		while game.phase!="playing":await physics_frame
		var t1=game.elapsed;var upstairs={};var moved={};var last={}
		while game.phase=="playing" and game.elapsed-t1<88:
			await physics_frame
			for q in game.players.values():
				if not q.bot or not q.alive:continue
				if q.position.y>11.0:upstairs[q.pid]=true
				if last.has(q.pid):moved[q.pid]=float(moved.get(q.pid,0))+q.position.distance_to(last[q.pid])
				last[q.pid]=q.position
		var walked=moved.values().reduce(func(x,y):return x+y,0.0)/maxf(moved.size(),1)
		check(game.map_name=="奶蛙洗浴中心" and upstairs.size()>=(1 if mode==1 else 2) and walked>60,"bots chase across both floors (%s)"%["传传爆" if mode==1 else "抢夺帽子"],"bots upstairs at some point %d, mean distance %.0f, phase %s"%[upstairs.size(),walked,game.phase])
	var fails=results.filter(func(x):return not x.ok)
	FileAccess.open("res://captures/maps_v35/spa.json",FileAccess.WRITE).store_string(JSON.stringify(results,"  "))
	print("SPA_V60 ",results.size()," checks, ",fails.size()," failures")
	game.free();await process_frame;quit()
