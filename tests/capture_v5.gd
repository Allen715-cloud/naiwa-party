extends SceneTree
var game
func _initialize():run.call_deferred()
func shot(name):
    await create_timer(.3).timeout; await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png("res://captures/"+name+".png")
func run():
    game=load("res://main.tscn").instantiate(); root.add_child(game); game.port=27925; game.host_game(0)
    game.set_process(false); game.set_physics_process(false); game.furniture.set_physics_process(false)
    game.phase="playing"; game.mode=1; game.guardian.hide(); game.lamp.hide(); game.ui.show_phase("playing"); game.ui.hud.hide()
    for p in game.redlight_props:p.hide()
    var cat=game.local_player(); cat.position=Vector3(0,0,23); cat.animate(0,true,true,1,false,0)
    game.camera.position=Vector3(9,5.6,10); game.camera.look_at(Vector3(18,2.5,17))
    await shot("fridge_closed_v5")
    game.furniture.fridge_open=true; game.furniture.fridge_angle=-1.65; game.furniture.update_visuals()
    game.camera.position=Vector3(12,4.6,20.5); game.camera.look_at(Vector3(18,2.6,17))
    await shot("fridge_open_v5")
    game.camera.position=Vector3(10.0,6.8,12.4); game.camera.look_at(Vector3(17.8,2.8,4.7))
    await shot("shelf_parkour_v5")
    cat.position=Vector3(17.9,5.45,-11.6); cat.animate(0,true,true,1,false,0)
    game.camera.position=Vector3(9,7,-4); game.camera.look_at(Vector3(16.3,2.8,-10.1))
    await shot("television_route_v5")
    game.camera.position=Vector3(-1,8,10); game.camera.look_at(Vector3(-1,1,-8))
    await shot("living_room_v5")
    print("V5_CAPTURES_OK"); game.leave_game(); game.queue_free(); await create_timer(.2).timeout; quit()
