extends SceneTree
## V47 玻璃桥 mode on its own map, with the real player body and physics:
##  layout (16 rows x 2 panes, trap rows scale with players), the next row is a jump and the one
##  after is out of reach, a fragile pane shatters and the player falls out, a tempered pane holds,
##  the finish scores in order, panes sync to peers, the schedule gives the mode its own map,
##  and a room of bots gets across.
const Rules=preload("res://scripts/rules.gd")
var game
var p
var results=[]
func _initialize():run.call_deferred()
func check(ok,label,data=""):
	results.append({"ok":ok,"label":label,"data":str(data)});print("GLASS ",("PASS " if ok else "FAIL "),label," ",data)
func step(n):
	for i in n:
		game.party.tick(1.0/60);await physics_frame;p.simulate(1.0/60,true)
func reset(pos):
	p.alive=true;p.finished=false;p.position=pos+Vector3.UP*.05;p.velocity=Vector3.ZERO;p.push=Vector3.ZERO;p.wish=Vector2.ZERO;p.sprint=true;p.crouch_wish=false;p.crouching=false;p.apply_body();p.jump_queued=false;p.collision_layer=2;p.floor_snap_length=.2
	await step(4)
func leap(a:Vector3,b:Vector3)->Dictionary:
	await reset(a)
	var best=99.0
	for i in 90:
		var d=b-p.position;var planar=Vector2(d.x,d.z)
		p.yaw=atan2(-d.x,-d.z);p.wish=Vector2(0,-1) if planar.length()>.3 else Vector2.ZERO
		if i==8:p.jump_queued=true
		await step(1);best=minf(best,Vector2(b.x-p.position.x,b.z-p.position.z).length())
		if i>12 and p.grounded and absf(p.position.y-b.y)<.25 and planar.length()<1.2:return {"ok":true,"y":p.position.y}
		if p.position.y<b.y-2.0:break
	return {"ok":false,"y":p.position.y,"closest":best}
