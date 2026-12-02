extends SceneTree
## V68 速递 dock: walking up a dock ramp from anywhere in front of it (straight, from the sides, along
## the rails, past the bollards) and up the side stairs never gets a player stuck.
var game
var p
var results=[]
func _initialize():run.call_deferred()
func check(ok,label,data=""):
	results.append({"ok":ok,"label":label,"data":str(data)});print("RAMP ",("PASS " if ok else "FAIL "),label," ",data)
func step(n):
	for i in n:
		game.elapsed+=1.0/60;await physics_frame
		for q in game.players.values():
			if q.alive:q.simulate(1.0/60,true)
func place(q,pos):
	q.alive=true;q.finished=false;q.position=pos+Vector3.UP*.06;q.velocity=Vector3.ZERO;q.push=Vector3.ZERO;q.wish=Vector2.ZERO;q.jump_queued=false;q.collision_layer=2;q.crouch_wish=false
func climb(start:Vector3,goal:Vector3,limit:=60*8,via=null)->Dictionary:
	## Walk (no jumping) at the goal (through via first); stuck = no progress for a second.
	place(p,start);var still=0;var last=p.position;var target=via if via!=null else goal
	for f in limit:
		var d=Vector2(target.x-p.position.x,target.z-p.position.z)
		if via!=null and target==via and d.length()<.8:target=goal;continue
		if target==goal and d.length()<1.0 and absf(goal.y-p.position.y)<.6:p.wish=Vector2.ZERO;return {"ok":true}
		p.yaw=atan2(-d.x,-d.y);p.wish=Vector2(0,-1);p.sprint=true
		await step(1)
		if p.position.distance_to(last)<.01:still+=1
		else:still=0
		last=p.position
		if still>60:break
	p.wish=Vector2.ZERO
	return {"ok":false,"at":p.position.snapped(Vector3.ONE*.1)}
func run():
	Engine.physics_ticks_per_second=240;Engine.time_scale=4.0
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28731;game.host_game(0);game.set_process(false);game.set_physics_process(false);game.phase="playing";game.mode=5;game.ui.hide();game.step_volume=0
	game.vfx.set_process(false);p=game.local_player()
	game.load_map("快递分拣中心");game.party.map_changed();await physics_frame;await physics_frame
	for ch in ["maodie","naifrog"]:
		p.set_character(ch);var stuck=[]
		for x0 in [-16.0,0.0,16.0]:
			# Ramp foot at z -11.6, top (4.8) at z -26.
			for start in [Vector3(x0,0,-9.5),Vector3(x0-2.8,0,-10.2),Vector3(x0+2.8,0,-10.2),Vector3(x0-6.2,0,-10.0),Vector3(x0+6.2,0,-10.0),Vector3(x0-4.4,0,-12.5),Vector3(x0+4.4,0,-12.5)]:
				for gx in [x0-2.6,x0,x0+2.6]:
					var r=await climb(start,Vector3(gx,4.8,-28.5),60*8,Vector3(gx,0,-11.2))
					if not r.ok:stuck.append("%s->%.1f at %s"%[str(start),gx,str(r.at)])
		check(stuck.is_empty(),"%s walks up the dock ramps from every side without getting stuck"%ch,"%d stuck: %s"%[stuck.size(),str(stuck.slice(0,4))])
		var stair_stuck=[]
		for x0 in [-24.0,24.0]:
			for dx in [-2.0,0.0,2.0]:
				var r=await climb(Vector3(x0+dx,0,-15.0),Vector3(x0+dx,4.8,-28.5))
				if not r.ok:stair_stuck.append("%.1f at %s"%[x0+dx,str(r.at)])
		check(stair_stuck.is_empty(),"%s walks up the side stairs onto the dock (no jumping)"%ch,"%d stuck: %s"%[stair_stuck.size(),str(stair_stuck)])
	var fails=results.filter(func(x):return not x.ok)
	FileAccess.open("res://captures/maps_v35/depot_ramp_v68.json",FileAccess.WRITE).store_string(JSON.stringify(results,"  "))
	print("DEPOT_RAMP_V68 ",results.size()," checks, ",fails.size()," failures")
	game.free();await process_frame;quit()
