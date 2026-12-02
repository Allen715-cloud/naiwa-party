extends SceneTree
var game
func _initialize():run.call_deferred()
func shot(path):
    for i in 8:await process_frame
    RenderingServer.force_draw();root.get_texture().get_image().save_png(path)
func run():
    game=load("res://main.tscn").instantiate();root.add_child(game);game.port=27972
    await create_timer(2).timeout;await shot("res://captures/menu_v16.png")
    game.host_game(1);game.set_process(false);game.set_physics_process(false);game.phase="playing";game.mode=2;game.round_number=1;game.ui.show_phase("playing")
    var p=game.local_player();p.position=Vector3(0,0,10);game.players[-1].position=Vector3(0,0,0);game.third_person=false;game.aiming=true;game.camera_yaw=0;game.camera_pitch=0
    for i in 30:game._process(1./60);await process_frame
    await shot("res://captures/iron_sight_v16.png")
    game.third_person=true;game.mode=1;game.aiming=false;game.aim_blend=0;game.camera_yaw=PI;game._local_input();game._process(.2)
    await shot("res://captures/orbit_front_v16.png")
    game.leave_game();game.free();await create_timer(.3).timeout;print("UI_CAPTURE_V16_OK");quit()
