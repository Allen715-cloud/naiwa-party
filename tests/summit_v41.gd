extends SceneTree
const Rules=preload("res://scripts/rules.gd")
## V41 攀登顶峰 (奶蛙峰, three laps to 48.6) — plus the new traps (rams, fans, conveyors, blinking tiles): beach spawns, ladder tower, spinning discs and the swing carry riders.
## V69: the mode is 冲冲榜 (was 涨潮) - no water; reaching the summit plateau finishes in order and scores by rank,
## a finish gate stands where the summit ramp meets the plateau, and bots race up a real round.
var game
var p
var results=[]
func _initialize():run.call_deferred()
func check(ok,label,data=""):
	results.append({"ok":ok,"label":label,"data":str(data)});print("SUMMIT ",("PASS " if ok else "FAIL "),label," ",data)
func step(n):
	for i in n:await physics_frame;p.simulate(1.0/60,true)
func reset(pos):
	p.alive=true;p.finished=false;p.position=pos+Vector3.UP*.05;p.velocity=Vector3.ZERO;p.push=Vector3.ZERO;p.wish=Vector2.ZERO;p.sprint=false;p.crouch_wish=false;p.crouching=false;p.apply_body();p.jump_queued=false;p.carry_kind=0;p.collision_layer=2;p.revive_grace=0
	await step(4)
func clear_at(pos)->bool:
	var q=PhysicsShapeQueryParameters3D.new();var s=CapsuleShape3D.new();s.radius=.47;s.height=2.98;q.shape=s;q.transform=Transform3D(Basis.IDENTITY,pos+Vector3.UP*1.55);q.collision_mask=1
	return game.room.get_world_3d().direct_space_state.intersect_shape(q,1).is_empty()
