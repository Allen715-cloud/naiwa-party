extends SceneTree
## V108 车车爆 (mode 10): registration, the map data, teams of two (a bot partner for an odd count), boarding
## (own car only, driver first), the 20 s auto-seat and 5 s countdown, driving forward along the course, the boost
## gauge, standing up / sitting down, skills only out of the sunroof, getting out (not at speed), a cliff fall
## (back to the checkpoint, durability 0), both-player repair (6 s), a flat tyre (one player at the wheel, 3 s),
## flipping and righting, the laugh (enemies within 18 only; the driver's wheel shakes), bots driving, the finish
## (both aboard), points by rank, the snapshot. Headless.
const Maps=preload("res://scripts/map_catalog.gd")
const Rules=preload("res://scripts/rules.gd")
var game
var r
var results=[]
var controlled={}   # pid -> wish to hold every frame
func _initialize():run.call_deferred()
func check(ok,label,data=""):
	results.append({"ok":ok,"label":label,"data":str(data)});print("RALLY108 ",("PASS " if ok else "FAIL "),label," ",data)
func steer_tick():
	for pid in controlled:
		var p=game.players.get(pid)
		if p:p.wish=controlled[pid][0];p.sprint=controlled[pid][1];p.last_input=game.elapsed
func wait(seconds:float):
	var t=game.elapsed
	while game.elapsed-t<seconds:
		steer_tick();await physics_frame
