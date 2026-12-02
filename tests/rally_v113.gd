extends SceneTree
## V113 车车爆 (the user's second playtest): guardrails stop cutting across the snow switchbacks; bigger, faster rocks;
## one hazard per row; an oil drum by every slick; E by your car picks a seat (1 driver / 2 passenger), holding E
## repaired (V116: the left button again); the engine is louder and the tyres squeal when the car skids. Headless. Args: -- [time scale=2]
var game
var r
var tr
var results=[]
func _initialize():run.call_deferred()
func check(ok,label,data=""):
	results.append({"ok":ok,"label":label,"data":str(data)});print("RALLY113 ",("PASS " if ok else "FAIL "),label," ",data)
func wait(seconds:float):
	var t=game.elapsed
	while game.elapsed-t<seconds:await physics_frame
func park(car,i:int,lane:=0.0):
	var h=r.heading(i);var side=Vector3(-h.z,0,h.x)
	car.pos=r.line[i]+side*lane+Vector3.UP*.4;car.yaw=r.yaw_of(h);car.vel=Vector3.ZERO;car.speed=0.0;car.i=i;car.d=r.dist[i];car.dur=20;car.flat=-1;car.repair=0.0
	car.stun=0.0;car.block=0.0;car.nitro=0.0;car.flip=0.0;car.launched=false;car.steer=0.0;car.wobble=0.0;car.oil=0.0;car.lost=0.0
	car.node.global_position=car.pos;car.node.rotation.y=car.yaw