func run():
	Engine.physics_ticks_per_second=240;Engine.time_scale=4.0
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28366;game.host_game(0);game.set_process(false);game.set_physics_process(false);game.ui.hide();game.step_volume=0
	game.party.set_process(false);game.vfx.set_process(false);p=game.local_player();p.set_character("maodie")
	game.mode=4;game.load_map("攀登顶峰");game.duration=160;game.time_left=160;game.attractions.refresh();game.arena_features.refresh();game.party.map_changed();game.party.reset();game.phase="playing";game.duration=120;game.time_left=120
	await physics_frame;await physics_frame
	# Tide spawns (main.gd spawn_at) stand on clear beach.
	var bad=[]
	for i in 12:
		var s=game.spawn_at(i,-1)
		var hit=game.room.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(s+Vector3.UP*.3,s-Vector3.UP*.4,1))
		if not clear_at(s) or hit.is_empty():bad.append(i)
	check(bad.is_empty(),"12 tide spawns on clear beach","bad=%s"%[bad])
	# Ladder: push toward the face from the ledge, end up on the next tier.
	var ladder=game.room.get_node("Furniture").find_children("wood_ladder*","",false,false)[0]
	await reset(ladder.to_global(Vector3(0,0,1.2)))
	var start_y=p.position.y
	for i in 150:
		var d=ladder.global_position-p.position;p.yaw=atan2(-d.x,-d.z);p.wish=Vector2(0,-1);await step(1)
		if p.position.y>start_y+3.9 and p.grounded:break
	p.wish=Vector2.ZERO
	check(p.position.y>start_y+3.9,"ladder climbs the 4.0 tower","from %.1f to %.2f"%[start_y,p.position.y])
	# 冲冲榜: the finish line sits at the summit plateau, with a gate where the ramp arrives.
	var summit_floor=48.6
	var arch=game.party.finish_arch
	check(absf(game.party.race_finish_y-(summit_floor-.35))<.05 and arch!=null and arch.global_position.y>summit_floor-.6 and game.party.station_heights.size()==25,"the finish is the summit plateau, with a gate at the top of the ramp","finish y %.2f, gate %s, stations %d"%[game.party.race_finish_y,str(arch.global_position.snapped(Vector3.ONE*.1)) if arch else "none",game.party.station_heights.size()])
	# Spinning discs and the swinging bridge carry a rider.
	var a=game.attractions
	check(a.carousels.size()==2 and a.swings.size()==1,"two spinning discs and one swinging bridge","%d / %d"%[a.carousels.size(),a.swings.size()])
	for disc in a.carousels:
		game.elapsed=0;a.tick(0);await reset(disc.get_node("Deck").to_global(Vector3(1.6,.02,0)));var st=p.position
		for i in 120:
			game.elapsed+=1.0/60;a.tick(1.0/60);await step(1)
		check(p.position.distance_to(st)>1.2 and absf(p.position.y-st.y)<.4,"spinning disc carries a rider","moved %.2f"%p.position.distance_to(st))
	var sw=a.swings[0];game.elapsed=0;a.tick(0);await reset(sw.get_node("Boat").to_global(Vector3(0,-5.98,0)));var sy=[]
	for i in 160:
		game.elapsed+=1.0/60;a.tick(1.0/60);await step(1);sy.append(p.position.x+p.position.z)
	check(sy.max()-sy.min()>1.5 and p.position.y>0,"swinging bridge carries a rider","travel %.2f"%(sy.max()-sy.min()))
	# New traps, driven by arena_features with the real player body.
	var af=game.arena_features;af.refresh()
	var ram=af.pendulums[0];var arm=ram.get_node("Arm")
	var hit_pos=ram.global_position-Vector3.UP*5.0-Vector3.UP*1.0
	await reset(hit_pos);var before=p.position;var hit=false
	for i in 120:
		game.elapsed+=1.0/60;af.tick(1.0/60);await step(1)
		if p.position.distance_to(before)>1.5:hit=true;break
	check(hit,"swinging log ram knocks a player off the bridge","moved %.2f"%p.position.distance_to(before))
	var fan=af.fans[0];game.elapsed=-float(fan.get_meta("phase"))+.1
	await reset(fan.to_local(Vector3.ZERO)*0+fan.global_position+fan.global_basis.z*3.0-Vector3.UP*.6);before=p.position
	for i in 50:
		game.elapsed+=1.0/60;af.tick(1.0/60);await step(1)
	var blown=(p.position-before).dot(fan.global_basis.z)
	check(blown>1.0,"wind fan gust pushes a player","pushed %.2f"%blown)
	var belt=af.conveyors[0];var a3:Vector3=belt.get_meta("a");var b3:Vector3=belt.get_meta("b");var mid=a3.lerp(b3,.5)
	await reset(mid);before=p.position
	for i in 60:
		game.elapsed+=1.0/60;af.tick(1.0/60);await step(1)
	check((p.position-before).dot((a3-b3).normalized())>1.0,"conveyor carries a standing player back down","moved %.2f"%(p.position-before).dot((a3-b3).normalized()))
	var tile=af.blinkers[0].node;var v=tile.get_meta("blink");var seen_off=false;var seen_on=false
	for i in 300:
		game.elapsed+=1.0/60;af.tick(1.0/60)
		var solid=af.blinkers[0].bodies[0].collision_layer==1
		if solid:seen_on=true
		else:seen_off=true
	check(seen_on and seen_off,"neon tiles blink solid / gone","period %s"%v[0])
	af.blinkers[0].bodies[0].collision_layer=1
	# No water any more: a player on the beach stays in the race all round.
	game.party.reset();game.finish_count=0;game.round_number=1
	await reset(Vector3(0,0,26));game.time_left=game.duration*.1
	for i in 120:
		game.party.race_tick(1.0/60);await step(1)
	check(p.alive and not p.finished,"no tide: a player down on the beach is still racing late in the round","y %.1f"%p.position.y)
	# Walking up the summit ramp onto the plateau finishes the race, first place scores most.
	var route:Array=game.party.tide_routes[0];var top_i=route.size()-1
	while top_i>0 and route[top_i].y>game.party.station_heights.back()+.2:top_i-=1
	var waiting=game._add_player(-61,"还在爬",true,"maodie");waiting.alive=true;waiting.finished=false;waiting.position=Vector3(4,0,26)  # someone still climbing keeps the round going
	p.score=0;game.time_left=150;await reset(route[top_i]);var finished_at=-1.0;var k=top_i
	for i in 60*8:
		var target:Vector3=route[k];var d=Vector2(target.x-p.position.x,target.z-p.position.z)
		if d.length()<.6 and k<route.size()-1:k+=1;continue
		p.yaw=atan2(-d.x,-d.y);p.wish=Vector2(0,-1);game.party.race_tick(1.0/60);await step(1)
		if game.party.race_ranks.has(p.pid):finished_at=game.elapsed;break
	p.wish=Vector2.ZERO
	# V73: arriving scores in order, the round keeps its clock, and you stay in play (no spectating).
	var arrived=game.party.race_ranks.get(p.pid,0)==1
	check(arrived and not p.finished and p.alive and p.collision_layer==2 and game.finish_count==1 and p.score==Rules.finish_points(1,game.players.size(),1) and game.party.hud_text().begins_with("已冲上山顶") and game.time_left>140,"reaching the summit plateau scores first place; no 30 s cut, the clock runs on","score %d, hud %s, time left %.1f"%[p.score,game.party.hud_text(),game.time_left])
	var other=game._add_player(-60,"第二名",true,"naifrog");other.alive=true;other.finished=false;other.collision_layer=2;other.position=Vector3(route[route.size()-1].x,summit_floor+.05,route[route.size()-1].z);other.velocity=Vector3.ZERO;other.grounded=true
	await step(3);game.party.race_tick(1.0/60)
	check(game.party.race_ranks.get(other.pid,0)==2 and other.score==Rules.finish_points(2,game.players.size(),1) and other.score<p.score and game.phase=="playing","the next one up takes second place and fewer points","score %d"%other.score)
	game._remove_player(-60)
	# Up on the summit you can still walk about, and jump back down; scoring again is not possible.
	var top_pos=p.position;var score_up=p.score;var count_up=game.finish_count
	for i in 60:
		var to_c=game.party.peak_centre-p.position;p.yaw=atan2(-to_c.x,-to_c.z);p.wish=Vector2(0,-1);game.party.race_tick(1.0/60);await step(1)
	p.wish=Vector2.ZERO
	var walked=p.position.distance_to(top_pos)
	p.position=route[top_i]+Vector3.UP*.05;await step(10);p.position=route.back()+Vector3.UP*.05;await step(10);game.party.race_tick(1.0/60)
	check(walked>2.0 and p.score==score_up and game.finish_count==count_up,"after arriving you walk freely; coming up again scores nothing","walked %.1f from %s, score %d, alive %s, laugh %.1f, crouch %s"%[walked,str(top_pos.snapped(Vector3.ONE*.1)),p.score,p.alive,p.laugh_left,p.crouching])
	# V75: a fall into the sea (water underfoot, splash) puts you back at the start on the beach.
	await reset(Vector3(9.0,-1.2,13.0));var sea_at=p.position
	var wet=game.arena_features.pool_at(p.position)!=null
	game.party.race_tick(1.0/60);var landed=p.position;await step(10)
	var spawns=[];for i in 12:spawns.append(game.spawn_at(i,-1))
	var at_start=spawns.any(func(s):return Vector2(s.x-landed.x,s.z-landed.z).length()<.3)
	check(wet and p.alive and at_start and absf(p.position.y)<.3,"a fall into the sea puts you back at the start on the beach (still racing)","from %s to %s"%[str(sea_at.snapped(Vector3.ONE*.1)),str(p.position.snapped(Vector3.ONE*.1))])
	# Everyone up ends the round early.
	game._remove_player(-61);game.party.race_ranks.clear();game.finish_count=1;game.party.race_ranks[p.pid]=1;game.party.race_tick(1.0/60)
	check(game.phase=="results" and game.result_reason.contains("冲上山顶"),"once everyone is up the round ends","phase %s, %s"%[game.phase,game.result_reason])
	# Bots race a real round of 冲冲榜 up the course.
	game.free();await process_frame
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28367;game.host_game(5);game.set_process(false);game.ui.hide();game.step_volume=0
	game.phase="lobby";game.fixed_mode=4;game.start_match();game._finish_select();game.phase_time=0
	var t0=game.elapsed
	while game.phase!="playing" and game.elapsed-t0<20:await physics_frame
	var best=0.0;var tp=game.elapsed
	while game.phase=="playing" and game.elapsed-tp<200:
		await physics_frame
		for q in game.players.values():
			if q.bot:best=maxf(best,q.position.y)
	check(game.map_name=="攀登顶峰" and game.mode==4 and best>20.0,"bots race a real round of 冲冲榜 up the course (past the first lap)","highest bot y %.1f, finished %d, phase %s, %s"%[best,game.finish_count,game.phase,game.result_reason])
	FileAccess.open("res://captures/maps_v35/summit_v41.json",FileAccess.WRITE).store_string(JSON.stringify(results,"  "))
	var fails=results.filter(func(r):return not r.ok)
	print("SUMMIT_V41 ",results.size()," checks, ",fails.size()," failures")
	game.free();await process_frame;quit()
