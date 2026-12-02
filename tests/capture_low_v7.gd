extends SceneTree
var game
func _initialize():run.call_deferred()
func shot(name):
    await create_timer(.25).timeout; await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png("res://captures/"+name+".png")
func run():
    game=load("res://main.tscn").instantiate(); root.add_child(game); game.port=27927; game.host_game(0)
    game.set_process(false); game.set_physics_process(false); game.phase="playing"; game.mode=1
    game.apply_graphics(0); game.guardian.hide(); game.lamp.hide(); game.ui.show_phase("playing"); game.ui.hud.hide()
    for prop in game.redlight_props:prop.hide()
    var p=game.local_player(); p.position=Vector3(-17.4,7.35,-16); p.animate(0,true,true,1,false,0)
    game.camera.position=Vector3(-7,7.7,-4); game.camera.look_at(Vector3(-16.8,4.5,-11.5)); await shot("west_climb_v7_low")
    p.position=Vector3(18,7.35,-17)
    game.camera.position=Vector3(8,7.7,-4); game.camera.look_at(Vector3(17.5,4.9,-14)); await shot("east_climb_v7_low")
    game.camera.position=Vector3(0,8.7,-9); game.camera.look_at(Vector3(0,6.7,-21)); await shot("roof_route_v7_low")
    game.camera.position=Vector3(0,3,8); game.camera.look_at(Vector3(0,4,-18)); await shot("living_room_v7_low")
    print("V7_CAPTURES_OK"); game.leave_game(); game.queue_free(); await create_timer(.2).timeout; quit()

