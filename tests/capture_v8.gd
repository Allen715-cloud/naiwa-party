extends SceneTree
var game
func _initialize():run.call_deferred()
func shot(name):
    for i in 12:await process_frame
    await RenderingServer.frame_post_draw;root.get_texture().get_image().save_png("res://captures/"+name+".png")
func run():
    game=load("res://main.tscn").instantiate();root.add_child(game);game.port=27941;game.host_game(1)
    game.set_process(false);game.set_physics_process(false);game.phase="playing";game.round_number=1;game.mode=2;game.ui.show_phase("playing")
    var p=game.local_player();p.position=Vector3(0,0,10);game.players[-1].position=Vector3(0,0,-5);game.players[-1].yaw=PI
    game.camera_yaw=0;game.camera_pitch=0
    for i in 35:game._process(1.0/60)
    await shot("hipfire_v8")
    game.toggle_aim()
    for i in 35:game._process(1.0/60)
    await shot("ironsights_v8")
    game.aiming=false;game.aim_blend=0;p.gun.hide();game.players[-1].gun.hide();game.ui.hud.hide();game.ui.skill_overlay.hide()
    game.camera.fov=76;game.camera.position=Vector3(4,7,20);game.camera.look_at(Vector3(-5,2,-4));await shot("room_v8")
    game.camera.position=Vector3(11,5,12);game.camera.look_at(Vector3(18.3,3.5,4.2));await shot("shelf_v8")
    game.camera.position=Vector3(-9,6,-2);game.camera.look_at(Vector3(-18.2,4.2,-10));await shot("west_v8")
    game.leave_game();game.queue_free();await create_timer(.2).timeout;print("CAPTURE_V8_OK");quit()
