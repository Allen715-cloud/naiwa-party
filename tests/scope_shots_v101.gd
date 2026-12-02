extends SceneTree
## V101: the rifle's scope: hip, half way up, through the scope by day and in the dark, the shot landing on the reticle;
## and the guitar's front in first person for both characters. Run windowed. -> captures/v101/*.png
var game
var d
func _initialize():run.call_deferred()
func frames(n):
	for i in n:await process_frame
func wait(seconds:float):
	var t=game.elapsed
	while game.elapsed-t<seconds:await process_frame
func shot(name):
	await frames(2);await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://captures/v101/%s.png"%name)
func give(p,k:String):
	for id in d.items.keys():
		if int(d.items[id].h)==p.pid:d.items.erase(id)
	game.arcade.held.erase(p.pid)
	d.next_item+=1;d.items[d.next_item]={"k":k,"h":p.pid,"p":Vector3.ZERO,"a":int(d.AMMO.get(k,0))}
func run():
	root.size=Vector2i(1280,720);DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://captures/v101"))
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28702;game.step_volume=0;game.selected_character="naifrog"
	await frames(3);game.apply_graphics(2);game.host_game(2);await frames(3)
	d=game.party.dark;game.third_person=false
	for p in game.players.values():p.bot=false
	var me=game.local_player();me.set_character("naifrog")
	var foe=game.players.values().filter(func(q):return q!=me)[0];foe.set_character("maodie")
	game.round_modes=[9,9,9,9,9,9,9,9];game.round_maps=["小白客厅","小白客厅","小白客厅","小白客厅","小白客厅","小白客厅","小白客厅","小白客厅"];game.round_number=0
	game._next_round();await frames(2);game._begin_round();game.ui.show_phase("playing")
	var spot=Vector3(0,.08,6);var hit=game._ray(Vector3(0,6,6),Vector3(0,-3,6))
	if hit:spot=hit.position+Vector3.UP*.08
	await wait(3.8)
	# in the dark first, then lit
	me.position=spot;me.target_pos=spot;me.velocity=Vector3.ZERO;foe.position=spot+Vector3(0,0,-7);foe.target_pos=foe.position;foe.yaw=PI;d.hp[foe.pid]=50
	give(me,"rifle");game.camera_yaw=0;game.camera_pitch=-.03;await frames(12)
	game.aiming=true;await wait(.6);await shot("scope_dark");game.aiming=false;await wait(.4)
	d.lights_on=true;await frames(30)
	game.camera_yaw=0;game.camera_pitch=-.03;await frames(6);await shot("hip")
	game.aiming=true
	while game.aim_blend<.5:await process_frame
	await shot("half")
	while game.aim_blend<.86:await process_frame
	await shot("near")
	await wait(.5);await shot("scope");print("SCOPED ",game.scoped()," fov ",game.camera.fov," gun ",me.gun.visible," rig ",me.feedback.rig.visible)
	# ten shots through the scope and ten from the hip at a fixed aim: the spread
	game.aiming=false;await wait(.4)
	for k in ["guitar"]:
		give(me,k);await frames(14);await shot("guitar_frog")
	me.set_character("maodie");await frames(6);give(me,"guitar");await frames(14);await shot("guitar_cat")
	print("SCOPE_SHOTS_DONE");game.leave_game();game.free();await process_frame;quit()
