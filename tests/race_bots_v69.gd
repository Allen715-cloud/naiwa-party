extends SceneTree
## V69 冲冲榜 bots: where each bot is on the course (route step, height) over a real round.
var game
func _initialize():run.call_deferred()
func run():
	var bots=5;var seconds=180.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--bots="):bots=int(a.substr(7))
		if a.begins_with("--seconds="):seconds=float(a.substr(10))
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28368;game.host_game(bots);game.set_process(false);game.ui.hide();game.step_volume=0
	game.phase="lobby";game.fixed_mode=4;game.start_match();game._finish_select();game.phase_time=0
	var t0=game.elapsed
	while game.phase!="playing" and game.elapsed-t0<20:await physics_frame
	var tp=game.elapsed;var next=0.0;var best={};var stuck_log={}
	while game.phase=="playing" and game.elapsed-tp<seconds:
		await physics_frame
		for q in game.players.values():
			if q.bot:best[q.pid]=maxf(float(best.get(q.pid,0.0)),q.position.y)
		if game.elapsed-tp>=next:
			next+=10.0
			var line=[]
			for q in game.players.values():
				var done=game.party.station_heights.filter(func(y):return y<=q.position.y+.3).size()
				if q.bot:line.append("%d:st%d y%.1f%s"%[q.pid,done,q.position.y,"F" if game.party.race_ranks.has(q.pid) else ("W" if q.position.y<-.1 else "")])
			print("RACE t=%3d  %s"%[int(game.elapsed-tp),"  ".join(line)])
	print("RACE_BEST ",best," finished ",game.finish_count," phase ",game.phase," reason ",game.result_reason)
	game.free();await process_frame;quit()
