extends SceneTree
## V100: the 奶蛙's first-person attacks frozen at points along the swing (stick, hammer, dagger, and the rest pose),
## printing the roll and the wrist bend at each. Run windowed. Args: [-- <item> ...] -> captures/v100/<item>_<percent>.png
var game
func _initialize():run.call_deferred()
func frames(n):
	for i in n:await process_frame
func run():
	var items=OS.get_cmdline_user_args();if items.is_empty():items=["stick","hammer","dagger"]
	root.size=Vector2i(1280,720);DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://captures/v100"))
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28701;game.step_volume=0;game.selected_character="naifrog"
	await frames(3);game.apply_graphics(2);game.host_game(2);await frames(3)
	for p in game.players.values():p.bot=false
	var me=game.local_player();me.set_character("naifrog");game.third_person=false
	game.round_modes=[9,9,9,9,9,9,9,9];game.round_maps=["小白客厅","小白客厅","小白客厅","小白客厅","小白客厅","小白客厅","小白客厅","小白客厅"];game.round_number=0
	game._next_round();await frames(2);game._begin_round();game.ui.show_phase("playing")
	var d=game.party.dark;d.lights_on=true
	var spot=Vector3(0,.08,6);var hit=game._ray(Vector3(0,6,6),Vector3(0,-3,6))
	if hit:spot=hit.position+Vector3.UP*.08
	var t0=game.elapsed
	while game.elapsed-t0<4.0:await process_frame
	for p in game.players.values():
		if p!=me:p.position=Vector3(30,-20,30);p.target_pos=p.position
	game.ui.visible=false
	me.position=spot;me.target_pos=spot;me.velocity=Vector3.ZERO
	if items.has("cat"):items.erase("cat");me.set_character("maodie");await frames(6)
	var fb=me.feedback
	for k in items:
		for id in d.items.keys():d.items.erase(id)
		game.arcade.held.clear()
		d.next_item+=1;d.items[d.next_item]={"k":k,"h":me.pid,"p":Vector3.ZERO,"a":int(d.AMMO.get(k,0))}
		if k=="rollsweep":
			for id in d.items.keys():d.items.erase(id)
			d.next_item+=1;d.items[d.next_item]={"k":"hammer","h":me.pid,"p":Vector3.ZERO,"a":0}
			for r in [10,25,40,56,72,88]:
				fb.roll_test=float(r);game.camera_yaw=0;game.camera_pitch=-.1;await frames(10);await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("res://captures/v100/roll_%03d.png"%r)
			fb.roll_test=null;continue
		for t in [-1.0,.12,.22,.30,.34,.385,.48,.60,.80]:
			if t<0:d.anim.erase(me.pid)
			else:d.anim[me.pid]=[d.now()-t*1000.0,1000.0]
			game.camera_yaw=0;game.camera_pitch=-.1;await frames(14 if t<0 else 8);await RenderingServer.frame_post_draw
			var a=fb.arm_targets.get("R");var bb:Basis=fb.skeleton.get_bone_global_pose(fb.bones["ForeR"]).basis.orthonormalized();var hb:Basis=fb.skeleton.get_bone_global_pose(fb.bones["HandR"]).basis.orthonormalized()
			print("SWING %s t %.2f roll %.1f wrist_bend %.1f elbow %s wrist %s"%[k,t,fb.hold_roll,rad_to_deg(bb.y.angle_to(hb.y)),a.elbow,a.wrist])
			root.get_texture().get_image().save_png("res://captures/v100/%s_%03d.png"%[k,int(maxf(t,0)*100)])
	print("SWING_DONE");game.leave_game();game.free();await process_frame;quit()
