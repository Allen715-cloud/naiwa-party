extends SceneTree
## V57 速递 on its own map (快递分拣中心): one truck per team behind the dock doors, team colours
## red / yellow / blue / green, a floor line from every team's pad into its truck, parcels on the loop
## conveyor and rack pallets, forklifts, the freight lift, the chutes, sync, and a real bot round.
const Rules=preload("res://scripts/rules.gd")
const Depot=preload("res://scripts/depot.gd")
var game
var p
var depot
var results=[]
func _initialize():run.call_deferred()
func check(ok,label,data=""):
	results.append({"ok":ok,"label":label,"data":str(data)});print("DEPOT ",("PASS " if ok else "FAIL "),label," ",data)
func step(n):
	for i in n:
		game.elapsed+=1.0/60;depot.motion(1.0/60);game.party.tick(1.0/60);await physics_frame
		for q in game.players.values():
			if q.alive:q.simulate(1.0/60,true)
func place(q,pos,yaw=0.0):
	q.alive=true;q.finished=false;q.position=pos+Vector3.UP*.06;q.velocity=Vector3.ZERO;q.push=Vector3.ZERO;q.wish=Vector2.ZERO;q.jump_queued=false;q.collision_layer=2;q.yaw=yaw
func clear_at(pos:Vector3,ex:Array)->bool:
	var query=PhysicsShapeQueryParameters3D.new();var shape=CapsuleShape3D.new();shape.radius=.47;shape.height=2.6;query.shape=shape
	query.transform=Transform3D(Basis.IDENTITY,pos+Vector3.UP*1.42);query.collision_mask=1;query.exclude=ex
	return game.room.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty()
func walk(q,path:PackedVector3Array,limit:int)->bool:
	var i=1
	for f in limit:
		if i>=path.size():q.wish=Vector2.ZERO;return true
		var t:Vector3=path[i];var d=Vector2(t.x-q.position.x,t.z-q.position.z)
		if d.length()<.8 and absf(t.y-q.position.y)<1.4:i+=1;continue
		q.yaw=atan2(-d.x,-d.y);q.wish=Vector2(0,-1);q.sprint=true
		await step(1)
	q.wish=Vector2.ZERO;return false
func give(q,id):
	var pk=game.party.packages[id];pk.carrier=q.pid;pk.belt=false;q.carry_kind=2 if pk.large else 1
