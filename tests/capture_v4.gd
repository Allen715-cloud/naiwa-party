extends SceneTree
var game
func _initialize():run.call_deferred()
func shot(name):
    await create_timer(.12).timeout
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png("res://captures/"+name+".png")
func run():
    game=load("res://main.tscn").instantiate(); root.add_child(game); game.port=27920; game.host_game(1)
    game.set_physics_process(false); game.set_process(false); game.phase="playing"; game.round_number=1; game.mode=1
    game.guardian.hide(); game.lamp.hide(); game.ui.show_phase("playing")
    for prop in game.redlight_props:prop.hide()
    var a=game.local_player(); var b=game.players[-1]; b.position=Vector3(0,0,23)
    a.position=Vector3(0,0,7); a.yaw=.9; a.rotation.y=.9
    game.camera.position=a.position+Vector3.UP*1.35; game.camera.rotation=Vector3(-.10,.9,0)
    a.animate(0,true,false,1,false,0); b.animate(0,false,true,1,false,0); a.feedback.sync_camera(); game.ui.refresh()
    await shot("arm_rest_v4")
    a.attack_left=.28; a.animate(0,true,false,1,false,0); a.feedback.sync_camera(); await shot("arm_contact_v4")
    a.buff_left=20; game.effect("slap",a.position+Vector3.UP,a.position+Vector3.UP+Vector3(-.7,0,-.7),a.pid)
    a.animate(0,true,false,1,false,0); a.feedback.sync_camera(); game.ui.refresh(); await shot("arm_proc_v4")
    a.buff_left=0
    a.attack_left=0; a.animate(0,true,true,1,false,0); a.position=Vector3(0,0,12); a.rotation.y=PI
    game.camera.position=Vector3(1.5,1.6,14.4); game.camera.look_at(Vector3(0,1,12)); game.ui.hud.hide()
    await shot("cat_normal_v4")
    a.buff_left=20; a.animate(0,true,true,1,false,0); game.effect("paper",a.position,a.position,a.pid)
    await shot("cat_buff_v4")
    game.effect("slap",a.position+Vector3.UP,a.position+Vector3.UP+Vector3(0,0,1),a.pid)
    a.attack_left=.28; a.animate(0,true,true,1,false,0); await shot("cat_proc_v4")
    a.buff_left=0; a.animate(0,true,true,1,false,0); a.position=Vector3(0,0,23)
    await create_timer(1.5).timeout
    game.camera.position=Vector3(-2,7,18); game.camera.look_at(Vector3(-14,1.7,10)); await shot("room_routes_v4")
    game.camera.position=Vector3(2,5,7); game.camera.look_at(Vector3(13,1.7,-7)); await shot("room_east_v4")
    print("V4_CAPTURES_OK"); game.leave_game(); game.queue_free(); await create_timer(.2).timeout; quit()