func hold(p,wish:Vector2,boost:=false):controlled[p.pid]=[wish,boost]
func let_go(p):controlled.erase(p.pid);p.wish=Vector2.ZERO;p.sprint=false
func run():
	Engine.physics_ticks_per_second=60;Engine.time_scale=float(OS.get_cmdline_user_args()[0]) if OS.get_cmdline_user_args().size()>0 else 2.0   # (big steps distort car physics)
	# ---- registration
	check(Rules.MODE_NAMES.size()==11 and Rules.MODE_NAMES[10]=="车车爆" and Maps.FIXED.get(10)=="高原赛道" and Rules.BRIEFS.size()==11 and Rules.KEYS.size()==11 and Rules.DESCRIPTIONS.size()==11,"mode 10 车车爆 on its own map, with its texts")
	var rng=RandomNumberGenerator.new();var dealt=0;var games=600
	for seed in games:
		rng.seed=seed
		if 10 in Rules.schedule(rng):dealt+=1
	check(absf(float(dealt)/games-8.0/11.0)<.06,"V110: in the regular rotation (8 of the 11 modes a match)","%d of %d matches"%[dealt,games])
	check("高原赛道" not in Maps.training_maps() and Rules.TEAM_NAMES.size()==6,"V117: not in 训练营 any more (it is in real matches); six team colours")
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28708;game.host_game(4);game.ui.hide();game.step_volume=0
	r=game.party.rally
	# ---- a round: 5 players -> a bot partner is added (6 = 3 cars)
	game.round_modes=[10,1,1,1,1,1,1,1];game.round_maps=[];game.round_number=0
	game._next_round();await physics_frame
	check(r.active and r.line.size()>1000 and r.dist[r.dist.size()-1]>3000 and r.checkpoints.size()>=10 and r.grid.size()==6,"the course data is on the map","length %.0f, %d checkpoints"%[r.dist[r.dist.size()-1],r.checkpoints.size()])
	check(game.players.size()==6 and r.helpers.size()==1 and r.cars.size()==3 and r.cars.all(func(c):return c.members.size()==2),"an odd count gets a bot partner: 3 cars of two","%d players"%game.players.size())
	var models=r.cars.map(func(c):return c.model)
	check(models.size()==3 and models[0]!=models[1] and models[1]!=models[2] and models[0]!=models[2],"different car models",str(models))
	var spawn_ok=true
	for car in r.cars:
		for pid in car.members:
			var p=game.players[pid]
			if p.team!=car.team or p.position.distance_to(car.pos)>10:spawn_ok=false
	check(spawn_ok,"everyone starts by their own car, on their team")
	game._begin_round();await physics_frame
	for p in game.players.values():p.bot=false   # hold still; the test drives
	await wait(.5)
	var floor_ok=game.players.values().all(func(p):return absf(p.position.y-r.line[r.index_at(r.start_d)].y)<4)
	check(floor_ok,"nobody falls through the start area")
	# ---- boarding
	# the test drives a car without the host in it (the host's own keyboard input would override)
	var free_cars=range(3).filter(func(k):return 1 not in r.cars[k].members)
	var car=r.cars[free_cars[0]];var bc=r.cars[free_cars[1]];var other=r.cars[[0,1,2].filter(func(k):return k not in free_cars)[0]]
	var a=game.players[car.members[0]];var b=game.players[car.members[1]]
	var c=game.players[other.members[0]]
	c.position=car.pos+Vector3(0,.5,6);await physics_frame
	game._action(c.pid,"pickup",0,0)
	check(car.driver==0 and car.passenger==0,"you can't board another team's car")
	a.position=car.pos+Vector3(30,0,0);game._action(a.pid,"pickup",0,0)
	check(r.car_of(a).is_empty(),"too far away: nothing happens")
	a.position=r.spawn_for(a.pid);b.position=r.spawn_for(b.pid);await physics_frame
	game._action(a.pid,"pickup",0,0);game._action(b.pid,"pickup",0,0)
	check(car.driver==a.pid and car.passenger==b.pid,"(server E without a choice, as bots use it) first aboard drives, second rides")
	await wait(.3)
	check(a.position.distance_to(r.seat_point(car,"driver"))<.3 and a.crouching and a.collision_layer==0,"the driver sits in the driver's seat")
	game._action(a.pid,"pickup",0,0);await physics_frame
	check(car.driver==0 and r.car_of(a).is_empty() and a.collision_layer==2 and a.position.distance_to(car.pos)<7,"E gets out beside the car")
	game._action(a.pid,"pickup",0,0);await physics_frame
	check(car.driver==a.pid,"back in: the empty driver's seat")
	check(r.stage=="board" and absf(game.time_left-game.duration)<.1,"the clock waits while people board")
	check(absf(game.duration-240.0)<.1,"V112: the race lasts 4 minutes","%.0f s"%game.duration)
	await wait(r.BOARD_TIME+.5)
	var seated=game.players.values().all(func(p):return not r.car_of(p).is_empty())
	check(seated and r.stage in ["count","race"],"after 20 s everyone is put in their seat, then the countdown",r.stage)
	await wait(.5)
	hold(a,Vector2(0,-1))
	await wait(1.0)
	check(car.speed<.5,"nobody drives during the countdown","speed %.1f"%car.speed)
	await wait(r.COUNTDOWN)
	check(r.stage=="race","the race starts after 5 s")
	# ---- driving
	var d0=car.d
	await wait(3.0)
	check(car.d-d0>30 and r.lateral(car)<r.half_w+2,"W drives along the road","%.0f units, %.1f off centre"%[car.d-d0,r.lateral(car)])
	var plain=car.speed
	hold(a,Vector2(0,-1),true);var g0=car.boost
	await wait(1.6)
	check(car.boost<g0-.3 and car.speed>plain+3,"SHIFT boosts from the gauge","gauge %.2f -> %.2f, speed %.1f -> %.1f (flip %.1f dur %d floor %s launched %s lateral %.1f)"%[g0,car.boost,plain,car.speed,car.flip,car.dur,car.node.is_on_floor(),car.launched,r.lateral(car)])
	hold(a,Vector2(0,-1),false);var g1=car.boost
	await wait(2.0)
	check(car.boost>g1+.15,"the gauge refills when released","%.2f -> %.2f"%[g1,car.boost])
	game._action(b.pid,"pickup",0,0)
	check(not r.car_of(b).is_empty(),"no getting out at speed")
	# ---- passenger: stand / sit, skills only standing
	b.set_character("naifrog")
	game._action(b.pid,"laugh",0,0)
	check(b.laugh_left<=0,"a seated passenger can't use skills")
	hold(b,Vector2(0,-1));await wait(.2);let_go(b)
	check(car.standing and not b.crouching and b.position.y>r.seat_point(car,"passenger").y+.55,"W: the passenger stands up through the sunroof","standing %s crouch %s rise %.2f"%[car.standing,b.crouching,b.position.y-r.seat_point(car,"passenger").y])
	game._action(b.pid,"laugh",0,0)
	check(b.laugh_left>0,"standing, the passenger can laugh")
	game._action(a.pid,"laugh",0,0)
	check(a.laugh_left<=0 or a.character_id!="naifrog","the driver never uses skills")
	game.laughter.cancel(b)
	hold(b,Vector2(0,1));await wait(.2);let_go(b)
	check(not car.standing and b.crouching,"S: sits back down")
	# ---- the laugh in a race: enemies within 18 only; the driver's wheel shakes
	hold(a,Vector2.ZERO);await wait(2.5)
	var ed=game.players[other.members[0]];var mate=a
	for p in game.players.values():p.laugh_left=0;p.laugh_recovery=0
	b.laugh_left=5;b.laugh_source=true;b.laugh_pulse=0
	ed.position=b.position+Vector3(6,0,0);mate.laugh_left=0
	var far=game.players[bc.members[0]];far.position=b.position+Vector3(40,0,0)
	var infected_enemy=false;var infected_mate=false;var infected_far=false
	for i in 40:
		b.laugh_pulse=0;game.laughter.tick(.016)
		if ed.laugh_left>0:infected_enemy=true
		if mate.laugh_left>0 and not mate.laugh_source:infected_mate=true
		if far.laugh_left>0:infected_far=true
		ed.laugh_left=0;ed.laugh_recovery=0;far.laugh_left=0;far.laugh_recovery=0
	check(infected_enemy and not infected_mate and not infected_far,"the laugh reaches enemies within 18, never your own driver",[infected_enemy,infected_mate,infected_far])
	b.laugh_left=0;b.laugh_source=false
	a.laugh_left=2.5;a.laugh_source=false
	hold(a,Vector2(0,-1));car.boost=0.0
	await wait(.6)
	check(car.boosting and car.wobble>.5,"an infected driver: the wheel shakes, boost locked on")
	a.laugh_left=0
	# ---- falling off the cliff
	var gap:Vector2=game.room.get_node("Gameplay/RallyLine").get_meta("gap");var gi=r.index_at(gap.x+13)
	car.cp=0   # V111: the last checkpoint before the gap
	for k in r.checkpoints.size():
		if r.checkpoints[k]<gap.x:car.cp=k
	car.pos=r.line[gi]+Vector3.UP*2;car.node.global_position=car.pos;car.i=gi;car.vel=Vector3.ZERO;car.speed=0
	hold(a,Vector2.ZERO)
	await wait(2.5)
	check(car.dur==0 and r.dist[car.i]<r.dist[gi] and absf(car.pos.y-r.line[car.i].y)<4,"a fall into the gap: back at the checkpoint, durability 0","dur %d at %.0f"%[car.dur,r.dist[car.i]])
	hold(a,Vector2(0,-1));var stuck0=car.pos
	await wait(1.0)
	check(car.pos.distance_to(stuck0)<1.0,"a broken car doesn't move")
	let_go(a)
	game._action(a.pid,"pickup",0,0);game._action(b.pid,"pickup",0,0);await physics_frame
	check(r.car_of(a).is_empty() and r.car_of(b).is_empty(),"both get out")
	for p in [a,b]:
		var to=car.pos-p.position;to.y=0;p.yaw=atan2(-to.x,-to.z);p.look_yaw=p.yaw;p.look_ready=true
	game._action(a.pid,"primary",a.yaw,0)
	await wait(3.0)
	check(car.dur==0 and car.repair==0.0,"one alone can't fix a broken car")
	game._action(b.pid,"primary",b.yaw,0)
	await wait(1.0)
	for p in [a,b]:
		var to=car.pos-p.position;to.y=0;var look=Vector3(-sin(p.look_yaw),0,-cos(p.look_yaw))
		print("RALLY108 DEBUG pid %d held %s seated %s dist %.1f dot %.2f laugh %.1f carvel %s repair %.2f dur %d alive %s fin %s"%[p.pid,r.repairs.has(p.pid),not r.car_of(p).is_empty(),to.length(),look.dot(to.normalized()),p.laugh_left,str(car.vel),car.repair,car.dur,p.alive,p.finished])
	await wait(2.0)
	game._action(b.pid,"release",0,0)
	var mid=car.repair
	await wait(1.0)
	check(mid>2.5 and absf(car.repair-mid)<.01 and car.dur==0,"progress stops when one lets go, and is kept","%.1f"%mid)
	game._action(b.pid,"primary",b.yaw,0)
	await wait(3.5)
	check(car.dur==20 and car.flat<0,"held together for 6 s: repaired")
	game._action(a.pid,"release",0,0);game._action(b.pid,"release",0,0)
	# ---- flat tyre
	r.damage(car,10,2)
	check(car.dur==10 and car.flat==2,"down to half: a flat tyre")
	var wp=r.wheel_point(car,2);var side=(wp-car.pos);side.y=0
	b.position=wp+side.normalized()*1.6;var to2=wp-b.position;to2.y=0;b.yaw=atan2(-to2.x,-to2.z);b.look_yaw=b.yaw
	game._action(b.pid,"primary",b.yaw,0)
	await wait(3.3)
	check(car.dur==20 and car.flat<0,"one player at the smoking wheel, 3 s: fixed","dur %d flat %d repair %.1f b-wheel %.1f vel %.1f held %s"%[car.dur,car.flat,car.repair,b.position.distance_to(r.wheel_point(car,2)),car.vel.length(),r.repairs.has(b.pid)])
	game._action(b.pid,"release",0,0)
	game._action(a.pid,"pickup",0,0);game._action(b.pid,"pickup",0,0);await physics_frame
	check(car.driver==a.pid and car.passenger==b.pid,"both back in")
	# ---- flipping
	r.flip(car);hold(a,Vector2(0,-1))
	await wait(1.0)
	check(car.flip>0 and car.speed<.5,"on its roof the car doesn't drive")
	await wait(2.5)
	var dd=car.d
	await wait(1.5)
	check(car.flip<=0 and car.d>dd+5,"righted after 3 s and off again","flip %.1f d %.0f -> %.0f speed %.1f dur %d driver %d"%[car.flip,dd,car.d,car.speed,car.dur,car.driver])
	# ---- finishing needs both aboard
	let_go(a)
	var fi=r.index_at(r.finish_d-25)
	car.pos=r.line[fi]+Vector3.UP;car.node.global_position=car.pos;car.yaw=r.yaw_of(r.heading(fi));car.i=fi;car.speed=0;car.vel=Vector3.ZERO
	await physics_frame
	game._action(b.pid,"pickup",0,0)
	b.position=car.pos+Vector3(0,0,-60)
	hold(a,Vector2(0,-1))
	await wait(3.0)
	check(car.rank==0 and car.d>r.finish_d,"the driver alone over the line doesn't count","rank %d d %.0f finish %.0f speed %.1f passenger %d"%[car.rank,car.d,r.finish_d,car.speed,car.passenger])
	let_go(a)
	await wait(1.5)
	b.position=r.spawn_for(b.pid);b.position=car.pos+Vector3(4,0,0)
	game._action(b.pid,"pickup",0,0);await wait(.3)
	check(car.rank==1 and a.finished and b.finished,"with both aboard: first over the line, both finished","rank %d d %.0f passenger %d"%[car.rank,car.d,car.passenger])
	# ---- bots drive
	for pid in bc.members:game.players[pid].bot=true
	var bd=bc.d
	await wait(24.0)
	check(bc.d-bd>250 and not r.car_of(game.players[bc.members[0]]).is_empty(),"bots drive their car down the course","%.0f units in 24 s (rank %d)"%[bc.d-bd,r.race_rank(bc)])
	# ---- snapshot and settling
	var s=r.state()
	check(s.rally.size()==3 and s.rally[0].size()>=25,"the cars are in the snapshot")
	var scores={}
	for p in game.players.values():scores[p.pid]=p.score
	game._end_round("时间到")
	var ranks=r.ranking()
	var top=r.cars[ranks[0]];var pts=Rules.finish_points(1,3,1)
	check(top==car and game.players[a.pid].score-scores[a.pid]==pts,"points by rank: the finished car first, %d points each"%pts)
	check(r.helpers.is_empty() and game.players.size()==5,"the bot partner leaves after the round")
	var fails=results.filter(func(x):return not x.ok)
	print("RALLY_V108 %d checks, %d failures"%[results.size(),fails.size()])
	Engine.time_scale=1.0
	game.leave_game();quit(1 if fails.size()>0 else 0)
