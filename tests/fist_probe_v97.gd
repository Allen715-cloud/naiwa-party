extends SceneTree
## V97: the 奶蛙 fist's frame relative to the view arm's hand bone while it grips the stick (at rest), to carry the
## same fist over to the empty hand. Prints FIST_M <basis> <offset in bone space>.
var game
func _initialize():run.call_deferred()
func frames(n):
	for i in n:await process_frame
func run():
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28697;game.step_volume=0;game.selected_character="naifrog"
	await frames(3);game.host_game(0);await frames(3)
	var d=game.party.dark;game.third_person=false;var me=game.local_player();me.set_character("naifrog")
	game.round_modes=[9,9,9,9,9,9,9,9];game.round_maps=["小白客厅","小白客厅","小白客厅","小白客厅","小白客厅","小白客厅","小白客厅","小白客厅"];game.round_number=0
	game._next_round();await frames(2);game._begin_round();game.ui.show_phase("playing");d.lights_on=true
	for k in ["stick","hammer","dagger"]:
		for id in d.items.keys():d.items.erase(id)
		d.next_item+=1;d.items[d.next_item]={"k":k,"h":me.pid,"p":Vector3.ZERO,"a":0}
		await frames(8)
		var fb=me.feedback;var sk:Skeleton3D=fb.skeleton
		var hb:Transform3D=sk.get_bone_global_pose(fb.bones["HandR"]);hb.basis=hb.basis.orthonormalized()
		var f:Transform3D=fb.fist.transform;f.basis=f.basis.orthonormalized()
		var rel=hb.affine_inverse()*f
		print("FIST_M ",k," ",rel.basis.x," ",rel.basis.y," ",rel.basis.z," ",rel.origin," roll ",fb.hold_roll)
	game.leave_game();game.free();await process_frame;quit()
