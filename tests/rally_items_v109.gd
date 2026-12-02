extends SceneTree
## V109 车车爆 items: boxes (touch -> the passenger gets one, equal odds, replaces, comes back after 6 s), standing
## to use, the pistol (body -1 / wheel -2, 10 shots), iced tea (nitro), basketball / rock (-1, boost blocked), dagger
## (wheel -10 / body -1), rocket and C4 (blast -> 0, the C4 in hand too), flashbang (stops cars 2.5 s, no damage),
## your own car can be hit, the 耄耋 barrier (5 s, 15 s cooldown after, shove, resistance, blocks enemy items, shields
## its car from a rocket), bots using items. Headless. Args: -- [time scale=2]
const Rules=preload("res://scripts/rules.gd")
var game
var r
var it
var results=[]
func _initialize():run.call_deferred()
func check(ok,label,data=""):
	results.append({"ok":ok,"label":label,"data":str(data)});print("ITEMS109 ",("PASS " if ok else "FAIL "),label," ",data)
func wait(seconds:float):
	var t=game.elapsed
	while game.elapsed-t<seconds:await physics_frame
func park(car,d:float,lane:=0.0):
	var i=r.index_at(d);var h=r.heading(i);var side=Vector3(-h.z,0,h.x)
	car.pos=r.line[i]+side*lane+Vector3.UP*.4;car.yaw=r.yaw_of(h);car.vel=Vector3.ZERO;car.speed=0.0;car.i=i;car.dur=20;car.flat=-1;car.repair=0.0
	car.stun=0.0;car.block=0.0;car.nitro=0.0;car.flip=0.0;car.launched=false
	car.node.global_position=car.pos;car.node.rotation.y=car.yaw
func aim_at(p,at:Vector3)->Array:
	var eye=p.position+Vector3.UP*p.eye_height();var to=at-eye
	return [atan2(-to.x,-to.z),atan2(to.y,Vector2(to.x,to.z).length())]
func fire(p,at:Vector3):
	var a=aim_at(p,at);p.action_cd=0;game._action(p.pid,"primary",a[0],a[1])