func run():
	Engine.physics_ticks_per_second=240;Engine.time_scale=4.0
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28571;game.host_game(11);game.set_process(false);game.set_physics_process(false);game.phase="playing";game.mode=5;game.ui.hide();game.step_volume=0
	game.vfx.set_process(false);p=game.local_player()
	game.load_map("快递分拣中心");game.party.map_changed();game.party.reset();depot=game.party.depot;await physics_frame;await physics_frame
	var ids=game.players.keys()
	for i in ids.size():game.players[ids[i]].team=i%4
	check(game.Maps.FIXED.get(5)=="快递分拣中心" and Rules.MODE_NAMES[5]=="速递" and depot.active,"速递 plays only on its own map","fixed=%s"%game.Maps.FIXED)
	check(Rules.TEAM_NAMES.slice(0,4)==["红队","黄队","蓝队","绿队"] and Rules.team_name(2,0)=="红队" and Rules.team_name(2,1)=="蓝队","teams are red / yellow / blue / green; 谁是狙神 stays red vs blue")
	check(depot.docks.size()==5 and depot.forklifts.size()==3 and depot.lift!=null and depot.lift_gates.size()==2 and depot.large_spots.size()==8 and depot.belt_len>80 and depot.nav.size()>80,
		"map pieces: 5 docks, 3 forklifts, freight lift with 2 gates, 8 large-parcel spots, loop belt, nav graph",
		"docks=%d forks=%d spots=%d belt=%.1f nav=%d links=%d reach=%d"%[depot.docks.size(),depot.forklifts.size(),depot.large_spots.size(),depot.belt_len,depot.nav.size(),depot.links.size(),depot.reach.size()])
	# Doors, trucks and lines for every team count.
	var ex=[]
	for f in depot.forklifts:
		for b in f.node.find_children("*","StaticBody3D",true,false):ex.append(b.get_rid())
	var layout_ok=true;var line_blocked=[];var spawn_blocked=[];var notes=[]
	for n in [1,2,3,4]:
		depot.team_count=n;depot.layout_key="";depot.ensure_layout();await physics_frame
		var open=[]
		for k in 5:
			if depot.docks[k].open:open.append(k)
		var paint_ok=true
		for t in n:
			var truck=depot.docks[depot.team_docks[t]].truck
			for m in truck.find_children("V33_paint_red","MeshInstance3D",true,false):
				if not (m.material_override is StandardMaterial3D) or not m.material_override.albedo_color.is_equal_approx(Depot.PAINT[t]):paint_ok=false
		var doors_ok=true
		for k in 5:
			for b in depot.docks[k].door.find_children("*","StaticBody3D",true,false):
				if b.collision_layer!=(0 if open.has(k) else 1):doors_ok=false
			if depot.docks[k].truck.visible!=open.has(k):doors_ok=false
		if open!=Depot.DOCKS_FOR[n] or not paint_ok or not doors_ok:layout_ok=false
		notes.append("%d队→%s"%[n,str(open.map(func(k):return k+1))])
		for t in n:
			var path=depot.guide_path(t)
			for i in range(1,path.size()):
				var a=path[i-1];var b=path[i];var L=a.distance_to(b)
				for s in int(L/.8)+1:
					var q=a.lerp(b,minf(s*.8/maxf(L,.01),1.0))
					if not clear_at(q+Vector3.UP*.05,ex):line_blocked.append("%d队%d %s"%[n,t,str(q.snapped(Vector3.ONE*.1))]);break
			for slot in 3:
				if not clear_at(depot.spawn_point(t,slot),ex):spawn_blocked.append("%d/%d/%d"%[n,t,slot])
	check(layout_ok,"doors open symmetrically for 1-4 teams; those trucks are painted in the team colours, the rest closed",", ".join(notes))
	check(line_blocked.is_empty() and spawn_blocked.is_empty(),"every team's floor line runs unobstructed from its pad into its truck; pads are clear","blocked=%s spawn=%s"%[line_blocked.slice(0,4),spawn_blocked])
	var labels=[]
	for l in depot.visuals.find_children("*","Label3D",true,false)+game.room.find_children("*","Label3D",true,false):labels.append(l.text)
	check(not " ".join(labels).contains("快递分拣中心") and " ".join(labels).contains("红队货车"),"signs name the team trucks, never the map","%s"%[labels.slice(0,6)])
	# Carry a large parcel along each team's line into its own truck (forklifts parked out of the way).
	depot.team_count=4;game.party.team_count=4;depot.layout_key="";depot.ensure_layout();depot.build_links()
	var forks=depot.forklifts;depot.forklifts=[]
	for f in forks:f.node.position.y=-60
	var walked=[];var all_scored=true
	for t in 4:
		var before=game.party.totals.duplicate();p.team=t
		place(p,depot.spawn_point(t,0));give(p,t)
		var arrived=await walk(p,depot.guide_path(t),60*60)
		await step(4)
		var gained=[]
		for i in 4:gained.append(game.party.totals[i]-before[i])
		var expect=[0,0,0,0];expect[t]=5
		walked.append("%s %s %s"%[Rules.TEAM_NAMES[t],"到达" if arrived else "未到",gained])
		if gained!=expect or p.carry_kind!=0:all_scored=false
	check(all_scored,"carrying a large parcel along your colour's line (up the ramp) scores 5 for your team only",", ".join(walked))
	# Walking into someone else's truck scores nothing.
	var before2=game.party.totals.duplicate();p.team=1;place(p,Vector3(depot.docks[0].x,Depot.DOCK_H,-30));give(p,1)
	await walk(p,PackedVector3Array([p.position,Vector3(depot.docks[0].x,Depot.DOCK_H,-42)]),600)
	await step(20)
	check(game.party.totals==before2 and p.carry_kind==2,"walking into another team's truck scores nothing","totals=%s carry=%d"%[game.party.totals,p.carry_kind])
	game.party.drop(p.pid)
	# Large parcels come back to their spot 3 s after delivery.
	var pk=game.party.packages[0];await step(200)
	check(pk.wait==0 and pk.carrier==0 and pk.p.distance_to(depot.large_spots[0])<.1,"a delivered large parcel is back on its pallet 3 s later")
	# Belt: parcels ride it; so does a player standing on it.
	var small=game.party.packages[100];var s0=float(small.s);await step(60)
	var moved=fposmod(float(small.s)-s0,depot.belt_len)
	place(p,Vector3(-4,1.82,-0.6));await step(60)
	check(absf(moved-3.0)<.3 and p.position.x>-1.6 and absf(p.position.z+.6)<.5,"small parcels ride the loop belt at 3 u/s, and the belt carries players too","parcel %.2f u/s, player x %.1f→%.1f"%[moved,-4.0,p.position.x])
	# Picking a parcel off the belt from beside it.
	game.party.drop(p.pid);p.carry_kind=0;place(p,Vector3(-6,0,-2.75),PI);var got=-1
	for i in 60*30:
		await step(1)
		if game.party.interact(p) and game.party.carried(p.pid)>=0:got=game.party.carried(p.pid);break
	check(got>=100 and p.carry_kind==1,"standing beside the belt you can grab a passing small parcel","parcel=%d"%got)
	game.party.drop(p.pid)
	# Large parcel on a rack pallet, from the aisle.
	place(p,Vector3(-34.2,0,15.4),-PI/2);await step(2)
	var ok_large=game.party.interact(p) and game.party.carried(p.pid)>=0 and game.party.packages[game.party.carried(p.pid)].large
	check(ok_large,"large parcels can be picked off the rack pallets from the aisle")
	game.party.drop(p.pid)
	# Forklift: knocks a carrier aside and the parcel drops.
	depot.forklifts=forks
	for f in forks:f.node.position.y=0
	place(p,Vector3(0,0,-7));give(p,101);var hits0=int(depot.fork_hit.get(p.pid,0));var start=p.position
	for i in 60*16:
		await step(1)
		if int(depot.fork_hit.get(p.pid,0))>hits0:break
		p.position.x=0;p.position.z=-7
	await step(20)
	check(int(depot.fork_hit.get(p.pid,0))>hits0 and p.carry_kind==0 and p.position.distance_to(start)>1.5,"a forklift knocks a carrier aside and the parcel drops","hits=%d moved=%.1f"%[int(depot.fork_hit.get(p.pid,0)),p.position.distance_to(start)])
	# Freight lift goes up and down by itself and carries whoever stands on it; gates guard the openings.
	while depot.lift_height(game.elapsed)>0 or fposmod(game.elapsed,Depot.LIFT_CYCLE)>2.0:await step(1)
	place(p,Vector3(20.6,0,42));var top=0.0;var bottom_gate_shut=false
	for i in 60*7:
		await step(1);top=maxf(top,p.position.y)
		if depot.lift_height(game.elapsed)>=Depot.LIFT_TOP-.01:bottom_gate_shut=depot.lift_gates[0].find_children("*","StaticBody3D",true,false)[0].collision_layer==1
	var cycle_ok=true;var hs=[]
	for u in [1.0,4.5,7.5,10.5]:hs.append(snappedf(depot.lift_height(u),.1))
	await walk(p,PackedVector3Array([p.position,Vector3(28,10,42)]),300)
	check(top>9.8 and p.position.y>9.5 and p.position.x>25 and bottom_gate_shut,"the freight lift rises by itself with its rider; the floor gate shuts while it is up","rider top %.2f, then on the mezzanine at %s; heights over a cycle %s"%[top,str(p.position.snapped(Vector3.ONE*.1)),hs])
	# Chute: from the west mezzanine down to the rack aisle.
	place(p,Vector3(-30,10.0,33.4),0.0);p.wish=Vector2(0,-1);var t0=game.elapsed
	for i in 60*6:
		await step(1)
		if p.position.y<.3 and p.position.z<19.5:break
	p.wish=Vector2.ZERO
	check(p.position.y<.3 and p.position.z<19.6 and game.elapsed-t0<4.0,"the sorting chute slides you from the mezzanine down to the floor","%.1f s, at %s"%[game.elapsed-t0,str(p.position.snapped(Vector3.ONE*.1))])
	# Sync: packages (belt state included), team count and totals reach peers.
	var st=game.party.state().duplicate(true);game.party.packages={};game.party.team_count=1;game.party.apply_state(st)
	check(game.party.packages.size()==st.packages.size() and game.party.packages[100].has("belt") and depot.team_count==4,"parcels (with their belt position) and the team count reach peers","parcels=%d"%game.party.packages.size())
	# A room of bots plays a real round.
	game.free();await process_frame
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28572;game.host_game(8);game.set_process(false);game.ui.hide();game.step_volume=0
	game.phase="lobby";game.fixed_mode=5;game.start_match();game._finish_select();game.phase_time=0;depot=game.party.depot
	while game.phase!="playing":await physics_frame
	var teams=game.party.team_count;var t1=game.elapsed;var pads_ok=true
	for q in game.players.values():
		if q.position.distance_to(depot.spawn_point(q.team,0))>4.0:pads_ok=false
	while game.phase=="playing" and game.elapsed-t1<95:await physics_frame
	var totals=game.party.totals.slice(0,teams)
	check(game.map_name=="快递分拣中心" and teams==3 and pads_ok and totals.filter(func(v):return v>=4).size()==teams,"bots fetch parcels, climb to the dock and fill their own trucks","teams=%d totals=%s pads=%s"%[teams,totals,pads_ok])
	var fails=results.filter(func(x):return not x.ok)
	FileAccess.open("res://captures/maps_v35/depot.json",FileAccess.WRITE).store_string(JSON.stringify(results,"  "))
	print("DEPOT_V57 ",results.size()," checks, ",fails.size()," failures")
	game.free();await process_frame;quit()
