extends SceneTree
## V97: where the hands actually end up holding the basketball in third person (skeleton space), vs the targets.
var game
func _initialize():run.call_deferred()
func frames(n):
	for i in n:await process_frame
func run():
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28699;game.step_volume=0
	await frames(3);game.host_game(2);await frames(3)
	for p in game.players.values():p.bot=false
	var me=game.local_player()
	game.round_modes=[9,9,9,9,9,9,9,9];game.round_maps=["小白客厅","小白客厅","小白客厅","小白客厅","小白客厅","小白客厅","小白客厅","小白客厅"];game.round_number=0
	game._next_round();await frames(2);game._begin_round();game.ui.show_phase("playing")
	var d=game.party.dark;for id in d.items.keys():d.items.erase(id)
	var b=game.players.values().filter(func(q):return q!=me)[0]
	for who in ["maodie","naifrog"]:
		b.set_character(who);game.arcade.held[b.pid]=true;await frames(10)
		var lp=b.laugh_pose;var sk:Skeleton3D=lp.skeleton
		var o=d.tp_pose(b,"basketball")
		print("BALL ",who," scale ",d.sk_scale.get(b.pid)," target L ",o.L.p," R ",o.R.p)
		for side in ["L","R"]:
			var h:Transform3D=sk.get_bone_global_pose(lp.bones["Hand"+side])
			print("  palm ",side," ",h.origin+h.basis.y.normalized()*d.PALM_TP," wrist ",h.origin," shoulder ",sk.get_bone_global_pose(lp.bones["Upper"+side]).origin)
		print("  arm targets ",lp.arm_targets.get("L",{}).get("wrist")," ",lp.arm_targets.get("R",{}).get("wrist"))
		game.arcade.held.erase(b.pid)
	game.leave_game();game.free();await process_frame;quit()
