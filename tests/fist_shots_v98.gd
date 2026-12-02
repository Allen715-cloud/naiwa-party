extends SceneTree
## V98: the 奶蛙's first-person fist (its own hand, fingers bent in the shader) - empty, through a punch, and round
## every gripped item at rest and mid-use; prints how far the fist's tube is off the item's grip axis (degrees).
## Run windowed. Args: [-- <roll_gain>] -> captures/v98/*.png
var game
var tag=""
func _initialize():run.call_deferred()
func frames(n):
	for i in n:await process_frame
func shot(name):
	await frames(2);await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://captures/v98/%s%s.png"%[name,tag])
func report(me,k):
	var fb=me.feedback;var sgn=fb.tube_sign;var hold=fb.hold_targets("dk_"+k) if k!="" else {}
	var bb:Basis=fb.skeleton.get_bone_global_pose(fb.bones["HandR"]).basis.orthonormalized()
	if hold.has("attach"):
		var g:Vector3=hold.attach.g*sgn;var gp=(g-bb.y*g.dot(bb.y)).normalized()
		print("FIST_AXIS %s off %.1f deg (fingers vs grip %.1f) roll %.1f curl %.2f"%[k,rad_to_deg(bb.z.angle_to(gp)),rad_to_deg(bb.y.angle_to(g)),fb.hold_roll,fb.curl])
func run():
	var a=OS.get_cmdline_user_args()
	root.size=Vector2i(1280,800);DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://captures/v98"))
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28698;game.step_volume=0;game.selected_character="naifrog"
	await frames(3);game.apply_graphics(2);game.host_game(2);await frames(3)
	for p in game.players.values():p.bot=false
	var me=game.local_player();me.set_character("naifrog");game.third_person=false
	if a.size()>0:me.feedback.tube_sign=float(a[0]);tag="_t%s"%a[0]
	game.round_modes=[9,9,9,9,9,9,9,9];game.round_maps=["小白客厅","小白客厅","小白客厅","小白客厅","小白客厅","小白客厅","小白客厅","小白客厅"];game.round_number=0
	game._next_round();await frames(2);game._begin_round();game.ui.show_phase("playing")
	var d=game.party.dark;d.lights_on=true
	var spot=Vector3(0,.08,6);var hit=game._ray(Vector3(0,6,6),Vector3(0,-3,6))
	if hit:spot=hit.position+Vector3.UP*.08
	var t0=game.elapsed
	while game.elapsed-t0<4.0:await process_frame
	for id in d.items.keys():d.items.erase(id)
	for p in game.players.values():
		if p!=me:p.position=spot+Vector3(-9,0,5);p.target_pos=p.position
	me.position=spot;me.target_pos=spot;game.camera_yaw=0;game.camera_pitch=-.1;me.yaw=0
	await frames(20);await shot("empty")
	for t in [.15,.3,.5]:
		me.attack_left=.38*(1-t);await frames(1);me.attack_left=.38*(1-t);await shot("punch_%02d"%int(t*100))
	me.attack_left=0
	for k in ["stick","hammer","guitar","dagger","pistol","tea","popsicle","betel","c4","rock","bazooka"]:
		for id in d.items.keys():d.items.erase(id)
		d.next_item+=1;d.items[d.next_item]={"k":k,"h":me.pid,"p":Vector3.ZERO,"a":int(d.AMMO.get(k,0))}
		game.camera_yaw=0;game.camera_pitch=-.1;await frames(25);report(me,k);await shot(k)
		if k in ["stick","hammer","guitar","dagger","rock"]:
			d.anim[me.pid]=[d.now()-48.0,100.0];await frames(6);report(me,k);await shot(k+"_swing");d.anim.erase(me.pid)
		elif k in ["tea","popsicle","betel"]:
			d.use_anim[me.pid]=[d.now()-.6,k];await frames(6);report(me,k);await shot(k+"_use");d.use_anim.erase(me.pid)
	print("FIST98_DONE");game.leave_game();game.free();await process_frame;quit()
