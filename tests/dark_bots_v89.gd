extends SceneTree
## V89 mode 9 with bots only: they use what they're handed, the mode resolves (one left, everyone down, the C4, or the
## round cap) and the result is scored. Several maps, headless.
const Maps=preload("res://scripts/map_catalog.gd")
var results=[]
func _initialize():run.call_deferred()
func check(ok,label,data=""):
	results.append({"ok":ok,"label":label,"data":str(data)});print("DARKBOTS89 ",("PASS " if ok else "FAIL "),label," ",data)
func run():
	Engine.physics_ticks_per_second=60;Engine.time_scale=8.0
	for map in ["小白客厅","奶蛙游乐园","电玩城","快递分拣中心"]:
		var game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28691;game.host_game(7);game.set_process(false);game.ui.hide();game.step_volume=0
		var me=game.local_player();me.bot=true   # the host plays as a bot too
		game.round_modes=[9,9,9,9,9,9,9,9];game.round_maps=[map,map,map,map,map,map,map,map];game.round_number=0
		game._next_round();await physics_frame;game._begin_round()
		var d=game.party.dark;var t0=game.elapsed;var used={}
		while game.phase=="playing" and game.elapsed-t0<6*63.0+5:
			await physics_frame
			for id in d.items:
				if int(d.items[id].h)!=0:used[d.items[id].k]=true
		var kills=0
		for k in d.kills.values():kills+=int(k)
		var left=game._active_ids().size()
		check(game.phase=="results","%s: the mode resolves on its own"%map,"%s after %d s, %d rounds, %d left, %d eliminations, shots %d hits %d"%[game.result_reason,int(game.elapsed-t0),d.sub_round,left,kills,d.shots,d.hits])
		check(kills>0 or d.c4_end,"%s: the bots eliminate each other with what they're handed"%map,"kills %s"%str(d.kills))
		game.leave_game();game.free();await process_frame
	var fails=results.filter(func(x):return not x.ok)
	print("DARK_BOTS_V89 ",results.size()," checks, ",fails.size()," failures")
	quit()
