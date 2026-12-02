extends SceneTree
## V57: what a 速递 player sees on the depot map: the spawn view (own pad, own line, the beacon over
## the own truck), and carrying a parcel (HUD says which door). Run windowed.
var game
var out="res://captures/maps_v35/"
func _initialize():run.call_deferred()
func wait(seconds:float):await create_timer(seconds).timeout
func shot(name:String):
	await process_frame;await process_frame;await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out+name+".png");print("DEPOT_HUD ",name)
func run():
	root.size=Vector2i(1440,900);root.content_scale_size=root.size
	game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28574;game.host_game(8);game.step_volume=0
	game.phase="lobby";game.fixed_mode=5;game.start_match();game._finish_select();game.phase_time=0
	while game.phase!="playing":await process_frame
	var p=game.local_player();await wait(.6)
	game.camera_yaw=p.yaw;game.camera_pitch=-.08
	await shot("depot_hud_start")
	# Carry a large parcel half way along the line: the HUD names the door, the beacon says "送到这里".
	var path=game.party.depot.guide_path(p.team)
	p.position=path[3]+Vector3(0,.1,1.5);var id=0
	for k in game.party.packages:
		if game.party.packages[k].large and game.party.packages[k].carrier==0:id=k;break
	game.party.packages[id].carrier=p.pid;game.party.packages[id].belt=false;p.carry_kind=2
	p.yaw=PI*.95 if path[4].x<p.position.x else PI*1.05;game.camera_yaw=atan2(-(path[4].x-p.position.x),-(path[4].z-p.position.z));game.camera_pitch=-.05
	await wait(.5);await shot("depot_hud_carry")
	game.free();await process_frame;quit()
