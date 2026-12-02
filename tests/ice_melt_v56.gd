extends SceneTree
## V56 除除冰 (mode 8) on its own map: one big octagonal ice layer over a frozen lake. A 3-second
## countdown holds everyone still; then waves of tiles crack and give way 2.5 s later (standing on
## the ice does nothing); a player caught on a breaking tile falls out and spectates; the waves grow
## from a few scattered tiles to big clumps, faster and faster; bots dodge through a real round.
const Rules=preload("res://scripts/rules.gd")
var game
var p
var ice
var results=[]
func _initialize():run.call_deferred()
func check(ok,label,data=""):
	results.append({"ok":ok,"label":label,"data":str(data)});print("MELT ",("PASS " if ok else "FAIL "),label," ",data)
func step(n):
	for i in n:
		game.elapsed+=1.0/60;game.party.tick(1.0/60);await physics_frame
		for q in game.players.values():
			if q.alive:q.simulate(1.0/60,true)
func place(q,pos):
	q.alive=true;q.finished=false;q.position=pos+Vector3.UP*.05;q.velocity=Vector3.ZERO;q.push=Vector3.ZERO;q.wish=Vector2.ZERO;q.jump_queued=false;q.collision_layer=2
func spread(keys:Array)->float:
	# Mean distance (in tiles) from each tile of a wave to its nearest neighbour in the same wave.
	if keys.size()<2:return 99.0
	var total=0.0
	for a in keys:
		var best=INF
		for b in keys:
			if a!=b:best=minf(best,Vector2(ice.tile_index[a]-ice.tile_index[b]).length())
		total+=best
	return total/keys.size()
func patches(keys:Array)->Array:
	# 8-connected groups of tiles within one wave.
	var left=keys.duplicate();var out=[]
	while not left.is_empty():
		var group=[left.pop_back()];var i=0
		while i<group.size():
			var c:Vector2i=ice.tile_index[group[i]]
			for k in left.duplicate():
				var d:Vector2i=ice.tile_index[k]-c
				if absi(d.x)<=1 and absi(d.y)<=1:group.append(k);left.erase(k)
			i+=1
		out.append(group)
	return out
func has_square(keys:Array)->bool:
	var cells={}
	for k in keys:cells[ice.tile_index[k]]=true
	for c in cells:
		if cells.has(c+Vector2i(1,0)) and cells.has(c+Vector2i(0,1)) and cells.has(c+Vector2i(1,1)):return true
	return false
