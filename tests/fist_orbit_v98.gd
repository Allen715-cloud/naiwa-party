extends SceneTree
## V98: the 奶蛙's first-person fist seen from around it (a debug camera orbiting the hand), with a red dot at the
## computed tube centre and a green stick along the tube axis. Run windowed. Args: -- <item|empty> ...
## -> captures/v98/orbit_<item>_<angle>.png
var game
func _initialize():run.call_deferred()
func frames(n):
	for i in n:await process_frame
func run():
	var args=OS.get_cmdline_user_args()
	root.size=Vector2i(900,700);DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://captures/v98"))
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28699;game.step_volume=0;game.selected_character="naifrog"
	await frames(3);game.apply_graphics(2);game.host_game(2);await frames(3)
	for p in game.players.values():p.bot=false
	var me=game.local_player();me.set_character("naifrog");game.third_person=false
	game.round_modes=[9,9,9,9,9,9,9,9];game.round_maps=["小白客厅","小白客厅","小白客厅","小白客厅","小白客厅","小白客厅","小白客厅","小白客厅"];game.round_number=0
	game._next_round();await frames(2);game._begin_round();game.ui.show_phase("playing")
	var d=game.party.dark;d.lights_on=true;game.ui.visible=false
	var t0=game.elapsed
	while game.elapsed-t0<4.0:await process_frame
	for p in game.players.values():
		if p!=me:p.position=Vector3(30,-20,30);p.target_pos=p.position
	var fb=me.feedback
	var dot=MeshInstance3D.new();var sm=SphereMesh.new();sm.radius=.012;sm.height=.024;dot.mesh=sm
	var red=StandardMaterial3D.new();red.albedo_color=Color.RED;red.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;red.no_depth_test=true;dot.material_override=red
	fb.rig.add_child(dot)
	var axis=MeshInstance3D.new();var cm=CylinderMesh.new();cm.top_radius=.003;cm.bottom_radius=.003;cm.height=.25;axis.mesh=cm
	var green=StandardMaterial3D.new();green.albedo_color=Color.GREEN;green.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;green.no_depth_test=true;axis.material_override=green
	fb.rig.add_child(axis)
	var cam=Camera3D.new();cam.fov=40;cam.near=.01;game.add_child(cam)
	for k in args:
		if k.begins_with("thumb="):
			# (tuning) thumb=x,y,z for the shader's thumb_wrap
			var v=k.substr(6).split(",");for pair in fb.arm_mats:pair[1].set_shader_parameter("thumb_wrap",Vector3(float(v[0]),float(v[1]),float(v[2])))
			continue
		for id in d.items.keys():d.items.erase(id)
		if k!="empty":d.next_item+=1;d.items[d.next_item]={"k":k,"h":me.pid,"p":Vector3.ZERO,"a":int(d.AMMO.get(k,0))}
		game.camera_yaw=0;game.camera_pitch=-.1;await frames(20)
		for ang in [0,60,120,180,240,300]:
			var hb:Transform3D=fb.skeleton.get_bone_global_pose(fb.bones["HandR"])
			var c=hb*fb.grip_centre(float(fb.GRIP.get(k,[Vector3.ZERO,0.0])[1]))
			var zt=hb.basis.z.normalized()*fb.tube_sign
			dot.position=c;axis.transform=Transform3D(Basis(Quaternion(Vector3.UP,zt)),c)
			var world_c=fb.rig.global_transform*c
			var off=Vector3(sin(deg_to_rad(ang)),.35,cos(deg_to_rad(ang))).normalized()*.55
			cam.global_position=world_c+off;cam.look_at(world_c,Vector3.UP);cam.current=true
			await frames(3);await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://captures/v98/orbit_%s_%03d.png"%[k,ang])
		cam.current=false
	print("ORBIT_DONE");game.leave_game();game.free();await process_frame;quit()
