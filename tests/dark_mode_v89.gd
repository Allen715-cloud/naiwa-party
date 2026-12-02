extends SceneTree
## V89 mode 9 (the dark): maps it can be dealt, random spread-out spawns, the 3 s countdown (light, free to move),
## the dark and the hand-out (one item each, C4 at 6.7 %, at most two of a kind), every item's effect, drops and
## pick-ups keeping ammo, the popsicle's revive, kill credit and points, a new round when time runs out with several
## left, and the C4 ending the mode with nobody scoring. Headless.
const Maps=preload("res://scripts/map_catalog.gd")
const Rules=preload("res://scripts/rules.gd")
var game
var d
var results=[]
func _initialize():run.call_deferred()
func check(ok,label,data=""):
	results.append({"ok":ok,"label":label,"data":str(data)});print("DARK89 ",("PASS " if ok else "FAIL "),label," ",data)
func wait(seconds:float):
	var t=game.elapsed
	while game.elapsed-t<seconds:await physics_frame
func place(p,at:Vector3,yaw:=0.0):
	p.position=at;p.target_pos=at;p.velocity=Vector3.ZERO;p.push=Vector3.ZERO;p.wish=Vector2.ZERO;p.yaw=yaw;p.pitch=0;p.action_cd=0
func give(p,kind:String)->int:
	var old=d.held_id(p.pid)
	if old>=0:d.items.erase(old)
	game.arcade.held.erase(p.pid)
	if kind=="basketball":game.arcade.held[p.pid]=true;return -1
	d.next_item+=1;d.items[d.next_item]={"k":kind,"h":p.pid,"p":Vector3.ZERO,"a":int(d.AMMO.get(kind,0))};return d.next_item
func use(p):p.action_cd=0;game._action(p.pid,"primary",p.yaw,p.pitch)
func revive_all():
	for q in game.players.values():
		q.alive=true;q.finished=false;q.collision_layer=2;d.hp[q.pid]=d.HP_MAX