func run():
	Engine.physics_ticks_per_second=240;Engine.time_scale=4.0
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28465;game.host_game(0);game.set_process(false);game.set_physics_process(false);game.phase="playing";game.mode=8;game.ui.hide();game.step_volume=0
	game.vfx.set_process(false);p=game.local_player()
	game.load_map("冰湖广场");game.party.map_changed();game.party.reset();ice=game.party.ice;await physics_frame;await physics_frame
	var ys={};for k in ice.tiles:ys[snappedf(ice.tiles[k].global_position.y,.1)]=true
	check(ice.tiles.size()==284 and ys.size()==1 and not ice.tiles.has("0_0_0") and ice.tiles.has("0_9_0"),"one big octagonal layer of ice (284 tiles)","tiles=%d layers=%d"%[ice.tiles.size(),ys.size()])
	check(Rules.MODE_NAMES[7]=="踩踩冰" and Rules.MODE_NAMES[8]=="除除冰" and game.Maps.FIXED[8]=="冰湖广场","mode 7 is now 踩踩冰; 除除冰 is mode 8 on its own map")
	# Countdown: still, and nothing cracks.
	place(p,Vector3(1.8,6,1.8));await step(3);game.party.reset();game.duration=90.0;game.time_left=90.0;game.party.begin()
	var start=p.position;var shown=ice.countdown_text()
	for i in 170:
		p.wish=Vector2(0,-1);p.jump_queued=true;await step(1)
	check(shown=="3" and p.position.distance_to(start)<.06 and ice.cracks.is_empty() and ice.wave_log.is_empty(),"3-second countdown holds everyone still","moved=%.3f"%p.position.distance_to(start))
	p.wish=Vector2.ZERO;p.jump_queued=false
	# First wave right after the countdown: a few lone tiles; standing never cracks the ice.
	await step(20)
	var first:Array=ice.wave_log[0].keys if not ice.wave_log.is_empty() else []
	var only_waves=true
	for k in ice.cracks:
		var in_wave=false
		for w in ice.wave_log:
			if w.keys.has(k):in_wave=true
		if not in_wave:only_waves=false
	check(first.size()>=2 and first.size()<=8 and only_waves,"after the countdown a first wave of a few tiles cracks; standing does not","first wave=%d"%first.size())
	# The 2.5 s delay.
	var k0:String=first[0]
	await step(115)
	var held=not ice.broken.has(k0) and ice.cracks.has(k0)
	await step(30)
	check(held and ice.broken.has(k0),"a cracking tile holds for 2.5 s, then gives way")
	# Caught on breaking ice: fall, out, spectate.
	var victim=""
	for k in ice.cracks:victim=k;break
	if victim=="":
		ice.crack("0_9_9");victim="0_9_9"
	var tile=ice.tiles[victim];place(p,tile.global_position+Vector3.UP*.3);await step(200)
	check(not p.alive and p.death_kind=="fall","a player on breaking ice falls into the lake and is out (spectating)","alive=%s y=%.1f"%[p.alive,p.position.y])
	# Over the whole round: few and scattered at first, many and clumped (and faster) at the end.
	while game.elapsed-ice.start_at<88.0:await step(30)
	var early=ice.wave_log.filter(func(w):return w.t<.15);var late=ice.wave_log.filter(func(w):return w.t>.7)
	var ec=early.map(func(w):return w.keys.size());var lc=late.map(func(w):return w.keys.size())
	var es=early.map(func(w):return spread(w.keys));var ls=late.map(func(w):return spread(w.keys))
	var avg=func(a):return a.reduce(func(x,y):return x+y,0.0)/maxf(a.size(),1)
	var gap_early=early[1].at-early[0].at if early.size()>1 else 0.0;var gap_late=late[-1].at-late[-2].at if late.size()>1 else 9.0
	check(avg.call(ec)<=8 and avg.call(lc)>avg.call(ec)*1.8 and avg.call(es)>=2.5 and avg.call(ls)<=1.6 and gap_early>=3.0 and gap_late<=1.9,
		"waves grow from a few scattered tiles to big clumps, coming faster",
		"early n=%.1f spread=%.1f gap=%.1fs | late n=%.1f spread=%.1f gap=%.1fs | waves=%d broken=%d"%[avg.call(ec),avg.call(es),gap_early,avg.call(lc),avg.call(ls),gap_late,ice.wave_log.size(),ice.broken.size()])
	# V70: late waves are several separate, irregular patches spread over the ice - never a square block.
	var late_patches=late.map(func(w):return patches(w.keys).size());var squares=late.filter(func(w):return has_square(w.keys)).size()
	var largest=0;var gaps=[]
	for w in late:
		var groups=patches(w.keys);var centres=[]
		for g in groups:
			largest=maxi(largest,g.size());var sum=Vector2.ZERO
			for k in g:sum+=Vector2(ice.tile_index[k])
			centres.append(sum/g.size())
		for a in centres.size():
			var best=INF
			for b in centres.size():
				if a!=b:best=minf(best,centres[a].distance_to(centres[b]))
			if best<INF:gaps.append(best)
	check(avg.call(late_patches)>=2.0 and squares==0 and largest<=7 and avg.call(gaps)>=3.0,"late waves: a few irregular patches, apart from each other, never a 2 x 2 square",
		"patches per wave %.1f, largest %d tiles, waves with a square %d, mean gap between patches %.1f tiles"%[avg.call(late_patches),largest,squares,avg.call(gaps)])
	# Peers: cracking and broken tiles sync.
	var s=game.party.state().duplicate(true);game.party.reset();game.party.apply_state(s)
	check(ice.broken.size()==s.ice_broken.size() and ice.tiles[ice.broken.keys()[0]].collision_layer==0,"cracking and broken tiles reach peers")
	# 踩踩冰 keeps a smaller layer than 除除冰 (closer quarters, three layers deep).
	var melt_tiles=ice.tiles.size();var melt_tile=ice.tile_size
	game.mode=7;game.load_map("雪地冰场");game.party.map_changed();await physics_frame
	var layer=ice.tiles.size()/maxi(ice.layer_tops.size(),1)
	check(layer*ice.tile_size*ice.tile_size<melt_tiles*melt_tile*melt_tile*.5,"one 踩踩冰 layer is well under half the area of the 除除冰 ice","%d tiles a layer vs %d"%[layer,melt_tiles])
	# A room of bots plays the round for real.
	game.free();await process_frame
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28466;game.host_game(7);game.set_process(false);game.ui.hide();game.step_volume=0
	game.phase="lobby";game.fixed_mode=8;game.start_match();game._finish_select();game.phase_time=0
	ice=game.party.ice
	while game.phase!="playing":await physics_frame
	var t0=game.elapsed;var alive30=-1
	while game.phase=="playing" and game.elapsed-t0<100:
		await physics_frame
		if alive30<0 and game.elapsed-t0>33:alive30=game.players.values().filter(func(q):return q.alive).size()
	check(game.map_name=="冰湖广场" and alive30>=4 and game.phase in ["results","ended"] and ice.wave_log.size()>20,"bots dodge the cracking ice through a real round","alive at 30 s=%d of %d, waves=%d broken=%d phase=%s"%[alive30,game.players.size(),ice.wave_log.size(),ice.broken.size(),game.phase])
	var fails=results.filter(func(x):return not x.ok)
	FileAccess.open("res://captures/maps_v35/ice_melt.json",FileAccess.WRITE).store_string(JSON.stringify(results,"  "))
	print("MELT_V56 ",results.size()," checks, ",fails.size()," failures")
	game.free();await process_frame;quit()