func hold(p,k:String):it.held[p.pid]={"k":k,"a":{"pistol":10,"bazooka":1}.get(k,1),"arm":-1.0}
func run():
	Engine.physics_ticks_per_second=60;Engine.time_scale=float(OS.get_cmdline_user_args()[0]) if OS.get_cmdline_user_args().size()>0 else 2.0
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28769;game.host_game(5);game.ui.hide();game.step_volume=0
	r=game.party.rally;it=r.items
	game.round_modes=[10,1,1,1,1,1,1,1];game.round_maps=[];game.round_number=0
	game._next_round();await physics_frame;game._begin_round();await physics_frame
	for p in game.players.values():p.bot=false;p.last_input=1e9   # (the host's keyboard aside, nobody moves on their own)
	var free_cars=range(3).filter(func(k):return 1 not in r.cars[k].members)
	var A=r.cars[free_cars[0]];var B=r.cars[free_cars[1]];var H=r.cars[[0,1,2].filter(func(k):return k not in free_cars)[0]]
	var ad=game.players[A.members[0]];var ap=game.players[A.members[1]];var bd=game.players[B.members[0]];var bp=game.players[B.members[1]]
	for pair in [[A,ad,ap],[B,bd,bp]]:
		pair[1].position=r.spawn_for(pair[1].pid);r.board(pair[1],pair[0]);pair[2].position=r.spawn_for(pair[2].pid);r.board(pair[2],pair[0])
	for pid in H.members:
		var q=game.players[pid];q.position=r.spawn_for(pid);r.board(q,H)
	r.stage="race";r.stage_at=game.elapsed-10;game.time_left=game.duration
	# ---- boxes
	check(it.boxes.size()==it.row_ds.size()*4 and it.row_ds.size()>=9 and it.boxes.all(func(b):return b.p.y>-20),"item boxes: V111 four a row in random lanes",it.boxes.size())
	var b0=it.boxes[0]
	park(A,float(it.row_ds[0])-30.0,r.lane_x(int(b0.lane)));park(B,200.0,9.0);park(H,150.0,0.0);r.traps.haz.clear()
	A.yaw=r.yaw_of(r.heading(A.i));ad.wish=Vector2(0,-1);ad.last_input=1e9
	var got=""
	for f in 120:
		await physics_frame;ad.wish=Vector2(0,-1);ad.last_input=1e9
		if it.held.has(ap.pid):got=it.kind_of(ap.pid);break
	ad.wish=Vector2.ZERO
	var taken=it.boxes.slice(0,4).filter(func(b):return float(b.back)>0)
	check(got!="" and taken.size()==1,"driving through a box gives the passenger an item, the box goes",got)
	await wait(it.BOX_RESPAWN+.3)
	check(taken.size()==1 and float(taken[0].back)==0.0,"the box is back after 6 s")
	var counts={};var n=8000
	for k in n:
		it.give(A);counts[it.kind_of(ap.pid)]=int(counts.get(it.kind_of(ap.pid),0))+1
	var shares=counts.keys().map(func(k):return float(counts[k])/n)
	check(counts.size()==8 and shares.all(func(s):return absf(s-.125)<.02),"the 8 items are equally likely; one held, a new one replaces it",str(counts))
	var solo=r.cars[0];var saved_pass=B.passenger;B.passenger=0;it.held.erase(saved_pass);it.give(B)
	check(not it.held.has(saved_pass) and it.held.size()>0,"no passenger, no item");B.passenger=saved_pass
	# ---- standing to use; the pistol
	park(A,300.0,-4.0);park(B,330.0,-4.0);park(H,150.0,8.0)
	await wait(.3)
	hold(ap,"pistol");A.standing=false;await physics_frame
	fire(ap,B.pos+Vector3.UP*2.0)
	check(it.held.has(ap.pid) and B.dur==20,"sitting, the passenger can't use items")
	A.standing=true;await wait(.2)
	fire(ap,B.pos+Vector3.UP*2.2);await physics_frame
	check(B.dur==19,"pistol: a body hit costs 1","dur %d"%B.dur)
	await wait(.35);fire(ap,r.wheel_point(B,0));await physics_frame
	check(B.dur==17,"pistol: a wheel hit costs 2","dur %d"%B.dur)
	for k in 8:await wait(.32);fire(ap,Vector3(0,400,0))
	check(not it.held.has(ap.pid),"10 shots and it's gone (the count isn't shown)",game.party.rally.state_label(ap))
	# ---- iced tea
	park(A,110.0,0.0);park(B,400.0,9.0);await wait(.3)   # the start straight
	B.dur=20;hold(ap,"tea");fire(ap,A.pos+Vector3(0,0,-20))
	check(float(A.nitro)>game.elapsed+7.5,"iced tea: 8 s of nitro")
	ad.wish=Vector2(0,-1);ad.sprint=true;var g0=A.boost
	var peak=0.0
	for f in 75:   # (about 2.5 s of game time: still on the start straight)
		await physics_frame;ad.wish=Vector2(0,-1);ad.sprint=true;ad.last_input=1e9;peak=maxf(peak,A.speed)
	A.speed=peak
	check(A.speed>r.BOOST_SPEED+6 and absf(A.boost-g0)<.01,"nitro: boost doubled, the gauge doesn't drain","speed %.1f gauge %.2f -> %.2f boosting %s nitro %.1f alt %d lateral %.1f flat %d sprint %s driver %d ad %d"%[A.speed,g0,A.boost,A.boosting,float(A.nitro)-game.elapsed,A.ai,r.lateral(A),A.flat,ad.sprint,A.driver,ad.pid])
	ad.wish=Vector2.ZERO;ad.sprint=false;A.nitro=0.0
	# ---- basketball / rock: -1, boost blocked
	for k in ["basketball","rock"]:
		park(A,300.0,-4.0);park(B,322.0,-4.0);await wait(.3)
		hold(ap,k);fire(ap,B.pos+Vector3.UP*1.2);var j0=it.jolts
		bd.wish=Vector2(0,-1);bd.sprint=true;var blocked=false
		for f in 90:
			await physics_frame;bd.wish=Vector2(0,-1);bd.sprint=true;bd.last_input=1e9
			if float(B.block)>game.elapsed and not B.boosting:blocked=true
			if B.dur<20 and float(B.block)<game.elapsed-.1:break
		check(B.dur==19 and blocked and it.jolts>j0,"%s: -1, no boost for half a second, the car's view shakes"%k,"dur %d"%B.dur)
		bd.wish=Vector2.ZERO;bd.sprint=false
	# ---- dagger
	park(A,300.0,-4.0);park(B,322.0,-4.0);await wait(.3)
	var rear=2 if (A.node.global_transform.affine_inverse()*r.wheel_point(B,2)).x<0 else 3   # the rear wheel on our side
	hold(ap,"dagger");fire(ap,r.wheel_point(B,rear)+Vector3.UP*.3);await wait(1.0)
	var wheel_hit=it.hits_log.size()>0 and it.hits_log[-1][0]=="dagger"
	check(wheel_hit and it.hits_log[-1][2]=="wheel" and B.dur==10 and B.flat>=0,"dagger in a wheel: it bursts (-10, flat)",str(it.hits_log[-1] if wheel_hit else "no hit")+" dur %d"%B.dur)
	park(B,322.0,-4.0);hold(ap,"dagger");fire(ap,B.pos+Vector3.UP*3.0);await wait(1.0)
	check(B.dur==19 and it.hits_log[-1][2]=="body","dagger in the body: -1","dur %d"%B.dur)
	# ---- rocket
	park(A,300.0,-4.0);park(B,330.0,-4.0);park(H,330.0,6.0);await wait(.3)
	var far_car=H;far_car.pos+=Vector3.ZERO
	park(H,360.0,6.0)
	hold(ap,"bazooka");fire(ap,B.pos+Vector3.UP*1.5);await wait(1.2)
	check(B.dur==0 and H.dur==20,"rocket: the car in the blast is wrecked (durability 0), one outside it isn't","B %d, H %d"%[B.dur,H.dur])
	# ---- C4: thrown, then in hand
	park(A,300.0,-4.0);park(B,322.0,-4.0);park(H,150.0,0.0);await wait(.3)
	hold(ap,"c4");fire(ap,B.pos);var armed=game.elapsed
	check(it.c4_left(ap.pid)>4.5,"C4: the first click arms it (5 s)")
	await wait(.5);fire(ap,B.pos+Vector3.UP*.5)
	check(not it.held.has(ap.pid) and it.proj.size()==1,"the second click throws it")
	await wait(3.0)
	check(B.dur==20 and A.dur==20,"nothing goes off before its 5 s")
	await wait(2.0)
	check(B.dur==0,"5 s after arming it blows: the car beside it wrecked","B %d A %d"%[B.dur,A.dur])
	park(A,300.0,-4.0);park(B,360.0,-4.0);await wait(.3)
	hold(ap,"c4");fire(ap,B.pos)
	await wait(5.4)
	check(A.dur==0 and B.dur==20,"a C4 held too long goes off in your own car")
	# ---- flashbang
	park(A,300.0,-4.0);park(B,322.0,-4.0);park(H,345.0,8.0);await wait(.3)
	B.speed=20.0;hold(ap,"flash");fire(ap,B.pos+Vector3.UP*.6);var stunned=false;var t_hit=0.0
	for f in 120:
		await physics_frame
		if float(B.stun)>game.elapsed:stunned=true;t_hit=game.elapsed;break
	bd.wish=Vector2(0,-1);var crawled=B.pos
	for f in 60:
		await physics_frame;bd.wish=Vector2(0,-1);bd.last_input=1e9
	bp.action_cd=0;var could=r.can_use_skill(bp)
	check(stunned and B.pos.distance_to(crawled)<.5 and B.dur==20 and not could and float(H.stun)<game.elapsed,"flashbang: the car in it stops dead 2.5 s, nobody in it can act, no damage; a car outside is fine")
	await wait(2.2);bd.wish=Vector2.ZERO
	check(float(B.stun)<game.elapsed,"after 2.5 s it can move again")
	# ---- your own car can be hit
	park(A,300.0,-4.0);park(B,150.0,6.0);await wait(.3)
	hold(ap,"bazooka");fire(ap,A.pos+r.forward(A.yaw)*9.0)   # into the road just ahead: the blast reaches your own car
	await wait(1.0)
	check(A.dur==0,"items work on your own car too (your own rocket into the road beside you)","dur %d"%A.dur)
	# ---- the 耄耋 barrier
	ap.set_character("maodie");park(A,300.0,-3.0);park(B,300.0,4.6);park(H,150.0,8.0);await wait(.3)
	A.standing=true;await wait(.2)
	var side0=B.pos;game._action(ap.pid,"laugh",0,0);var cast_at=game.elapsed
	check(it.barrier_on(r.cars.find(A)),"耄耋 Q out of the sunroof: the barrier goes up")
	await wait(.6)
	var across=absf((A.node.global_transform.affine_inverse()*B.pos).x)
	check(B.pos.distance_to(side0)>2.0 and across>8.5,"an enemy car alongside is shoved out of the ring when it goes up","moved %.1f, %.1f across"%[B.pos.distance_to(side0),across])
	# an enemy driving into it is held off
	park(B,270.0,-3.0);bd.wish=Vector2(0,-1)
	var closest=99.0
	for f in 120:
		await physics_frame;bd.wish=Vector2(0,-1);bd.last_input=1e9
		closest=minf(closest,B.pos.distance_to(A.pos))
	bd.wish=Vector2.ZERO
	check(closest>7.0,"an enemy car driving at it meets resistance and doesn't touch it","closest %.1f"%closest)
	# enemy items stop at it; a rocket bursts there and the barrier car is untouched
	it.barrier.clear();it.barrier_cd.clear();game._action(ap.pid,"laugh",0,0);cast_at=game.elapsed   # up again for the item checks
	park(B,330.0,-3.0);B.standing=true;await wait(.3)
	hold(bp,"rock");fire(bp,A.pos+Vector3.UP*1.5);await wait(1.2)
	check(A.dur==20,"an enemy rock is stopped by the barrier","dur %d log %s barrier %s left %.1f B team %d A team %d"%[A.dur,str(it.hits_log.slice(-2)),str(it.barrier),float(it.barrier.get(r.cars.find(A),0))-game.elapsed,B.team,A.team])
	hold(bp,"bazooka");fire(bp,A.pos+Vector3.UP*1.5);await wait(1.2)
	check(A.dur==20,"an enemy rocket bursts on it, the barrier car is shielded","dur %d"%A.dur)
	game._action(ap.pid,"laugh",0,0)
	while game.elapsed<cast_at+4.8:await physics_frame
	var still=it.barrier_on(r.cars.find(A));print("ITEMS109 DEBUG barrier ",it.barrier," now ",game.elapsed," cast ",cast_at)
	await wait(.5)
	var expect=20.0-(game.elapsed-cast_at)
	check(still and not it.barrier_on(r.cars.find(A)) and absf(it.barrier_wait(r.cars.find(A))-expect)<.2,"it lasts 5 s; the 15 s cooldown starts when it ends","wait %.1f (expected %.1f)"%[it.barrier_wait(r.cars.find(A)),expect])
	game._action(ap.pid,"laugh",0,0)
	check(not it.barrier_on(r.cars.find(A)),"no barrier again during the cooldown")
	A.standing=false;await wait(.2);it.barrier_cd.clear()
	game._action(ap.pid,"laugh",0,0)
	check(not it.barrier_on(r.cars.find(A)),"sitting, no barrier")
	# ---- snapshot
	var s=r.state()
	check(s.has("ri_held") and s.has("ri_proj") and s.has("ri_boxes") and s.rally[0].size()==31,"items and car effects are in the snapshot")
	# ---- bots use items in a race
	for p in game.players.values():
		if p.pid!=1:p.bot=true;p.last_input=0
	for car in r.cars:park(car,700.0+r.cars.find(car)*25.0,[-6.0,0.0,6.0][r.cars.find(car)])
	it.hits_log.clear();var uses0=0
	for car in r.cars:
		if car.passenger!=0 and car.passenger!=1:hold(game.players[car.passenger],"rock")
	await wait(20.0)
	check(it.hits_log.size()>0 or it.proj.size()>0,"bot passengers stand up and use their items",str(it.hits_log))
	var fails=results.filter(func(x):return not x.ok)
	print("RALLY_ITEMS_V109 %d checks, %d failures"%[results.size(),fails.size()])
	Engine.time_scale=1.0
	game.leave_game();quit(1 if fails.size()>0 else 0)
