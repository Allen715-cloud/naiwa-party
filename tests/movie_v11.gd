extends SceneTree
func _initialize():run.call_deferred()
func run():
    var game=load("res://main.tscn").instantiate();root.add_child(game);game.port=27959;game.selected_character="naifrog";game.host_game(1)
    game.set_process(false);game.set_physics_process(false);game.phase="playing";game.mode=1;game.ui.show_phase("playing");game.ui.hud.hide();game.ui.skill_overlay.hide()
    game.guardian.hide();game.lamp.hide()
    for p in game.redlight_props:p.hide()
    var frog=game.local_player();var cat=game.players[-1];frog.position=Vector3(-.8,0,10);cat.position=Vector3(.8,0,10)
    for p in [frog,cat]:p.yaw=PI;p.rotation.y=PI
    game.camera.fov=42;game.camera.position=Vector3(1.9,1.55,16.5);game.camera.look_at(Vector3(0,1,10))
    DirAccess.make_dir_recursive_absolute("res://captures/motion_v11")
    for i in 144:
        var t=i/24.0;game.elapsed=t
        for p in [frog,cat]:
            p.attack_left=maxf(0,.38-fmod(t,1)) if t<2 else 0.0
            p.laugh_left=8 if t>=2 else 0.0;p.laugh_source=p==frog;p.laugh_version=1
            p.animate(1./24,p==frog,true,1,false,0);p.tag.hide()
        await process_frame;await RenderingServer.frame_post_draw
        root.get_texture().get_image().save_png("res://captures/motion_v11/frame_%04d.png"%i)
    game.leave_game();game.queue_free();await create_timer(.2).timeout;print("MOVIE_V11_OK");quit()
