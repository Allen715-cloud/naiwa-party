extends SceneTree
## V55 踩踩冰 (mode 7) on its winter map, with the real player body and physics:
##  three layers of ice tiles; a 3-second countdown holds everyone still; V69 standing never cracks the
##  ice - V70 a snowball breaks the tile it hits at once and the player drops to the next layer; snowballs arc down (higher throws
##  land farther), crack the tile they hit and shove a player lightly; the lake eliminates; the last
##  one standing ends the round; tiles sync to peers; a room of bots plays the round for real.
const Rules=preload("res://scripts/rules.gd")
var game
var p
var ice
var results=[]
func _initialize():run.call_deferred()
func check(ok,label,data=""):
	results.append({"ok":ok,"label":label,"data":str(data)});print("ICE ",("PASS " if ok else "FAIL "),label," ",data)
func step(n):
	for i in n:
		game.elapsed+=1.0/60;game.party.tick(1.0/60);await physics_frame
		for q in game.players.values():
			if q.alive:q.simulate(1.0/60,true)
func reset(pos):
	p.alive=true;p.finished=false;p.position=pos+Vector3.UP*.05;p.velocity=Vector3.ZERO;p.push=Vector3.ZERO;p.wish=Vector2.ZERO;p.sprint=false;p.jump_queued=false;p.collision_layer=2;p.floor_snap_length=.2
	await step(3)
func tile_under(q)->String:
	var hit=game._ray(q.position+Vector3.UP*.25,q.position-Vector3.UP*.6,[q.get_rid()])
	return str(hit.collider.get_meta("key")) if hit and hit.collider.has_meta("ice_tile") else ""
