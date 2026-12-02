extends SceneTree
## V99: third-person holds up close: for each character and item, a debug camera near the hand, a red dot on the palm
## point the item's grip point sits on. Prints the gap between that grip point and the palm. Run windowed.
## -> captures/v99/tp_<character>_<item>.png
var game
const ITEMS=["stick","hammer","guitar","dagger","pistol","tea","popsicle","betel","c4","rock"]
func _initialize():run.call_deferred()
func frames(n):
	for i in n:await process_frame
func run():
	root.size=Vector2i(1280,720);DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://captures/v99"))
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28700;game.step_volume=0
	await frames(3);game.apply_graphics(2);game.host_game(2);await frames(3)
	for p in game.players.values():p.bot=false
	var me=game.local_player()
	game.round_modes=[9,9,9,9,9,9,9,9];game.round_maps=["小白客厅","小白客厅","小白客厅","小白客厅","小白客厅","小白客厅","小白客厅","小白客厅"];game.round_number=0
	game._next_round();await frames(2);game._begin_round();game.ui.show_phase("playing")
	var d=game.party.dark;d.lights_on=true;game.ui.visible=false
	var t0=game.elapsed
	while game.elapsed-t0<4.0:await process_frame
	var b=game.players.values().filter(func(q):return q!=me)[0]
	for p in game.players.values():
		if p!=b:p.position=Vector3(30,-20,30);p.target_pos=p.position
	var spot=Vector3(0,.08,6);var hit=game._ray(Vector3(0,6,6),Vector3(0,-3,6))
	if hit:spot=hit.position+Vector3.UP*.08
	var dot=MeshInstance3D.new();var sm=SphereMesh.new();sm.radius=.016;sm.height=.032;dot.mesh=sm
	var red=StandardMaterial3D.new();red.albedo_color=Color.RED;red.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;red.no_depth_test=true;dot.material_override=red
	root.add_child(dot)
	var cam=Camera3D.new();cam.fov=38;cam.near=.02;root.add_child(cam)
	for who in ["maodie","naifrog"]:
		b.set_character(who);await frames(4)
		for k in ITEMS:
			for id in d.items.keys():d.items.erase(id)
			game.arcade.held.clear()
			d.next_item+=1;d.items[d.next_item]={"k":k,"h":b.pid,"p":Vector3.ZERO,"a":int(d.AMMO.get(k,0))}
			b.position=spot;b.target_pos=spot;b.velocity=Vector3.ZERO;b.yaw=0;b.pitch=0;await frames(8)
			var lp=b.laugh_pose;var sk:Skeleton3D=lp.skeleton
			var hand:Transform3D=sk.get_bone_global_pose(lp.bones["HandL"])
			var palm:Vector3=sk.global_transform*(hand.origin+hand.basis.orthonormalized()*d.palm_of(b))
			var n:Node3D=d.held_node(b,k);var grip:Vector3=Vector3.ZERO if k=="c4" else preload("res://scripts/cat_feedback.gd").GRIP.get(k,[Vector3.ZERO,0.0])[0]   # (the flat C4 sits by its middle)
			print("TP_PALM %s %s gap %.4f"%[who,k,(n.global_transform*grip).distance_to(palm)])
			dot.global_position=palm
			var sb:Basis=sk.global_transform.basis.orthonormalized()   # skeleton space: +z forward, -x the hand's side
			cam.global_position=palm+(sb.z*1.0+sb.x*-.75+Vector3.UP*.45).normalized()*1.6;cam.look_at(palm,Vector3.UP);cam.current=true
			await frames(3);await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://captures/v99/tp_%s_%s.png"%[who,k])
	print("TP_PALM_DONE");game.leave_game();game.free();await process_frame;quit()
