extends SceneTree
## V108 车车爆 bot tracer: a whole race with bots driving every car (the host rides as a passenger).
## Prints each car's progress every 15 s, falls / flips / lost resets, and finish times. Headless.
## Args: -- [players=6] [seconds=180] [time scale=1]
var game
var r
func _initialize():run.call_deferred()
func run():
	var args=OS.get_cmdline_user_args();var n=int(args[0]) if args.size()>0 else 6;var secs=float(args[1]) if args.size()>1 else 180.0
	Engine.physics_ticks_per_second=60;Engine.time_scale=float(args[2]) if args.size()>2 else 1.0   # >1 coarsens the physics step
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28718;game.host_game(n-1);game.ui.hide();game.step_volume=0
	r=game.party.rally
	game.round_modes=[10,1,1,1,1,1,1,1];game.round_maps=[];game.round_number=0
	game._next_round();await physics_frame;game._begin_round();await physics_frame
	var host=game.players[1];var hc=r.cars[r.team_for(1)]
	var mate=game.players[hc.members[0] if hc.members[0]!=1 else hc.members[1]]
	mate.position=r.spawn_for(mate.pid);r.board(mate,hc);r.board(host,hc)
	var t0=game.elapsed;var next=15.0;var start_race=-1.0;var done={}
	while game.elapsed-t0<secs+30 and game.phase=="playing":
		await physics_frame
		if r.stage=="race" and start_race<0:start_race=game.elapsed;print("RALLYBOT race starts after %.1f s"%(game.elapsed-t0))
		if start_race<0:continue
		var t=game.elapsed-start_race
		for k in r.cars.size():
			var c=r.cars[k]
			if c.falls!=int(c.get("seen_falls",0)):
				c["seen_falls"]=c.falls;print("RALLYBOT car %d FELL #%d at %.1f s, last d %.0f (%.0f%%) pos %s"%[k,c.falls,t,float(c.get("last_d",0)),clampf((float(c.get("last_d",0))-r.start_d)/(r.finish_d-r.start_d),0,1)*100,str(c.get("last_pos",Vector3.ZERO).snapped(Vector3(1,1,1)))])
			c["last_d"]=c.d;c["last_pos"]=c.pos
			if c.rank==0 and absf(c.speed)<3.0 and c.dur>0 and c.flip<=0:
				c["slow"]=float(c.get("slow",0.0))+1.0/60.0
				if c.slow>4.0:c.slow=0.0;print("RALLYBOT car %d SLOW at %.1f s, d %.0f (%.0f%%) pos %s lateral %.1f stall %.1f"%[k,t,c.d,clampf((c.d-r.start_d)/(r.finish_d-r.start_d),0,1)*100,str(c.pos.snapped(Vector3(1,1,1))),r.lateral(c),c.stall])
			else:c["slow"]=0.0
			if c.rank>0 and not done.has(k):done[k]=true;print("RALLYBOT car %d (%s) finished #%d at %.1f s"%[k,c.model,c.rank,t])
		if t>=next:
			next+=15.0
			var line=[]
			for c in r.cars:line.append("%s %.0f%%%s%s"%[c.model,clampf((c.d-r.start_d)/(r.finish_d-r.start_d),0,1)*100," dur%d"%c.dur if c.dur<20 else ""," ALT" if c.ai>=0 else ""])
			print("RALLYBOT t=%3.0f  %s"%[t,"  |  ".join(line)])
	for k in r.cars.size():
		var c=r.cars[k]
		print("RALLYBOT car %d %s rank %d progress %.0f%% falls %d flips %d lost %d"%[k,c.model,c.rank,clampf((c.d-r.start_d)/(r.finish_d-r.start_d),0,1)*100,c.falls,c.flips,c.losts])
	print("RALLYBOT phase %s reason %s (host car %d)"%[game.phase,game.result_reason,r.team_for(1)])
	for c in r.cars:
		if c.rank==0:
			var who=[]
			for pid in c.members:
				var q=game.players.get(pid)
				if q:who.append("%d %s seat %s dist %.1f held %s wish %s pos %s far_since %s now %.1f"%[pid,"bot" if q.bot else "human",r.role(q),q.position.distance_to(c.pos),str(r.repairs.has(pid)),str(q.wish),str(q.position.snapped(Vector3(.1,.1,.1))),str(q.get_meta("far_since","-")),game.elapsed])
			print("RALLYBOT STUCK %s dur %d flat %d repair %.1f vel %.1f lateral %.1f floor %s | %s"%[c.model,c.dur,c.flat,c.repair,c.vel.length(),r.lateral(c),str(c.node.is_on_floor())," / ".join(who)])
	var kinds={}
	for h in r.items.hits_log:kinds[h[0]]=int(kinds.get(h[0],0))+1
	print("RALLYBOT ITEMHITS %d %s"%[r.items.hits_log.size(),str(kinds)])
	Engine.time_scale=1.0;game.leave_game();quit()
