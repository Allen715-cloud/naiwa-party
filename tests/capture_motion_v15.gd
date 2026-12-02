extends SceneTree
var game
func _initialize():run.call_deferred()
func shot(path):
    for i in 3:await process_frame
    RenderingServer.force_draw();root.get_texture().get_image().save_png(path)
func run():
    game=load("res://main.tscn").instantiate();root.add_child(game);game.port=27967;game.selected_character="naifrog";game.host_game(1)
    game.set_process(false);game.set_physics_process(false);game.phase="playing";game.mode=1;game.ui.show_phase("playing");game.ui.hud.hide();game.ui.skill_overlay.hide()
    game.guardian.hide();game.lamp.hide()
    for prop in game.redlight_props:prop.hide()
    var frog=game.local_player();var cat=game.players[-1]
    frog.position=Vector3(0,.02,10);frog.yaw=PI;frog.rotation.y=PI;cat.position=Vector3(7,.02,10);cat.hide()
    frog.laugh_left=12;frog.laugh_source=true;frog.laugh_version=1;game.camera.fov=42
    DirAccess.make_dir_recursive_absolute("res://captures/laugh_frames_v15")
    for i in (0 if "--effects-only" in OS.get_cmdline_user_args() else 120):
        game.elapsed=i/20.0;frog.laugh_left=12.5-game.elapsed;frog.animate(.05,true,true,1,false,0)
        var angle=lerpf(-.45,1.15,float(i)/119)
        game.camera.position=frog.position+Vector3(sin(angle)*5.6,1.5,cos(angle)*5.6);game.camera.look_at(frog.position+Vector3.UP*1.03)
        await shot("res://captures/laugh_frames_v15/%04d.png"%i)
    frog.laugh_left=0;frog.animate(.3,true,true,1,false,0)
    game.vfx.set_process(false);game.vfx.clear_all();cat.show();cat.set_character("maodie");cat.position=Vector3(-2,.02,10);frog.position=Vector3(2,.02,10)
    game.camera.position=Vector3(6,3.3,17);game.camera.look_at(Vector3(0,.6,10));game.camera.fov=52
    for p in [cat,frog]:
        p.animate(.3,false,true,1,false,0);p.death_origin=p.position;p.death_version+=1;game.vfx.death(p,"bomb");p.hide()
    for i in 15:game.vfx._process(1./60)
    await shot("res://captures/death_burst_v15.png")
    for i in 165:game.vfx._process(1./60)
    await shot("res://captures/death_scattered_v15.png")
    for i in 600:game.vfx._process(1./60)
    await shot("res://captures/death_remains_v15.png")
    print("CAPTURE_MOTION_V15_OK residues=",game.vfx.residue.size())
    game.leave_game();game.free();await create_timer(.4).timeout;quit()
