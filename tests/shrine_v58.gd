extends SceneTree
## V58 木头人 on its own map (彼岸参道): the guardian sits in the hall and sees the whole approach; cover
## (torii pillars, meme statues, paper effigies, lanterns, rocks) hides you; the shallows slow you but
## never eliminate; a missed hop between stepping stones only drops you in the water; the sky eye and
## the tentacles follow the guardian and touch no one; bots finish a real round.
var game
var p
var shrine
var results=[]
func _initialize():run.call_deferred()
func check(ok,label,data=""):
	results.append({"ok":ok,"label":label,"data":str(data)});print("SHRINE ",("PASS " if ok else "FAIL "),label," ",data)
func step(n):
	for i in n:
		game.elapsed+=1.0/60;await physics_frame
		for q in game.players.values():
			if q.alive and not q.finished:q.simulate(1.0/60,true)
func place(q,pos,yaw=0.0):
	q.alive=true;q.finished=false;q.position=pos+Vector3.UP*.06;q.velocity=Vector3.ZERO;q.push=Vector3.ZERO;q.wish=Vector2.ZERO;q.jump_queued=false;q.collision_layer=2;q.yaw=yaw;q.red_body_yaw=yaw;q.look_moved=false;q.revive_grace=0
func watched_while_moving(pos:Vector3)->bool:
	## Stand at pos, walk north while the guardian watches: true if that gets you eliminated.
	place(p,pos);await step(3)
	game.light_state=2;game.red_elapsed=.5;game.light_timer=99.0;game.guardian.rotation.y=0
	p.wish=Vector2(0,-1);await step(2)
	game._redlight(1.0/60)
	var out=not p.alive
	p.wish=Vector2.ZERO;game.light_state=0;p.alive=true;p.collision_layer=2
	return out
