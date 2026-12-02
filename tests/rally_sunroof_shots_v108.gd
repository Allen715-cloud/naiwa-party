extends SceneTree
## V108 车车爆: a passenger standing out of the sunroof (奶蛙, then 耄耋), side view, no HUD. Windowed.
## -> captures/v108/sunroof_<character>.png
var game
var r
func _initialize():run.call_deferred()
func run():
	DisplayServer.window_set_size(Vector2i(1440,900))
	for character in ["naifrog","maodie"]:
		game=load("res://main.tscn").instantiate();game.selected_character=character;root.add_child(game);game.port=28758;game.host_game(1);game.step_volume=0
		r=game.party.rally
		game.round_modes=[10,1,1,1,1,1,1,1];game.round_maps=[];game.round_number=0
		game._next_round();await physics_frame;game._begin_round();await physics_frame
		var me=game.local_player();var car=r.cars[r.team_for(me.pid)]
		var mate=game.players[car.members[0] if car.members[0]!=me.pid else car.members[1]];mate.bot=false
		r.board(mate,car);r.board(me,car);car.standing=true
		game.ui.hide();game.third_person=true   # (your own body is drawn only in third person)
		for i in 40:await physics_frame
		var cam=Camera3D.new();cam.far=1700;game.add_child(cam);cam.current=true
		var f=r.forward(car.yaw);var rt=Vector3(-f.z,0,f.x);var sp=r.seat_point(car,"standing")
		cam.global_position=sp+rt*11+f*7+Vector3.UP*2.2;cam.look_at(sp+Vector3.UP*1.0-f*1.5);cam.fov=46
		for i in 10:await process_frame
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_png("res://captures/v108/sunroof_%s.png"%character);print("SHOT ",character)
		game.leave_game();game.queue_free();await process_frame;await process_frame
	quit()
