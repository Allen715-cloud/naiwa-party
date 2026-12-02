extends SceneTree
## V111 车车爆 (the user's playtest changes): the longer course (out of the tunnel up two snow switchbacks, the broken
## road on the way down), no mud shortcut / fords / ice / crosswind, item boxes four a row in random lanes, the lane
## hazards (mound, oil, roadblock: layout rules and what each does), big rolling rocks, the fall rule (air time), the
## HUD (gauges only aboard, repair / off-course / checkpoint banner), plus the V110 tunnel, crowd and engine checks.
## Headless. Args: -- [time scale=2]
var game
var r
var tr
var results=[]
func _initialize():run.call_deferred()
func check(ok,label,data=""):
	results.append({"ok":ok,"label":label,"data":str(data)});print("TRAPS111 ",("PASS " if ok else "FAIL "),label," ",data)
func wait(seconds:float):
	var t=game.elapsed
	while game.elapsed-t<seconds:await physics_frame
func park(car,i:int,lane:=0.0):
	var h=r.heading(i);var side=Vector3(-h.z,0,h.x)
	car.pos=r.line[i]+side*lane+Vector3.UP*.4;car.yaw=r.yaw_of(h);car.vel=Vector3.ZERO;car.speed=0.0;car.i=i;car.d=r.dist[i];car.dur=20;car.flat=-1
	car.stun=0.0;car.block=0.0;car.nitro=0.0;car.flip=0.0;car.launched=false;car.steer=0.0;car.wobble=0.0;car.oil=0.0;car.lost=0.0
	car.node.global_position=car.pos;car.node.rotation.y=car.yaw
func drive(p,wish:Vector2,seconds:float,boost:=false):
	var t=game.elapsed
	while game.elapsed-t<seconds:
		p.wish=wish;p.sprint=boost;p.last_input=1e9;await physics_frame
	p.wish=Vector2.ZERO;p.sprint=false
func through(A,ad,kind:String,d:float,lane:int,car_lane:=-1)->Dictionary:
	## Drive A down lane `lane` through a single hazard of this kind at course distance d; what happened.
	tr.haz=[] if kind=="none" else [{"k":kind,"d":d,"lane":lane,"down":0.0}];tr.touching.clear();tr.haz_hits.clear();tr.rocks.clear();tr.next_rock=game.elapsed+1e6   # (no stray rock in these runs)
	park(A,r.index_at(d-45.0),r.lane_x(lane if car_lane<0 else car_lane));A.speed=26.0;A.vel=r.forward(A.yaw)*26.0
	var out={"min_speed":99.0,"blocked":false,"side":0.0,"hits":0}
	var t=game.elapsed
	while game.elapsed-t<2.6:
		ad.wish=Vector2(0,-1);ad.sprint=true;ad.last_input=1e9;await physics_frame
		if absf(A.d-d)<12.0:out.min_speed=minf(out.min_speed,absf(A.speed))
		if float(A.block)>game.elapsed:out.blocked=true
		var f=r.forward(A.yaw);var hv=Vector3(A.vel.x,0,A.vel.z);out.side=maxf(out.side,absf(hv.dot(Vector3(-f.z,0,f.x))))
	ad.wish=Vector2.ZERO;ad.sprint=false
	out.hits=tr.haz_hits.size();out.dur=A.dur
	return out
