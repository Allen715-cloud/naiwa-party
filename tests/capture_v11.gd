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
    frog.animate(.2,true,true,1,false,0);cat.animate(0,false,true,1,false,0)
    game.camera.fov=42
    await shot("res://assets/covers/naifrog.png",Vector3(2.7,1.55,14.4),Vector3(0,.96,10))
    await shot("res://captures/naifrog_front_v11.png",Vector3(0,1.1,15.6),Vector3(0,1,10))
    await shot("res://captures/naifrog_side_v11.png",Vector3(5.6,1.1,10),Vector3(0,1,10))
    frog.laugh_left=12;frog.laugh_source=true;frog.laugh_version=1;game.elapsed=1;frog.animate(.2,true,true,1,false,0)
    await shot("res://captures/naifrog_laugh_v11.png",Vector3(2.7,1.55,14.4),Vector3(0,.96,10))
    frog.laugh_left=0;frog.animate(.3,true,true,1,false,0)
    for stage in [0.05,0.18,0.28,0.52,0.78,1.0]:
        frog.attack_left=.38*(1-stage);frog.animate(0,true,true,1,false,0)
        await shot("res://captures/frog_punch_%02d_v11.png"%int(stage*100),Vector3(2.7,1.55,14.4),Vector3(0,1,10))
    frog.attack_left=0;frog.animate(.3,true,true,1,false,0);frog.position=Vector3(7,0,10);cat.position=Vector3(0,0,10);cat.yaw=PI;cat.rotation.y=PI
    cat.animate(.3,false,true,1,false,0)
    await shot("res://captures/cat_rest_v11.png",Vector3(2.7,1.55,14.4),Vector3(0,.8,10))
    for stage in [0.18,0.28,0.52,1.0]:
        cat.attack_left=.38*(1-stage);cat.animate(0,false,true,1,false,0)
        await shot("res://captures/cat_punch_%02d_v11.png"%int(stage*100),Vector3(2.7,1.55,14.4),Vector3(0,.8,10))
    cat.laugh_left=2;cat.animate(.3,false,true,1,false,0)
    await shot("res://captures/cat_laugh_v11.png",Vector3(2.7,1.55,14.4),Vector3(0,.8,10))
    cat.laugh_left=0;frog.position=Vector3(0,0,10);cat.position=Vector3(0,0,0);game.mode=2;game.third_person=false;game.aiming=true;game.camera_yaw=0;game.camera_pitch=0
    game.ui.hud.show()
    for i in 30:game._process(1./60);await process_frame
    await RenderingServer.frame_post_draw;root.get_texture().get_image().save_png("res://captures/iron_sight_v11.png")
    game.third_person=true;game.mode=1;game.aiming=false;game.aim_blend=0;frog.yaw=0;frog.rotation.y=0;game.camera_yaw=PI;game._local_input();game._process(.2)
    await RenderingServer.frame_post_draw;root.get_texture().get_image().save_png("res://captures/orbit_front_v11.png")
    game.leave_game();game.queue_free();await create_timer(.2).timeout;print("CAPTURE_V11_OK");quit()