func run():
	Engine.physics_ticks_per_second=240;Engine.time_scale=4.0
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28447;game.host_game(5);game.set_process(false);game.set_physics_process(false);game.phase="playing";game.mode=6;game.ui.hide();game.step_volume=0
	game.vfx.set_process(false);game.arena_features.set_process(false);p=game.local_player()
	game.load_map("玻璃桥");game.party.map_changed();game.party.reset();await physics_frame;await physics_frame
	var party=game.party;var bridge=party.bridge
	var rows=int(bridge.get_meta("rows"));var top=float(bridge.get_meta("top"));var pitch=float(bridge.get_meta("pitch"));var z0=float(bridge.get_meta("z0"));var cols=bridge.get_meta("columns")
	var trap_rows={}
	for key in party.fragile:trap_rows[key.split("_")[0]]=int(trap_rows.get(key.split("_")[0],0))+1
	var single=trap_rows.values().all(func(c):return c==1)
	check(party.panes.size()==rows*2 and rows==6,"bridge has 6 rows of paired panes","panes=%d"%party.panes.size())
	check(party.fragile.size()==Rules.glass_traps(game.players.size(),rows) and single,"trap rows follow the player count, one fragile pane each","players=%d traps=%d"%[game.players.size(),party.fragile.size()])
	check(Rules.glass_traps(1,6)==2 and Rules.glass_traps(6,6)==4 and Rules.glass_traps(12,6)==6,"trap rows: 2 alone, 4 with six, all 6 with twelve players")
	# Jumps on an all-tempered bridge: the next row is reachable, the one after is not.
	var saved=party.fragile.duplicate();party.fragile.clear()
	var pane=func(r,c):return Vector3(float(cols[c]),top,z0-r*pitch)
	var start=Vector3(float(cols[0]),top,z0+pitch+.6)
	for ch in ["maodie","naifrog"]:
		p.set_character(ch)
		var r1=await leap(start,pane.call(0,0));check(r1.ok,ch+" jumps from the start platform onto row 1",r1)
		var r2=await leap(pane.call(3,0),pane.call(4,1));check(r2.ok,ch+" jumps diagonally to the other column of the next row",r2)
		var r3=await leap(pane.call(2,0),pane.call(4,0));check(not r3.ok,ch+" cannot skip a row (falls into the gap)",r3)
	p.set_character("maodie")
	party.fragile=saved
	# Fragile pane: landing on it shatters it, the player drops into the pit and is out.
	var bad=party.fragile.keys()[0];var parts=bad.split("_");var r=int(parts[0]);var c=int(parts[1])
	await reset(pane.call(r,c))
	var fell=false
	for i in 240:
		await step(1)
		if not p.alive:fell=true;break
	check(party.broken.has(bad) and fell and p.death_kind=="fall","a fragile pane shatters and the player falls out","broken=%s alive=%s y=%.1f"%[party.broken.has(bad),p.alive,p.position.y])
	var other="%d_%d"%[r,1-c]
	await reset(pane.call(r,1-c));await step(60)
	check(p.alive and absf(p.position.y-top)<.2 and party.proven.has(other) and not party.broken.has(other),"the tempered pane of a trap row holds","y=%.2f"%p.position.y)
	# Peers: the broken pane goes through the snapshot.
	var s=party.state().duplicate(true);party.broken.clear();party.set_pane(bad,true);party.apply_state(s)
	check(party.panes[bad].collision_layer==0 and not party.panes[bad].get_child(1).visible,"broken panes reach peers through the snapshot")
	# Finish: crossing onto the finish platform scores by arrival.
	game.finish_count=0;var before=p.score
	await reset(Vector3(0,top,float(bridge.get_meta("finish_z"))+.6))
	p.yaw=0;p.wish=Vector2(0,-1);await step(30);p.wish=Vector2.ZERO
	check(p.finished and p.score>before and game.finish_count==1,"reaching the finish platform scores","score +%d"%(p.score-before))
	# Schedule: seven modes in eight rounds, 玻璃桥 always on its own map, spawns on the start platform.
	var rng=RandomNumberGenerator.new();rng.seed=4747;var modes=Rules.schedule(rng)
	var maps=game.Maps.schedule(modes,rng);var ok_maps=true
	for i in modes.size():
		if (modes[i]==6)!=(maps[i]=="玻璃桥"):ok_maps=false
	check(modes.size()==8 and modes.all(func(m):return modes.count(m)==1) and ok_maps,"schedule covers all seven modes and pairs 玻璃桥 with its map",str(modes))
	game.phase="lobby";game.fixed_mode=6;game.start_match();game._finish_select() # V48: skip character select
	var on_start=true
	for q in game.players.values():
		if absf(q.position.y-top)>.2 or q.position.z<z0+pitch-1.4:on_start=false
	check(game.map_name=="玻璃桥" and game.mode==6 and on_start,"round 1 loads 玻璃桥 and spawns everyone on the start platform","map=%s"%game.map_name)
	# A room of bots plays the round for real.
	game.phase_time=0;game.set_physics_process(true)
	var best_row=-1;var t=0.0
	while t<95.0 and game.phase=="playing" or t<1.0:
		await physics_frame;t+=1.0/60
		for q in game.players.values():
			if q.bot and q.alive:best_row=maxi(best_row,int(floor((z0+pitch*.5-q.position.z)/pitch)))
	var finished=game.players.values().filter(func(q):return q.bot and q.finished).size()
	var fallen=game.players.values().filter(func(q):return q.bot and not q.alive).size()
	check(best_row>=3 or finished>0,"bots work their way across the bridge","furthest row=%d finished=%d fallen=%d broken=%d"%[best_row+1,finished,fallen,party.broken.size()])
	game.set_physics_process(false)
	var fails=results.filter(func(x):return not x.ok)
	FileAccess.open("res://captures/maps_v35/glass_bridge.json",FileAccess.WRITE).store_string(JSON.stringify(results,"  "))
	print("GLASS_BRIDGE_V47 ",results.size()," checks, ",fails.size()," failures")
	game.free();await process_frame;quit()