func run():
	Engine.physics_ticks_per_second=60;Engine.time_scale=float(OS.get_cmdline_user_args()[0]) if OS.get_cmdline_user_args().size()>0 else 2.0
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28791;game.host_game(3);game.ui.hide();game.step_volume=0
	r=game.party.rally;tr=r.traps
	game.round_modes=[10,1,1,1,1,1,1,1];game.round_maps=[];game.round_number=0
	game._next_round();await physics_frame;game._begin_round();await physics_frame
	for p in game.players.values():p.bot=false;p.last_input=1e9
	r.stage="race";r.stage_at=game.elapsed-10;tr.next_rock=game.elapsed+1e6;r.items.boxes.clear()
	var me=game.local_player();var mine=r.cars[r.team_for(me.pid)]
	var mate=game.players[mine.members[1] if mine.members[0]==me.pid else mine.members[0]]
	var other=r.cars[1 if r.cars[0]==mine else 0]
	# ---- seats: E by your car opens the chooser; 1 / 2 picks
	park(mine,r.index_at(r.start_d+60.0),0.0)
	for p in [me,mate]:
		if not r.car_of(p).is_empty():r.leave(p,mine,false)
	me.position=mine.pos+Vector3(4,0,0);mate.position=mine.pos+Vector3(-4,0,0)
	r.local_e(true);r.local_e(false)
	check(r.chooser_open() and mine.driver==0 and mine.passenger==0,"E by your car with both seats free: a seat chooser, nobody seated yet")
	r.local_key(2)
	check(mine.passenger==me.pid and mine.driver==0 and not r.chooser,"2: you sit in the passenger seat (even with the driver's seat free)")
	game._action(mate.pid,"rl_seat_passenger",0,0)
	check(mine.driver==mate.pid,"asking for a taken seat puts you in the free one")
	r.leave(me,mine,false);me.position=mine.pos+Vector3(4,0,0)
	r.local_e(true);r.local_e(false)
	check(mine.driver==me.pid or mine.passenger==me.pid,"one seat free: E takes it straight away")
	r.leave(me,mine,false);r.leave(mate,mine,false);me.position=mine.pos+Vector3(4,0,0)
	r.local_e(true);r.local_e(false);r.local_key(1)
	check(mine.driver==me.pid,"1: the driver's seat")
	r.leave(me,mine,false);me.position=mine.pos+Vector3(4,0,0)
	# ---- V116: hold the LEFT button to repair (no aiming); E by a car that needs repair still just boards
	r.damage(mine,10,1);mine.vel=Vector3.ZERO;mine.speed=0.0
	var wp=r.wheel_point(mine,1);var out=(wp-mine.pos);out.y=0;me.position=wp+out.normalized()*2.0;me.look_yaw=me.yaw+PI   # facing away on purpose
	game._action(me.pid,"primary",0,0)
	await wait(1.0)
	game.ui.refresh_rally(me);var tm=game.ui.rally_repair_text.text
	await wait(2.4)
	check(mine.dur==20 and mine.flat<0,"hold the left button by the smoking wheel 3 s: tyre fixed (no aiming needed)","dur %d flat %d repair %.1f"%[mine.dur,mine.flat,mine.repair])
	check(tm.begins_with("补胎 ") and tm.ends_with("/ 3 秒"),"while repairing the banner shows the seconds",tm)
	game._action(me.pid,"release",0,0)
	check(not r.repairs.has(me.pid),"letting go of the left button stops repairing")
	r.damage(mine,20);game.ui.refresh_rally(me);var tb=game.ui.rally_repair_text.text
	check(tb=="长按左键进行维修","a broken car: 长按左键进行维修",tb)
	r.local_e(true);r.local_e(false)
	check(not r.repairs.has(me.pid) and (r.chooser_open() or not r.car_of(me).is_empty()),"E by a car that needs repair boards (it doesn't repair)")
	r.chooser=false
	if not r.car_of(me).is_empty():r.leave(me,mine,false)
	mine.dur=20;mine.flat=-1
	# ---- guardrails: drive straight at one from the switchback road
	var body=game.room.find_child("GuardrailsBody",true,false)
	var ri=-1;var rside=0.0
	for i in range(0,r.line.size(),4):
		var h=r.heading(i);var sd=Vector3(-h.z,0,h.x)
		for s in [1.0,-1.0]:
			var a=r.line[i]+Vector3.UP*1.0;var b=a+sd*s*(r.half_w+4.0)
			var hit=game._ray(a,b)
			if hit and body and hit.collider==body:ri=i;rside=s;break
		if ri>=0:break
	check(body!=null and ri>=0,"guardrails along the inner side of the switchbacks","at sample %d"%ri)
	if ri>=0:
		var B=other;var bd=game.players[B.members[0]]
		if r.car_of(bd).is_empty():r.board(bd,B)
		park(B,ri,rside*(r.half_w-6.0));var h=r.heading(ri);B.yaw=r.yaw_of(Vector3(-h.z,0,h.x)*rside);B.node.rotation.y=B.yaw
		for f in 150:
			bd.wish=Vector2(0,-1);bd.last_input=1e9;await physics_frame
		bd.wish=Vector2.ZERO
		var lat=(B.pos-r.line[ri]).dot(Vector3(-h.z,0,h.x)*rside)
		check(lat<r.half_w+1.6,"a car driven straight at the rail stays on the road","%.1f from the centre (rail at %.1f)"%[lat,r.half_w+1.6])
	# ---- rocks, hazards, oil drum
	check(tr.ROCK_R>=4.5 and tr.ROCK_ROLL.x>=20.0,"the rocks are bigger and roll faster","R %.1f, %.0f-%.0f"%[tr.ROCK_R,tr.ROCK_ROLL.x,tr.ROCK_ROLL.y])
	tr.place_hazards();var rows={}
	for hz in tr.haz:rows[snappedf(float(hz.d),.1)]=int(rows.get(snappedf(float(hz.d),.1),0))+1
	check(rows.values().all(func(n):return n==1) and tr.haz.size()>=10,"one hazard per row","%d hazards"%tr.haz.size())
	var D=r.start_d+700.0
	for dd in range(int(r.start_d)+400,int(r.finish_d)-400,10):
		var a0=r.yaw_of(r.heading(r.index_at(dd-60.0)));var a1=r.yaw_of(r.heading(r.index_at(dd+30.0)))
		if absf(angle_difference(a0,a1))<.02:D=float(dd);break
	tr.haz=[{"k":"oil","d":D,"lane":2,"down":0.0}];tr.touching.clear()
	await wait(.2)
	check(tr.haz_nodes.size()==1 and tr.haz_nodes[0].get_node_or_null("Drum")!=null,"a fallen oil drum by the slick")
	# ---- sound: louder engine, tyre squeal on the oil
	var ci=r.cars.find(mine);r.board(me,mine,"driver")
	park(mine,r.index_at(D-40.0),r.lane_x(2));mine.speed=27.0;mine.vel=r.forward(mine.yaw)*27.0
	game.phase="playing"
	var squeal=false;var max_slip=0.0
	for f in 150:
		me.wish=Vector2(0,-1);me.last_input=1e9;await physics_frame
		max_slip=maxf(max_slip,float(mine.get("slip",0.0)))
		var sk=tr.skids.get(ci)
		if is_instance_valid(sk) and sk.playing:squeal=true
	me.wish=Vector2.ZERO
	var eng=tr.engines.get(ci)
	check(is_instance_valid(eng) and eng.volume_db>=-9.5,"the engine is louder","%.1f dB"%(eng.volume_db if is_instance_valid(eng) else -99.0))
	check(squeal and max_slip>.3,"skidding on the oil, the tyres squeal","slip %.2f"%max_slip)
	park(mine,r.index_at(D+200.0),0.0)
	var quiet=true
	for f in 60:
		me.wish=Vector2(0,-1);me.last_input=1e9;await physics_frame
		if f>30 and is_instance_valid(tr.skids.get(ci)) and tr.skids[ci].playing:quiet=false
	check(quiet,"driving straight, no squeal")
	var fails=results.filter(func(x):return not x.ok)
	print("RALLY_V113 %d checks, %d failures"%[results.size(),fails.size()])
	Engine.time_scale=1.0
	game.leave_game();quit(1 if fails.size()>0 else 0)
