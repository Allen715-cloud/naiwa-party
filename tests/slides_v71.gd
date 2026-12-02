extends SceneTree
## V71: the bathhouse water slide and the park slide / log flume are faster (slide_speed 12, was 7.8 for every
## chute): ride time old vs new, the rider stays on the chute to the bottom; 传传爆 rounds last 2:00 and
## 抢夺帽子 2:30 (others unchanged).
var game
var p
var results=[]
func _initialize():run.call_deferred()
func check(ok,label,data=""):
	results.append({"ok":ok,"label":label,"data":str(data)});print("SLIDES ",("PASS " if ok else "FAIL "),label," ",data)
func ride(slide:Node3D,speed:float)->Dictionary:
	## Drop onto the top of the chute and time the ride until the rider leaves its far (low) end.
	slide.set_meta("slide_speed",speed)
	var hs=slide.get_meta("slide_half",[1.14,3.56]);var top=slide.to_global(Vector3(0,.12,-float(hs[1])+.6))
	p.alive=true;p.finished=false;p.position=top;p.velocity=Vector3.ZERO;p.push=Vector3.ZERO;p.wish=Vector2.ZERO;p.collision_layer=2
	var t=0.0;var on=false;var stayed=true;var fastest=0.0
	for i in 60*8:
		game.elapsed+=1.0/60;p.simulate(1.0/60,true);await physics_frame;t+=1.0/60
		var q=slide.to_local(p.position)
		if absf(q.x)<float(hs[0]) and absf(q.z)<float(hs[1]) and q.y>.01 and q.y<.42:on=true;fastest=maxf(fastest,p.velocity.length())
		elif on:
			stayed=q.z>float(hs[1])-1.2;break
	return {"t":snappedf(t,.01),"on":on,"stayed":stayed,"speed":snappedf(fastest,.1)}
func run():
	Engine.physics_ticks_per_second=240;Engine.time_scale=4.0
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28480;game.host_game(0);game.set_process(false);game.set_physics_process(false);game.ui.hide();game.step_volume=0
	game.phase="playing";game.mode=1;p=game.local_player();p.set_character("maodie")
	for spec in [["奶蛙洗浴中心","WaterSlide","water slide"],["奶蛙游乐园","LogFlume","log flume"],["奶蛙游乐园","park_slide","park slide"]]:
		game.load_map(spec[0]);game.attractions.refresh();game.party.map_changed();await physics_frame;await physics_frame
		var host=game.room.find_child(spec[1]+"*",true,false);var slide=host.find_child("SlideSurface",true,false) if host else null
		if slide==null:
			for s in game.attractions.slides:
				if host and host.is_ancestor_of(s):slide=s
		var speed=float(slide.get_meta("slide_speed",7.8)) if slide else 0.0
		var old=await ride(slide,7.8);var now=await ride(slide,speed);slide.set_meta("slide_speed",speed)
		check(speed>=12.0 and now.on and now.stayed and now.t<old.t*.8,"the %s is faster and still carries you to the bottom"%spec[2],"ride %.2f s -> %.2f s, top speed %.1f -> %.1f"%[old.t,now.t,old.speed,now.speed])
	var chute=null
	game.load_map("快递分拣中心");game.attractions.refresh();await physics_frame
	for s in game.attractions.slides:chute=s
	check(chute==null or not chute.has_meta("slide_speed"),"other chutes (the depot sorting chute) keep their speed")
	# Round lengths.
	var lengths={}
	game.free();await process_frame
	for mode in [1,3,2]:
		game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28481+mode;game.host_game(1);game.set_process(false);game.ui.hide();game.step_volume=0
		game.phase="lobby";game.fixed_mode=mode;game.start_match();game._finish_select()
		while game.phase!="playing":await physics_frame
		lengths[mode]=game.duration;game.free();await process_frame
	check(is_equal_approx(lengths[1],120.0) and is_equal_approx(lengths[3],150.0) and is_equal_approx(lengths[2],90.0),"传传爆 lasts 2:00, 抢夺帽子 2:30, 谁是狙神 still 1:30","%s"%str(lengths))
	var fails=results.filter(func(x):return not x.ok)
	FileAccess.open("res://captures/maps_v35/slides_v71.json",FileAccess.WRITE).store_string(JSON.stringify(results,"  "))
	print("SLIDES_V71 ",results.size()," checks, ",fails.size()," failures")
	quit()