func run():
	Engine.physics_ticks_per_second=240;Engine.time_scale=4.0
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28455;game.host_game(0);game.set_process(false);game.set_physics_process(false);game.phase="playing";game.mode=7;game.ui.hide();game.step_volume=0
	game.vfx.set_process(false);p=game.local_player()
	game.load_map("雪地冰场");game.party.map_changed();game.party.reset();ice=game.party.ice;await physics_frame;await physics_frame
	var field=ice.field
	check(field!=null and ice.tiles.size()==300 and is_equal_approx(ice.fall_y,1.5),"three layers of 10 x 10 ice tiles over the lake","tiles=%d fall_y=%s"%[ice.tiles.size(),ice.fall_y])
	# Countdown: nobody moves or jumps, nothing cracks.
	await reset(Vector3(1.8,22,1.8))
	game.party.reset();game.party.begin();var start=p.position
	var shown=ice.countdown_text()
	for i in 150:
		p.wish=Vector2(0,-1);p.jump_queued=true;await step(1)
	check(shown=="3" and Vector2(p.position.x-start.x,p.position.z-start.z).length()<.05 and absf(p.position.y-start.y)<.05 and ice.cracks.is_empty(),"3-second countdown holds everyone still","shown=%s moved=%.3f"%[shown,p.position.distance_to(start)])
	p.wish=Vector2.ZERO;p.jump_queued=false
	await step(40)
	check(ice.countdown_text()=="开始！" or ice.countdown_text()=="","countdown ends with 开始！","text=%s"%ice.countdown_text())
	# V69: standing on a tile does nothing; V70: a snowball hit breaks it at once and the player drops a layer.
	await step(240)
	var key=tile_under(p);var stood=not ice.cracks.has(key) and not ice.broken.has(key)
	ice.crack(key);var gone=ice.broken.has(key) and not ice.cracks.has(key) and ice.tiles[key].collision_layer==0
	await step(60)
	check(stood,"standing on the ice for 4 s does not crack it","key=%s"%key)
	check(gone and p.alive and absf(p.position.y-13.0)<.3,"a hit tile breaks at once (no delay) and the player lands on the next layer","key=%s y=%.2f"%[key,p.position.y])
	# Snowballs: they drop as they fly; a higher throw lands farther.
	game.party.reset();game.elapsed+=10
	var land={}
	for pitch in [-.25,.15]:
		await reset(Vector3(-16.2,22,16.2));var standing=tile_under(p)
		p.yaw=-PI*.25;p.pitch=pitch;ice.throw_at.clear();ice.throw(p)
		var b=ice.balls[-1];var o:Vector3=b.p;var drop=0.0;var hitkey=""
		for i in 120:
			await step(1)
			if ice.balls.has(b):drop=maxf(drop,o.y-b.p.y)
			for k in ice.broken:
				if k!=standing:hitkey=k
			if hitkey!="":break
		land[pitch]=Vector2(ice.tiles[hitkey].global_position.x-o.x,ice.tiles[hitkey].global_position.z-o.z).length() if hitkey!="" else -1.0
		game.party.reset();game.elapsed+=1
	check(land[-.25]>0 and land[.15]>land[-.25]+3.0,"a snowball arcs down: a higher throw lands farther","flat=%.1f lofted=%.1f"%[land[-.25],land[.15]])
	# A snowball hit on a tile: gone the moment it lands.
	await reset(Vector3(-1.8,22,10.8));p.yaw=0;p.pitch=-.5;ice.throw_at.clear();ice.throw(p)
	var hit_key="";var frames=0
	for i in 90:
		await step(1);frames+=1
		for k in ice.broken:hit_key=k
		if hit_key!="":break
	check(hit_key!="" and ice.balls.is_empty() and ice.cracks.is_empty() and hit_key!=tile_under(p),"a snowball shatters the tile it hits straight away","tile=%s after %d frames"%[hit_key,frames])
	# A snowball hit on a player gives a light shove.
	game.party.reset();game.elapsed+=1
	var other=game._add_player(-50,"靶子",true,"naifrog");other.position=Vector3(5.4,22.05,-1.8);other.alive=true;other.collision_layer=2
	await reset(Vector3(-5.4,22,-1.8));other.velocity=Vector3.ZERO;await step(4)
	var aim=other.position+Vector3.UP*1.0-(p.position+Vector3.UP*(p.eye_height()-.2));var flat=Vector2(aim.x,aim.z).length();var t=flat/ice.THROW_SPEED
	p.yaw=atan2(-aim.x,-aim.z);p.pitch=atan2(aim.y+.5*ice.SNOW_GRAVITY*t*t,flat)-.06;ice.throw_at.clear();ice.throw(p)
	var peak=0.0;var hits_before=ice.hits.player
	for i in 50:
		await step(1);peak=maxf(peak,other.push.length())
	check(ice.hits.player>hits_before and peak>4.0 and peak<=ice.SHOVE+.01,"a snowball gives a player a light shove","push=%.1f"%peak)
	# The lake: below the bottom layer is out; the last one standing ends the round.
	game.party.reset();game.elapsed+=1;game.round_number=1;game.finish_count=0;game.party.settled=false
	for q in game.players.values():q.alive=true;q.finished=false;q.collision_layer=2;q.score=0
	await reset(Vector3(1.8,22,1.8));other.position=Vector3(-1.8,22.05,-1.8);other.velocity=Vector3.ZERO
	game.phase="playing";other.position=Vector3(40,-3,40)
	await step(2)
	game.time_left=30
	check(not other.alive and other.death_kind=="fall" and game.phase=="results" and p.score==Rules.ice_points(1,1) and other.score==Rules.ice_points(2,1),"the lake eliminates; the last one standing ends the round and wins","phase=%s p=%d other=%d"%[game.phase,p.score,other.score])
	game._remove_player(-50);game.phase="playing"
	# Peers get cracking and broken tiles through the snapshot.
	game.party.reset();ice.cracks["0_1_1"]=game.elapsed;ice.broken["0_2_2"]=true;ice.set_tile("0_2_2",false)
	var s=game.party.state().duplicate(true);game.party.reset();game.party.apply_state(s)
	check(ice.cracks.has("0_1_1") and ice.tiles["0_2_2"].collision_layer==0 and not ice.tiles["0_2_2"].get_node("Ice").visible,"cracking and broken tiles reach peers")
	# Schedule: all eight modes in eight rounds, 除除冰 always on its winter map.
	var rng=RandomNumberGenerator.new();rng.seed=5555;var modes=Rules.schedule(rng);var maps=game.Maps.schedule(modes,rng);var ok_maps=true
	for i in modes.size():
		if (modes[i]==7)!=(maps[i]=="雪地冰场"):ok_maps=false
	check(modes.size()==8 and modes.all(func(m):return modes.count(m)==1) and ok_maps,"eight rounds play eight different modes; 踩踩冰 has its own map",str(modes)+" "+str(maps))
	# A room of bots plays a real round.
	game.free();await process_frame
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28456;game.host_game(7);game.set_process(false);game.ui.hide();game.step_volume=0
	game.phase="lobby";game.fixed_mode=7;game.start_match();game._finish_select();game.phase_time=0
	ice=game.party.ice
	var t0=game.elapsed;var start_pos={}
	while game.phase!="playing" and game.elapsed-t0<20:await physics_frame
	for q in game.players.values():start_pos[q.pid]=q.position
	var tp=game.elapsed;var moved=0
	while game.phase=="playing" and game.elapsed-tp<45:await physics_frame
	for q in game.players.values():
		if q.bot and start_pos.has(q.pid) and q.position.distance_to(start_pos[q.pid])>4:moved+=1
	check(game.map_name=="雪地冰场" and moved>=5 and ice.throws>5 and ice.broken.size()>10,"bots run about, throw snowballs and break the ice","moved=%d throws=%d tile_hits=%d player_hits=%d broken=%d phase=%s"%[moved,ice.throws,ice.hits.tile,ice.hits.player,ice.broken.size(),game.phase])
	var fails=results.filter(func(x):return not x.ok)
	FileAccess.open("res://captures/maps_v35/ice.json",FileAccess.WRITE).store_string(JSON.stringify(results,"  "))
	print("ICE_V55 ",results.size()," checks, ",fails.size()," failures")
	game.free();await process_frame;quit()
