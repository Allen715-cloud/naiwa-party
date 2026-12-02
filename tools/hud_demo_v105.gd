extends SceneTree
## V105 (record with --write-movie, or windowed for stills -> captures/v105): HP in the player card - full, hurt, low,
## and a long nickname - then the tea drunk from low health: the gulps with no chime, the bar filling.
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
	root.get_texture().get_image().save_png("res://captures/v105/%s.png"%name)
func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://captures/v105"))
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28704;game.step_volume=.8;game.selected_character="naifrog"
	await frames(3);game.apply_graphics(2);game.host_game(2);await frames(3)
	d=game.party.dark;game.third_person=false
	for p in game.players.values():p.bot=false
	var me=game.local_player();me.set_character("naifrog")
	game.round_modes=[9,9,9,9,9,9,9,9];game.round_maps=["小白客厅","小白客厅","小白客厅","小白客厅","小白客厅","小白客厅","小白客厅","小白客厅"];game.round_number=0
	game._next_round();await frames(2);game._begin_round();game.ui.show_phase("playing")
	await wait(3.6);d.lights_on=true
	for id in d.items.keys():
		if int(d.items[id].h)==me.pid:d.items.erase(id)
	d.next_item+=1;d.items[d.next_item]={"k":"tea","h":me.pid,"p":Vector3.ZERO,"a":0}
	game.camera_pitch=-.05;await wait(.6)
	for h in [50,28,12]:
		d.hp[me.pid]=h;await frames(6);await shot("hp_%d"%h);await wait(.6)
	var name=me.nickname;me.nickname="名字特别特别特别特别长的玩家";await frames(6);await shot("long_name");await wait(.6);me.nickname=name
	d.hp[me.pid]=18;await wait(.5);d.tea_used.clear();me.action_cd=0;game._action(me.pid,"primary",me.yaw,game.camera_pitch);await wait(2.0)
	await shot("after_tea")
	print("HUD_DEMO_DONE");game.leave_game();game.free();await process_frame;quit()
