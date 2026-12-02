extends SceneTree
var game
func _initialize():run.call_deferred()
func shot(path,pos,target):
    game.camera.position=pos;game.camera.look_at(target)
    for i in 16:await process_frame
    await RenderingServer.frame_post_draw;root.get_texture().get_image().save_png(path)
func run():
    game=load("res://main.tscn").instantiate();root.add_child(game);game.port=27950;game.selected_character="naifrog";game.host_game(1)
    game.set_process(false);game.set_physics_process(false);game.phase="playing";game.mode=1;game.round_number=1;game.ui.show_phase("playing");game.ui.hud.hide();game.ui.skill_overlay.hide()
    game.guardian.hide();game.lamp.hide()
    for p in game.redlight_props:p.hide()
    var frog=game.local_player();var cat=game.players[-1];cat.position=Vector3(7,0,10);frog.position=Vector3(0,0,10);frog.yaw=PI;frog.rotation.y=PI
    frog.animate(0,true,true,1,false,0);cat.animate(0,false,true,1,false,0)
    game.camera.fov=42
    await shot("res://assets/covers/naifrog.png",Vector3(2.7,1.55,14.4),Vector3(0,.96,10))
    await shot("res://captures/naifrog_front_v10.png",Vector3(0,1.1,15.6),Vector3(0,1,10))
    await shot("res://captures/naifrog_side_v10.png",Vector3(5.6,1.1,10),Vector3(0,1,10))
    frog.laugh_left=12;frog.laugh_source=true;frog.laugh_version=1;game.elapsed=1;frog.animate(0,true,true,1,false,0)
    await shot("res://captures/naifrog_laugh_v10.png",Vector3(2.7,1.55,14.4),Vector3(0,.96,10))
    frog.laugh_left=0;frog.animate(0,true,true,1,false,0);game.load_map(game.PARK_NAME)
    game.camera.fov=68
    await shot("res://assets/covers/park_bomb.png",Vector3(19,18,25),Vector3(0,2,-3))
    await shot("res://assets/covers/park_rifle.png",Vector3(-17,8,8),Vector3(9,3,-12))
    await shot("res://captures/park_bridge_v10.png",Vector3(0,3,22),Vector3(-8,3,-4))
    game.guardian.show();game.guardian.rotation.y=0;game.lamp.show()
    for p in game.redlight_props:p.show()
    await shot("res://assets/covers/park_redlight.png",Vector3(0,3,10),Vector3(0,3,-23))
    game.ui.menu.show();game.ui.refresh_character();await shot("res://captures/menu_v10.png",Vector3(17,14,23),Vector3(0,1,-3))
    game.leave_game();game.queue_free();await create_timer(.2).timeout;print("CAPTURE_V10_OK");quit()