func run():
	Engine.physics_ticks_per_second=60;Engine.time_scale=4.0
	# ---- maps
	var hosts=Maps.maps_for(9)
	check(hosts.size()==8 and "快递分拣中心" in hosts and Maps.NAMES.slice(0,1)[0] in hosts,"mode 9 can be dealt every shared map and the depot",str(hosts))
	var rng=RandomNumberGenerator.new();var on_depot=0;var bad_map=[];var seen=0
	for seed in 400:
		rng.seed=seed;var modes=Rules.schedule(rng);var maps=Maps.schedule(modes,rng)
		for i in modes.size():
			if modes[i]!=9:continue
			seen+=1
			if maps[i]=="快递分拣中心":on_depot+=1
			if maps[i] not in hosts:bad_map.append(maps[i])
	check(seen>200 and bad_map.is_empty() and on_depot>seen/16 and on_depot<seen/3,"mode 9 turns up in most games, on its maps, the depot about as often as each other map","%d games with it, %d on the depot, bad %s"%[seen,on_depot,str(bad_map)])
	var kinds={};var picks=20000
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28689;game.host_game(5);game.set_process(false);game.ui.hide();game.step_volume=0
	d=game.party.dark
	for i in picks:var k=d.pick_kind({});kinds[k]=int(kinds.get(k,0))+1
	var c4=float(kinds.get("c4",0))/picks;var others=kinds.keys().filter(func(k):return k!="c4").map(func(k):return float(kinds[k])/picks)
	check(kinds.size()==13 and absf(c4-.015)<.005 and others.all(func(f):return absf(f-.0821)<.012),"13 items, the C4 at 1.5 % (V90), the others equally likely","c4 %.3f, others %s"%[c4,str(others.map(func(f):return snappedf(f,.001)))])
	var two={"pistol":2,"rock":2}
	var capped=true
	for i in 2000:
		if d.pick_kind(two) in ["pistol","rock"]:capped=false
	check(capped,"at most two of a kind in a hand-out")
	# ---- a round of mode 9 in the living room
	for p in game.players.values():p.bot=false   # still targets, no bot moves
	game.round_modes=[9,1,2,3,4,5,6,7];game.round_maps=["小白客厅","小白客厅","小白客厅","小白客厅","小白客厅","小白客厅","小白客厅","小白客厅"];game.round_number=0
	game._next_round();await physics_frame;game._begin_round();await physics_frame
	var ps=game.players.values();var spots=ps.map(func(p):return p.position);var apart=INF;var floor_ok=true
	for i in spots.size():
		for j in range(i+1,spots.size()):apart=minf(apart,spots[i].distance_to(spots[j]))
		var hit=game._ray(spots[i]+Vector3.UP*.4,spots[i]-Vector3.UP*.6)
		if hit.is_empty():floor_ok=false
	check(game.mode==9 and apart>3.0 and floor_ok,"everyone starts somewhere random on the map, spread out, on a floor","closest two %.1f apart"%apart)
	check(d.counting() and d.items.is_empty() and game.arcade.held.is_empty() and game.duration==63.0,"a 3-second countdown first: no items yet, a 63 s clock (3 + 60)")
	var me=ps[1];place(me,Vector3(0,.08,4),0);await physics_frame;var start=me.position
	for i in 40:me.wish=Vector2(0,-1);me.last_input=game.elapsed;await physics_frame
	me.wish=Vector2.ZERO
	check(me.position.distance_to(start)>1.0,"players can move during the countdown","moved %.1f"%me.position.distance_to(start))
	await wait(2.8)
	var held_all=game._active_ids().all(func(pid):return d.item_of(pid)!="")
	var per={}
	for pid in game._active_ids():per[d.item_of(pid)]=int(per.get(d.item_of(pid),0))+1
	check(not d.counting() and d.given and held_all and per.values().all(func(n):return n<=2),"after the countdown everyone has one item in hand, at most two of a kind",str(per))
	check(d.hp.values().all(func(h):return h==50) and d.bolts.size()==3,"50 HP each; three lightning flashes planned in the round",str(d.bolts))
	# ---- each item against a target 2 units ahead
	var a=ps[0];var b=ps[1]
	for q in ps.slice(2):place(q,Vector3(-15,q.position.y,-20+ps.find(q)*3))
	var setup=func(kind:String)->int:
		revive_all();place(a,Vector3(0,.08,4),0);place(b,Vector3(0,.08,2),0);return give(a,kind)
	var rows=[]
	for spec in [["stick",8,true],["rock",8,false],["dagger",9,false],["hammer",15,true],["guitar",7,true]]:
		var id=setup.call(spec[0]);await physics_frame;use(a);await wait(.5)
		var lost=50-d.hp_of(b.pid);var pushed=b.push.length()>.5 or b.velocity.length()>2.0 or b.position.distance_to(Vector3(0,.08,2))>.6
		rows.append("%s -%d push %s"%[spec[0],lost,str(pushed)])
		check(lost==spec[1] and pushed==spec[2],"%s: %d damage, %s"%[spec[0],spec[1],"knocks back" if spec[2] else "no knock-back"],"lost %d, pushed %s"%[lost,str(pushed)])
	# guitar riff: one note per swing, carrying on
	var gid=setup.call("guitar")
	for i in 3:use(a);await wait(.4)
	check(int(d.items[gid].a)==3 and d.RIFF==["gtr_ds5","gtr_cs5","gtr_b4","gtr_cs5","gtr_ds5","gtr_fs4","gtr_ds5","gtr_cs5"] and ResourceLoader.exists("res://assets/audio/gtr_fs4.wav"),"the guitar plays the riff note by note (V94: D#5 C#5 B4 C#5 D#5 F#4 D#5 C#5)")
	# pistol: 10 a hit, 20 rounds, the count kept when someone else picks it up
	var pid_=setup.call("pistol");await physics_frame;await physics_frame;a.pitch=-.12;use(a);await wait(.2)
	check(50-d.hp_of(b.pid)==10 and int(d.items[pid_].a)==19,"pistol: 10 damage a hit, 20 rounds","hp %d ammo %d"%[d.hp_of(b.pid),int(d.items[pid_].a)])
	d.items[pid_].a=3;d.drop_held(a.pid,a.position);place(b,a.position+Vector3(.8,0,0));b.yaw=0
	var took=d.pickup(b)
	check(took and d.held_id(b.pid)==pid_ and int(d.items[pid_].a)==3,"a dropped pistol keeps its count when picked up (E)","ammo %d"%int(d.items[pid_].a))
	for i in 4:b.action_cd=0;game._action(b.pid,"primary",0,0);await physics_frame
	check(int(d.items[pid_].a)==0 and d.held_id(b.pid)==pid_,"out of bullets it just clicks (and stays in hand)")
	# rifle: 40
	var rid=setup.call("rifle");await physics_frame;await physics_frame;a.pitch=-.12;use(a);await wait(.2)
	check(50-d.hp_of(b.pid)==40 and int(d.items[rid].a)==4 and game.holds_rifle(a),"bolt-action rifle: 40 damage, 5 rounds, aimable","hp %d"%d.hp_of(b.pid))
	# basketball: thrown, 8 + knock-back, then lies there to be picked up
	setup.call("basketball");place(b,Vector3(0,.08,-1),0);a.pitch=.0;use(a);await wait(.6)
	var balls=game.arcade.balls.values().filter(func(x):return x.kind=="basket")
	check(50-d.hp_of(b.pid)==8 and not balls.is_empty() and balls[0].life>100,"basketball: 8 damage and knock-back; stays on the ground to be picked up","hp %d"%d.hp_of(b.pid))
	for x in balls:x.node.queue_free()
	for k in game.arcade.balls.keys():game.arcade.balls.erase(k)
	# tea: +24, once per player
	var tid=setup.call("tea");d.hp[a.pid]=20;use(a);await wait(.2)
	var tid2=give(a,"tea");use(a);await wait(.2)
	check(d.hp_of(a.pid)==44 and d.items.has(tid2),"iced tea: +24 HP, only once per player (a second one does nothing)","hp %d"%d.hp_of(a.pid))
	# betel: -5 a chew, five chews, then gone
	var bid=setup.call("betel")
	for i in 5:use(a);await wait(.1)
	check(d.hp_of(a.pid)==25 and not d.items.has(bid),"betel nut: 5 chews at -5 HP each, then it's gone","hp %d"%d.hp_of(a.pid))
	# popsicle: one revive this round
	setup.call("popsicle");use(a);await wait(.2)
	var before=a.position;d.damage(a,60,b.pid,"stick");await physics_frame
	check(a.alive and d.hp_of(a.pid)==50 and a.position.distance_to(before)>2.0 and not d.revive.has(a.pid),"chocolate popsicle: one revive this round, full health, somewhere else")
	d.damage(a,60,b.pid,"stick");await physics_frame
	check(not a.alive and int(d.kills.get(b.pid,0))>=1,"the second time it's over; the kill is credited","kills %s"%str(d.kills))
	# a dead player's item drops where they fell
	revive_all();var did=setup.call("stick");d.damage(a,60,b.pid,"dagger");await physics_frame
	check(int(d.items[did].h)==0 and d.items[did].p.distance_to(a.death_origin)<1.5,"an eliminated player's item falls where they were")
	# bazooka: one rocket, 50 in a 3-tile circle
	revive_all();place(a,Vector3(0,.08,8),0);place(b,Vector3(0,.08,1),0);var zid=give(a,"bazooka");a.pitch=-.05;use(a);await wait(.8)
	check(int(d.items[zid].a)==0 and not b.alive,"bazooka: one rocket, 50 damage in a circle 3 ice tiles across","b alive %s, hp %d"%[str(b.alive),d.hp_of(b.pid)])
	# ---- a new round when time runs out with several left
	revive_all();d.kills.clear();for q in ps:place(q,Vector3(randf_range(-6,6),.08,randf_range(-6,6)))
	var r0=d.sub_round;game.time_left=0.01;await wait(.2)
	check(d.sub_round==r0+1 and game.time_left>50 and d.counting() and d.items.is_empty(),"time up with several left: a new round - fresh spots, a countdown, new items after it","round %d, %.0f s"%[d.sub_round,game.time_left])
	# ---- V90: E swaps what you hold for a basketball lying there too
	await wait(3.3)   # (the new round's countdown: no pick-ups until the lights go out)
	revive_all();place(a,Vector3(0,.08,4),0);var sid=give(a,"stick");game.arcade.next_ball+=1
	game.arcade.new_ball(game.arcade.next_ball,Vector3(.5,.6,4),Vector3.ZERO,0,"basket");await physics_frame
	var swapped=d.pickup(a)
	check(swapped and game.arcade.held.has(a.pid) and int(d.items[sid].h)==0,"E with an item in hand swaps it for a basketball lying there (the item drops)")
	game.arcade.held.erase(a.pid)
	# ---- V90: from round 8 a C4 is planted as the round starts
	revive_all();d.c4s.clear();d.sub_round=7;game.time_left=0.01;await wait(.2)
	check(d.sub_round==8 and d.c4s.size()==1 and int(d.c4s.values()[0].o)==0 and float(d.c4s.values()[0].at)-game.elapsed>38.0,"round 8: the round starts with a C4 already planted (40 s)",str(d.c4s))
	d.c4s.clear();d.sub_round=1
	# ---- scoring: kills and the last one standing
	await wait(3.3)
	for q in ps.slice(1):d.damage(q,99,a.pid,"stick")
	await wait(.3)
	check(game.phase=="results" and a.alive,"one left: the mode ends")
	var mult=Rules.multiplier(game.round_number)
	check(a.score==int(round(4*(ps.size()-1)*mult))+int(round(10*mult)),"points: %d per elimination, a bonus for the last one standing"%int(round(4*mult)),"score %d"%a.score)
	# ---- the C4 ends the mode, nobody scores
	for q in ps:q.score=0
	game.round_modes[1]=9;game._next_round();await physics_frame;game._begin_round();await wait(3.3)
	revive_all();var cid=give(a,"c4");place(a,Vector3(0,.08,2));use(a);await physics_frame
	check(d.c4s.size()==1 and not d.items.has(cid),"C4: planted with a left click")
	for k in d.c4s:d.c4s[k].at=game.elapsed+.2
	await wait(.5)
	check(d.c4_end and game.phase=="results" and game._active_ids().is_empty() and ps.all(func(q):return q.score==0),"C4 goes off: everyone out, the mode ends, nobody scores",game.result_reason)
	var fails=results.filter(func(x):return not x.ok)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://captures/v89"))
	FileAccess.open("res://captures/v89/dark_mode_v89.json",FileAccess.WRITE).store_string(JSON.stringify(results,"  "))
	print("DARK_MODE_V89 ",results.size()," checks, ",fails.size()," failures")
	game.leave_game();game.free();await process_frame;quit()
