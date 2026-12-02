extends SceneTree
## V108 车车爆: the broken-road jump at real-time physics. A bot drives one car from 400 units before the gap with a
## full gauge; logs speed, boost, height over the road and floor contact through the jump; then the same without
## boost (it should fall short). Headless. Args: -- [time scale=1]
var game
var r
func _initialize():run.call_deferred()
func run():
	var args=OS.get_cmdline_user_args()
	Engine.physics_ticks_per_second=60;Engine.time_scale=float(args[0]) if args.size()>0 else 1.0
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28738;game.host_game(3);game.ui.hide();game.step_volume=0
	r=game.party.rally
	game.round_modes=[10,1,1,1,1,1,1,1];game.round_maps=[];game.round_number=0
	game._next_round();await physics_frame;game._begin_round();await physics_frame
	var car=r.cars[[0,1].filter(func(k):return 1 not in r.cars[k].members)[0]]
	var other=r.cars[[0,1].filter(func(k):return 1 in r.cars[k].members)[0]]
	other.pos+=Vector3(0,0,30);other.node.global_position=other.pos
	var d=game.players[car.members[0]];var p2=game.players[car.members[1]]
	d.position=r.spawn_for(d.pid);r.board(d,car);p2.position=r.spawn_for(p2.pid);r.board(p2,car)
	for p in game.players.values():p.bot=p.pid!=1
	r.items.boxes.clear()   # V109: no item boxes here (an iced tea's nitro would make any car clear it)
	r.traps.haz.clear();r.traps.rock_idx=[]   # V111: no lane hazards or rocks either
	while r.stage!="race":await physics_frame
	for attempt in 2:
		var start=r.gap_from-400.0;var i=r.index_at(start);var h=r.heading(i)
		car.pos=r.line[i]+Vector3.UP*.5;car.yaw=r.yaw_of(h);car.vel=Vector3.ZERO;car.speed=0;car.i=i;car.cp=r.checkpoints.size()-4;car.boost=1.0 if attempt==0 else 0.0;car.dur=20;car.flat=-1
		car.node.global_position=car.pos;car.node.rotation.y=car.yaw
		var logged=-1.0;var t0=game.elapsed;var falls=car.falls
		while game.elapsed-t0<22.0:
			await physics_frame
			car.nitro=0.0;r.items.held.clear()
			if attempt==1:car.boost=0.0
			var to_gap=r.gap_from-car.d
			if to_gap<60 and to_gap>-60 and game.elapsed-logged>.1:
				logged=game.elapsed
				var ry=r.line[car.i].y
				print("GAP%d to_gap %6.1f speed %5.1f boost %s gauge %.2f dy %6.2f floor %s vel %s air %s"%[attempt,to_gap,car.speed,car.boosting,car.boost,car.pos.y-ry,car.node.is_on_floor(),str(car.vel.snapped(Vector3(.1,.1,.1))),car.air])
			if attempt==0 and to_gap<-30 and to_gap>-110 and Engine.get_physics_frames()%6==0:print("TRAJ d %.1f y %.2f vy %.2f hv %.2f speed %.1f floor %s n %s wish %s slides %d"%[car.d-r.gap_from,car.pos.y,car.vel.y,Vector2(car.vel.x,car.vel.z).length(),car.speed,car.node.is_on_floor(),str(car.node.get_floor_normal().snapped(Vector3(.01,.01,.01))),str(d.wish),car.node.get_slide_collision_count()])
			if to_gap<0 and to_gap>-40 and car.node.get_slide_collision_count()>0:
				var col=car.node.get_slide_collision(0)
				print("GAP%d HIT %s at %s normal %s car %s"%[attempt,col.get_collider().name,str(col.get_position().snapped(Vector3(.1,.1,.1))),str(col.get_normal().snapped(Vector3(.01,.01,.01))),str(car.pos.snapped(Vector3(.1,.1,.1)))])
			if car.falls>falls or car.d>r.gap_from+120:break
		print("GAP%d result: %s"%[attempt,"CLEARED" if car.falls==falls and car.d>r.gap_from+120 else "FELL"])
	Engine.time_scale=1.0;game.leave_game();quit()
