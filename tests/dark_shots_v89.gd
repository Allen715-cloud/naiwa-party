extends SceneTree
## V89 mode 9 looks: the countdown (lit), the dark with your own light, a lightning flash, the HUD; then every
## item in the first-person hands (at rest and mid-use) and in a bot's paw in third person (at rest and mid-use).
## Run windowed. Args: -- <map> <maodie|naifrog> [dark-only]   -> captures/v89/<map key>_<character>_*.png
var game
var d
var tag=""
func _initialize():run.call_deferred()
func frames(n):
	for i in n:await process_frame
func shot(name):
	await frames(3);await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://captures/v89/%s_%s.png"%[tag,name])
func wait(seconds:float):
	var t=game.elapsed
	while game.elapsed-t<seconds:await process_frame
func look(from:Vector3,at:Vector3):
	var p=game.local_player();p.position=from;p.target_pos=from;p.velocity=Vector3.ZERO
	var dir=at-(from+Vector3.UP*p.eye_height());game.camera_yaw=atan2(-dir.x,-dir.z);p.yaw=game.camera_yaw
	game.camera_pitch=atan2(dir.y,Vector2(dir.x,dir.z).length())
func give(p,kind:String):
	var old=d.held_id(p.pid)
	if old>=0:d.items.erase(old)
	game.arcade.held.erase(p.pid)
	if kind=="basketball":game.arcade.held[p.pid]=true;return
	d.next_item+=1;d.items[d.next_item]={"k":kind,"h":p.pid,"p":Vector3.ZERO,"a":int(d.AMMO.get(kind,0))}
func run():
	var a=OS.get_cmdline_user_args();var map=a[0] if a.size()>0 else "小白客厅";var who=a[1] if a.size()>1 else "maodie"
	tag="%s_%s"%[load("res://scripts/map_catalog.gd").FILES[load("res://scripts/map_catalog.gd").NAMES.find(map)],who]
	root.size=Vector2i(1280,800);DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://captures/v89"))
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28690;game.step_volume=0;game.selected_character=who
	await frames(3);game.apply_graphics(2);game.host_game(2);await frames(3)
	d=game.party.dark;game.third_person=false
	for p in game.players.values():p.bot=false
	game.local_player().set_character(who)
	game.round_modes=[9,9,9,9,9,9,9,9];game.round_maps=[map,map,map,map,map,map,map,map];game.round_number=0
	game._next_round();await frames(2);game._begin_round();game.ui.show_phase("playing");await frames(5)
	var me=game.local_player();var bot=game.players.values().filter(func(q):return q!=me)[0]
	look(me.position,me.position+Vector3(0,me.eye_height()*.8,-8).rotated(Vector3.UP,me.yaw))
	await wait(1.2);await shot("1_countdown")
	await wait(2.5);await wait(1.2)
	look(me.position,me.position+Vector3(0,me.eye_height()*.7,-8).rotated(Vector3.UP,me.yaw));await shot("2_dark")
	d.bolts=[game.elapsed+.02];await wait(.06);await shot("3_lightning")
	await wait(1.5)
	game.third_person=true;await shot("4_dark_third");game.third_person=false
	if a.size()>2:
		print("DARK_SHOTS_DONE");game.leave_game();game.free();await process_frame;quit();return
	# ---- items, lit (lights back on for a clear look)
	d.lights_on=true;await frames(40)   # (V96: the lights come back up for a clear look, items stay)
	var spot=Vector3(0,.08,6);var room_hit=game._ray(Vector3(0,6,6),Vector3(0,-3,6))
	if room_hit:spot=room_hit.position+Vector3.UP*.08
	for k in d.KINDS:
		give(me,k);look(spot,spot+Vector3(0,me.eye_height()*.85,-6));await frames(12);await shot("fp_%s"%k)
		if k in ["stick","guitar","hammer","dagger","rock"]:
			d.anim[me.pid]=[d.now()-48.0,100.0];await frames(4);await shot("fp_%s_swing"%k)
			d.anim.erase(me.pid)
		elif k in ["tea","popsicle","betel"]:
			d.use_anim[me.pid]=[d.now()-.6,k];await frames(4);await shot("fp_%s_use"%k);d.use_anim.erase(me.pid)
		elif k in ["pistol","bazooka","rifle"]:
			me.recoil=1.0;await frames(2);await shot("fp_%s_fire"%k)
	give(me,"stick");me.position=spot;bot.set_character(who)
	for k in d.KINDS:
		give(bot,k);var at=spot+Vector3(0,0,-3.6);bot.position=at;bot.target_pos=at;bot.yaw=-PI*.75;bot.pitch=0;bot.velocity=Vector3.ZERO
		look(spot,at+Vector3(0,bot.body_height()*.5,0));game.local_player().visible=false;await frames(10);await shot("tp_%s"%k)
		if k in ["stick","guitar","hammer","dagger","rock"]:
			d.anim[bot.pid]=[d.now()-48.0,100.0];await frames(4);await shot("tp_%s_swing"%k);d.anim.erase(bot.pid)
	print("DARK_SHOTS_DONE");game.leave_game();game.free();await process_frame;quit()
