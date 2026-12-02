extends SceneTree
var game
func _initialize():run.call_deferred()
func shot(name: String):
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png("res://captures/"+name+".png")
func run():
    game=load("res://main.tscn").instantiate(); root.add_child(game); game.port=27916; game.host_game(1)
    game.set_physics_process(false); game.set_process(false); game.phase="playing"; game.round_number=1; game.mode=1; game.guardian.hide(); game.lamp.hide(); game.ui.show_phase("playing")
    for prop in game.redlight_props:prop.hide()
    var a=game.local_player(); var b=game.players[-1]
    b.position=Vector3(-10,0,20); a.position=Vector3(18.35,3.95,5.6); a.yaw=PI; a.rotation.y=PI
    a.animate(0,true,true,1,false,0); b.animate(0,false,true,1,false,0)
    game.camera.position=Vector3(11.7,6.2,11.3); game.camera.look_at(Vector3(18.35,3.3,4.5))
    game.ui.refresh(); await create_timer(.5).timeout; await shot("shelf_v3")
    a.position=Vector3(18.35,5.01,7.2); await physics_frame; await physics_frame
    game._action(a.pid,"pickup",0,0); game.ui.refresh(); await create_timer(.2).timeout; await shot("paper_v3")
    a.position=Vector3(0,.1,14); a.yaw=0; a.rotation.y=0; b.position=Vector3(.1,.1,13.1)
    game.camera.position=Vector3(2.5,2.2,15.8); game.camera.look_at(Vector3(0,1,13.5))
    game.skills.proc(a,b); a.animate(.12,true,true,1,false,0); b.animate(.12,false,true,1,false,0)
    game.ui.refresh(); await create_timer(.2).timeout; await shot("slap_v3")
    print("V3_CAPTURES_OK"); game.leave_game(); quit()
