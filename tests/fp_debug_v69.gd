extends SceneTree
## V69 debug: the first-person hands and held item seen from outside (side and top), to tune the holds.
var game
var p
func _initialize():run.call_deferred()
func shot(name):
	for i in 2:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://captures/v69/dbg_%s.png"%name)
func frames(n:=6):
	for i in n:
		game.elapsed+=1.0/60;game._process(1.0/60);game.ui.hide();await process_frame
func outside(name):
	var rig:Node3D=p.feedback.rig;var at=rig.global_transform*Vector3(.15,-.45,-.8)
	var gun_tf=p.gun.global_transform if p.gun.top_level else Transform3D()
	for view in [["side",Vector3(1.6,-.2,-.6)],["top",Vector3(.15,1.1,-.75)],["left",Vector3(-1.4,-.2,-.6)]]:
		game.camera.global_position=rig.global_transform*view[1];game.camera.look_at(at,Vector3.UP if view[0]!="top" else rig.global_basis*Vector3.FORWARD)
		if p.gun.top_level:p.gun.global_transform=gun_tf
		await shot("%s_%s"%[name,view[0]])
func run():
	DirAccess.make_dir_recursive_absolute("res://captures/v69")
	root.size=Vector2i(800,600)
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28779;game.host_game(0);game.set_process(false);game.set_physics_process(false);game.step_volume=0
	game.apply_graphics(2);p=game.local_player()
	var ch="naifrog"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--char="):ch=a.substr(7)
	p.set_character(ch)
	game.mode=5;game.load_map("小超市");game.party.map_changed();game.party.reset();game.phase="playing";game.third_person=false
	p.alive=true;p.position=Vector3(0,0,30);p.yaw=0;game.camera_yaw=0;game.camera_pitch=-.12
	game.party.packages={0:{"p":p.position,"carrier":p.pid,"large":false,"wait":0.0,"lock":0.0,"last":0}};p.carry_kind=1;await frames();await outside(ch+"_parcel")
	game.party.packages={};p.carry_kind=0;game.mode=2;p.ammo=5;await frames();await outside(ch+"_rifle")
	print("FP_DEBUG_DONE");quit()