func run():
	Engine.physics_ticks_per_second=240;Engine.time_scale=4.0
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28581;game.host_game(0);game.set_process(false);game.set_physics_process(false);game.phase="playing";game.mode=0;game.ui.hide();game.step_volume=0
	game.vfx.set_process(false);p=game.local_player();p.set_character("maodie")
	game.load_map("彼岸参道");game.party.map_changed();game.attractions.refresh();game.arena_features.refresh();shrine=game.party.shrine;await physics_frame;await physics_frame
	check(game.Maps.FIXED.get(0)=="彼岸参道" and shrine.active and not game.Maps.schedule([0,1,2,3,4,5,6,7],game.rng).slice(1).has("彼岸参道"),"木头人 plays only on its own map (and the map hosts nothing else)",game.Maps.FIXED)
	check(absf(game.finish_z+28.4)<.01 and absf(game.guardian.position.y-4.9)<.01 and absf(game.guardian.position.z+39.0)<.01,"the guardian sits in the hall (raised 3.2), the finish line is at the foot of its steps","guardian %s finish %.1f"%[game.guardian.position,game.finish_z])
	var slots_ok=true
	for i in 12:
		var s=game.redlight_slot(i,12);if s.z<38.0:slots_ok=false
	check(slots_ok,"all twelve start slots are on the ferry landing")
	# Cover: moving behind a meme statue, a paper effigy, a torii pillar or a rock is safe; in the open it is not.
	var covered=[["sun statue",Vector3(-3,0,11.6)],["paper effigy",Vector3(4,0,11.4)],["torii pillar",Vector3(4.8,0,14.9)],["stone lantern",Vector3(-10,0,11.2)],["river rock",Vector3(-3,-1.2,-12.8)]]
	var hidden=[];var seen=[]
	for c in covered:
		if await watched_while_moving(c[1]):seen.append(c[0])
		else:hidden.append(c[0])
	var open_spots=[Vector3(0,0,24),Vector3(0,0,-5),Vector3(0,0,-24)];var caught=0
	for o in open_spots:
		if await watched_while_moving(o):caught+=1
	check(seen.is_empty() and caught==open_spots.size(),"behind cover the guardian can't see you move; in the open it can","hidden=%s seen=%s caught in the open %d/%d"%[hidden,seen,caught,open_spots.size()])
	# Wading is slow and harmless.
	place(p,Vector3(0,-1.2,-15.5));await step(10);var a=p.position;p.wish=Vector2(0,-1);p.sprint=true;await step(60);p.wish=Vector2.ZERO
	var wade=Vector2(p.position.x-a.x,p.position.z-a.z).length()
	place(p,Vector3(0,0,30));await step(10);a=p.position;p.wish=Vector2(0,-1);await step(60);p.wish=Vector2.ZERO
	var dry=Vector2(p.position.x-a.x,p.position.z-a.z).length()
	check(wade<dry*.65 and wade>dry*.4 and p.alive,"wading through the shallows is slow (about half speed) and never eliminates","wade %.2f vs dry %.2f u/s"%[wade,dry])
	# Walk out of the water up the bank.
	place(p,Vector3(0,-1.2,-19.0),0.0);p.wish=Vector2(0,-1);p.sprint=true;await step(150);p.wish=Vector2.ZERO
	check(p.position.y>-.05 and p.position.z<-22.2,"the banks slope, so you walk straight out of the water","at %s"%str(p.position.snapped(Vector3.ONE*.1)))
	# Stepping stones: a sprint hop clears each gap; walking off the edge only drops you into the shallows.
	var stones=[Vector3(-9,.2,-11.6),Vector3(-10.2,.2,-15.2),Vector3(-9,.2,-18.8)];var hops=0
	place(p,stones[0])
	for i in range(1,stones.size()):
		# Walk to the edge, hop, and let go of the keys once over the next stone (as a player would).
		var d=stones[i]-p.position;p.yaw=atan2(-d.x,-d.z);p.wish=Vector2(0,-1);p.sprint=false
		while Vector2(p.position.x-stones[i-1].x,p.position.z-stones[i-1].z).length()<.75:await step(1)
		p.jump_queued=true
		for k in 80:
			await step(1)
			if Vector2(p.position.x-stones[i].x,p.position.z-stones[i].z).length()<.5:p.wish=Vector2.ZERO
			if p.grounded and k>4:break
		p.wish=Vector2.ZERO;await step(10)
		if p.position.y>.0 and Vector2(p.position.x-stones[i].x,p.position.z-stones[i].z).length()<1.1:hops+=1
		place(p,stones[i])
	place(p,stones[0],PI*.5);p.wish=Vector2(0,-1);await step(120);p.wish=Vector2.ZERO
	check(hops==2 and p.alive and p.position.y<-.9,"a hop takes you from stone to stone; walking off one only drops you into the water","hops=%d, after walking off: y=%.2f alive=%s"%[hops,p.position.y,p.alive])
	# The eye opens and the tentacles rise when the guardian turns; they touch no one.
	game.light_state=2;for i in 90:shrine._process(1.0/30)
	var open_eye=shrine.eye_open;var up=shrine.rise
	game.light_state=0;for i in 120:shrine._process(1.0/30)
	var bodies=shrine.root_fx.find_children("*","CollisionObject3D",true,false).size()
	check(open_eye>.95 and up>.95 and shrine.eye_open<.05 and shrine.rise<.05 and bodies==0,"the sky eye opens and the tentacles rise while it watches, then close and sink; no colliders","open %.2f rise %.2f -> %.2f / %.2f, colliders %d"%[open_eye,up,shrine.eye_open,shrine.rise,bodies])
	# A real round with bots.
	game.free();await process_frame
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28582;game.host_game(7);game.set_process(false);game.ui.hide();game.step_volume=0
	game.phase="lobby";game.fixed_mode=0;game.start_match();game._finish_select();game.phase_time=0
	while game.phase!="playing":await physics_frame
	var t0=game.elapsed
	while game.phase=="playing" and game.elapsed-t0<95:await physics_frame
	check(game.map_name=="彼岸参道" and game.finish_count>=2,"bots get through the torii, the lily field and the shallows to the finish","finished %d of %d, phase %s"%[game.finish_count,game.players.size(),game.phase])
	var fails=results.filter(func(x):return not x.ok)
	FileAccess.open("res://captures/maps_v35/shrine.json",FileAccess.WRITE).store_string(JSON.stringify(results,"  "))
	print("SHRINE_V58 ",results.size()," checks, ",fails.size()," failures")
	game.free();await process_frame;quit()