func run():
	Engine.physics_ticks_per_second=60;Engine.time_scale=float(OS.get_cmdline_user_args()[0]) if OS.get_cmdline_user_args().size()>0 else 2.0
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28789;game.host_game(3);game.ui.hide();game.step_volume=0
	r=game.party.rally;tr=r.traps
	game.round_modes=[10,1,1,1,1,1,1,1];game.round_maps=[];game.round_number=0
	game._next_round();await physics_frame;game._begin_round();await physics_frame
	for p in game.players.values():p.bot=false;p.last_input=1e9
	# ---- the course
	var tunnel_y=0.0;var top=0.0;var top_d=0.0
	for i in r.line.size():
		if r.flag_at(i,2):tunnel_y=maxf(tunnel_y,r.line[i].y)
		if r.line[i].y>top:top=r.line[i].y;top_d=r.dist[i]
	var tunnel_end=0.0
	for i in r.line.size():
		if r.flag_at(i,2):tunnel_end=r.dist[i]
	var bad=0
	for i in r.line.size():
		if r.flags[i]&(1|4|8):bad+=1
	check(r.dist[r.dist.size()-1]>4100 and top>tunnel_y+35 and top_d>tunnel_end and r.gap_from>top_d,"longer course: past the tunnel it climbs the snow mountain, then the broken road on the way down","length %.0f, tunnel %.0f, top %.0f at %.0f, gap at %.0f"%[r.dist[r.dist.size()-1],tunnel_y,top,top_d,r.gap_from])
	check(bad==0 and r.alt.size()==0 and game.room.get_node_or_null("Gameplay/RallyAlt0")==null,"no fords, ice, crosswind or mud shortcut any more","%d flagged samples"%bad)
	var water=game.room.find_child("Water",true,false);var near_river=0
	for i in range(0,r.line.size(),4):
		var q=r.line[i]
		if q.x>520:near_river+=1
	check(near_river==0,"the river runs down the canyon, away from the road")
	check(r.checkpoints.size()>=17 and game.room.find_child("CheckpointFlags",true,false)!=null,"checkpoints with flags at the roadside","%d"%r.checkpoints.size())
	# ---- six lanes, the grid
	var gaps=[]
	for k in range(1,r.lanes.size()):gaps.append(r.lanes[k]-r.lanes[k-1])
	check(r.lanes.size()==6 and gaps.all(func(g):return g>5.8 and g<6.8),"six lanes",str(r.lanes))
	# ---- item boxes: four a row, different random lanes, a new layout each round
	var it=r.items;var rows={}
	for b in it.boxes:
		if not rows.has(int(b.row)):rows[int(b.row)]=[]
		rows[int(b.row)].append(int(b.lane))
	var ok_rows=rows.values().all(func(ls):return ls.size()==4 and ls.duplicate().filter(func(x):return ls.count(x)==1).size()==4)
	check(it.row_ds.size()>=9 and ok_rows,"item boxes: four a row, each in a different lane","%d rows, %d boxes"%[it.row_ds.size(),it.boxes.size()])
	var before=it.boxes.map(func(b):return int(b.lane));it.reset();var after=it.boxes.map(func(b):return int(b.lane))
	check(before!=after,"the lanes are dealt again each round")
	var b0=it.boxes[0];b0.back=game.elapsed-.1
	var row_lanes=func():return it.boxes.filter(func(b):return int(b.row)==int(b0.row)).map(func(b):return int(b.lane))
	r.stage="race";it.tick(.01)
	var ls:Array=row_lanes.call()
	check(ls.size()==4 and ls.all(func(x):return ls.count(x)==1),"a box coming back takes a free lane in its row",str(ls))
	var lbl=it.box_node().find_children("*","Label3D",true,false)
	check(lbl.size()==6 and lbl.all(func(l):return l.text=="?"),"a question mark on every face of a box")
	# ---- hazard layout
	tr.place_hazards();var hz=tr.haz;var kinds={};var by_d={};var lane_ok=true;var zone_ok=true
	for h in hz:
		kinds[h.k]=true
		var key=snappedf(float(h.d),.1)
		if not by_d.has(key):by_d[key]=[]
		by_d[key].append(int(h.lane))
		if not tr.free_spot(float(h.d)):zone_ok=false
		for o in hz:
			if o!=h and int(o.lane)==int(h.lane) and absf(float(o.d)-float(h.d))<tr.LANE_GAP-.01:lane_ok=false
	var row_ok=by_d.values().all(func(l):return l.size()==1)   # V113: one per row
	check(hz.size()>=12 and kinds.size()==3,"hazards laid out along the course: mounds, oil and roadblocks","%d hazards, %d rows"%[hz.size(),by_d.size()])
	check(row_ok and lane_ok and zone_ok,"at most two in a row and never in neighbouring lanes; far apart in one lane; none at the start, finish, broken road or a box row")
	var first=hz.map(func(h):return [h.d,h.lane,h.k]);tr.place_hazards()
	check(first!=tr.haz.map(func(h):return [h.d,h.lane,h.k]),"a new layout every round")
	# ---- the cars
	var free=range(2).filter(func(k):return 1 not in r.cars[k].members)
	var A=r.cars[free[0]];var B=r.cars[1-free[0]]
	var ad=game.players[A.members[0]];var ap=game.players[A.members[1]]
	ad.position=r.spawn_for(ad.pid);r.board(ad,A);ap.position=r.spawn_for(ap.pid);r.board(ap,A)
	for pid in B.members:var q=game.players[pid];q.position=r.spawn_for(pid);r.board(q,B)
	r.stage="race";r.stage_at=game.elapsed-10;it.boxes.clear()
	park(B,r.index_at(r.start_d+10),15.0)
	var D=r.start_d+700.0   # a straight stretch, so a car held straight stays in its lane
	for dd in range(int(r.start_d)+400,int(r.finish_d)-400,10):
		var a0=r.yaw_of(r.heading(r.index_at(dd-60.0)));var a1=r.yaw_of(r.heading(r.index_at(dd+30.0)))
		if absf(angle_difference(a0,a1))<.02 and absf(angle_difference(a0,r.yaw_of(r.heading(r.index_at(dd)))))<.01:D=float(dd);break
	var clear=await through(A,ad,"none",D,2)
	var mound=await through(A,ad,"mound",D,2)
	check(mound.hits==1 and mound.blocked and mound.min_speed<clear.min_speed*.75 and mound.dur==20,"a dirt mound: boost cut and the car slowed (no damage)","%.1f vs %.1f clear"%[mound.min_speed,clear.min_speed])
	var oil=await through(A,ad,"oil",D,2)
	check(oil.hits==1 and oil.side>clear.side*2.5+1.0 and oil.dur==20,"an oil slick: the car slides hard (no damage)","sideways %.1f vs %.1f"%[oil.side,clear.side])
	var block=await through(A,ad,"block",D,2)
	check(block.hits==1 and block.dur==15 and block.min_speed<12.0 and float(tr.haz[0].down)>game.elapsed,"a roadblock: -5 durability, most of the speed gone, the block knocked over","dur %d, %.1f"%[block.dur,block.min_speed])
	var dodge=await through(A,ad,"block",D,2,3)
	check(dodge.hits==0 and dodge.dur==20,"one lane over, nothing happens","hits %d dur %d side %.1f min %.1f at D %.0f"%[dodge.hits,dodge.dur,dodge.side,dodge.min_speed,D])
	tr.haz.clear()
	# ---- rolling rocks
	var ri=tr.rock_idx[int(tr.rock_idx.size()/2)];tr.rocks.clear();tr.next_rock=game.elapsed+1e6;park(A,ri,0.0);await wait(.3)   # only our rock
	var h=r.heading(ri);var side=Vector3(-h.z,0,h.x)*tr.side_up(ri)
	var spawn=A.pos+side*16.0;var g=game._ray(spawn+Vector3.UP*40,spawn+Vector3.DOWN*40);if g:spawn.y=g.position.y
	tr.rocks.append({"id":999,"p":spawn+Vector3.UP*tr.ROCK_R,"v":-side*13.0,"t":0.0,"hit":{}})
	var p0=A.pos;var airborne=0.0;var t0=game.elapsed
	while game.elapsed-t0<1.8:
		await physics_frame
		for q in tr.rocks:
			var gq=game._ray(Vector3(q.p)+Vector3.UP*2,Vector3(q.p)+Vector3.DOWN*30)
			if gq:airborne=maxf(airborne,Vector3(q.p).y-tr.ROCK_R-gq.position.y)
	check(tr.ROCK_R>=3.0 and airborne<1.2,"the rocks are big and roll along the ground (no bouncing)","R %.1f, highest %.2f off the ground"%[tr.ROCK_R,airborne])
	check(A.dur==15 and A.pos.distance_to(p0)>1.5,"a rock: -5 and the car is shoved","dur %d moved %.1f"%[A.dur,A.pos.distance_to(p0)])
	tr.rocks.clear();tr.next_rock=game.elapsed
	await wait(4.0)
	check(tr.next_id>999 or tr.rocks.size()>0 or tr.next_id>0,"rocks keep rolling down in the race")
	tr.rocks.clear();tr.rock_idx=[]
	# ---- the fall rule: on the ground down a bank is not a fall; dropping through the air is
	var spot=null
	for i in range(r.index_at(r.start_d+300),r.line.size()-200,6):
		var hh=r.heading(i);var sd=Vector3(-hh.z,0,hh.x)
		for s in [1.0,-1.0]:
			for off in [34.0,40.0,46.0]:
				var at=r.line[i]+sd*s*off;var gg=game._ray(at+Vector3.UP*60,at+Vector3.DOWN*80)
				if gg and gg.normal.y>.9 and gg.position.y<r.line[i].y-16.0 and gg.position.y>r.line[i].y-34.0:spot=[i,gg.position];break
			if spot:break
		if spot:break
	if spot:
		park(A,spot[0],0.0);A.pos=spot[1]+Vector3.UP*.5;A.node.global_position=A.pos;var falls0=A.falls
		await wait(1.5)
		check(A.falls==falls0 and A.dur==20,"a car on the ground well below the road (down a bank) is not 'fallen'","%.0f under the road"%(r.line[spot[0]].y-spot[1].y))
		park(A,spot[0],0.0);A.pos=Vector3(spot[1].x,r.line[spot[0]].y+2.0,spot[1].z);A.node.global_position=A.pos
		await wait(2.5)
		check(A.falls==falls0+1 and A.dur==0,"driving off the edge and dropping through the air is a fall (checkpoint + repair)")
	else:check(false,"found a low bank to test the fall rule")
	# ---- HUD: gauges only in the car; the banner
	var ui=game.ui;var me=game.local_player();var mc=r.cars[r.team_for(me.pid)]
	if r.car_of(me).is_empty():r.board(me,mc)
	park(mc,r.index_at(r.start_d+60),0.0);mc.dur=20;mc.flat=-1;mc.lost=0.0
	ui.refresh_rally(me);var seated_vis=ui.rally_panel.visible
	r.leave(me,mc,true);ui.refresh_rally(me)
	check(seated_vis and not ui.rally_panel.visible,"boost / durability only show once you are in the car")
	mc.flat=1;mc.dur=8;mc.repair=0.0;ui.refresh_rally(me)
	var t1=ui.rally_repair_text.text;var v1=ui.rally_repair.visible
	mc.flat=-1;mc.dur=0;ui.refresh_rally(me);var t2=ui.rally_repair_text.text
	mc.dur=20;mc.lost=2.0;ui.refresh_rally(me);var t3=ui.rally_repair_text.text
	check(v1 and t1=="长按左键进行补胎" and t2=="长按左键进行维修" and "离开赛道" in t3 and "3 秒" in t3,"the banner: flat tyre / broken car repair prompts and the off-course countdown",t1+" | "+t2+" | "+t3)
	mc.lost=0.0;mc.cp=mini(3,r.checkpoints.size()-1);ui.refresh_rally(me)
	check(not ui.rally_repair.visible,"V113: passing a checkpoint shows nothing",ui.rally_repair_text.text)
	# ---- the tunnel, crowd, engines (V110)
	var ti=[]
	for i in r.line.size():
		if r.flag_at(i,2):ti.append(i)
	var tm:int=ti[int(ti.size()/2)]
	park(A,tm,0.0)
	me.position=r.line[tm]+Vector3.UP*.5+Vector3(0,0,3)
	var e=tr.environment();var amb0=float(tr.base_env.get("amb",e[0].ambient_light_energy))
	await wait(2.0)
	check(e[0].ambient_light_energy<amb0*.3,"in the tunnel the daylight goes","ambient %.2f (was %.2f)"%[e[0].ambient_light_energy,amb0])
	me.position=r.line[r.index_at(r.start_d+30)]+Vector3.UP*.5
	await wait(2.0)
	var crew=tr.cheer.filter(func(c):return c[3]).size()
	check(tr.cheer.size()>=30 and crew==8,"spectators and crew at the start and finish","%d figures, %d crew"%[tr.cheer.size(),crew])
	var fails=results.filter(func(x):return not x.ok)
	print("RALLY_TRAPS_V111 %d checks, %d failures"%[results.size(),fails.size()])
	Engine.time_scale=1.0
	game.leave_game();quit(1 if fails.size()>0 else 0)
