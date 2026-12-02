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
    await shot("res://captures/naifrog_front_v12.png",Vector3(0,1.1,15.6),Vector3(0,1,10))
    await shot("res://captures/naifrog_side_v12.png",Vector3(5.6,1.1,10),Vector3(0,1,10))
    await shot("res://captures/naifrog_back_v12.png",Vector3(3.4,1.5,5.3),Vector3(0,1.05,10))
    frog.laugh_left=12;frog.laugh_source=true;frog.laugh_version=1;game.elapsed=1;frog.animate(.2,true,true,1,false,0)
    await shot("res://captures/naifrog_laugh_v12.png",Vector3(2.7,1.55,14.4),Vector3(0,.96,10))
    await shot("res://captures/naifrog_laugh_side_v12.png",Vector3(5.6,1.1,10),Vector3(0,1.05,10))
    frog.laugh_left=0;frog.animate(.3,true,true,1,false,0)
    for stage in [0.05,0.18,0.28,0.52,0.78,1.0]:
        frog.attack_left=.38*(1-stage);frog.animate(0,true,true,1,false,0)
        await shot("res://captures/frog_punch_%02d_v12.png"%int(stage*100),Vector3(2.7,1.55,14.4),Vector3(0,1,10))
    frog.attack_left=0;frog.velocity=Vector3(2,0,0);frog.grounded=true
    for phase in [.25,.75]:
        frog.step_time=phase;frog.animate(0,true,true,1,false,0)
        await shot("res://captures/frog_walk_%02d_v12.png"%int(phase*100),Vector3(3.8,1.4,14.1),Vector3(0,1.05,10))
    game.leave_game();game.queue_free();await create_timer(.2).timeout;print("CAPTURE_V12_OK");quit()
