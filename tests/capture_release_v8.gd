extends SceneTree
var game
func _initialize():run.call_deferred()
func shot(path,pos,target):
    game.camera.position=pos;game.camera.look_at(target)
    for i in range(12):await process_frame
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(path)
func run():
    game=load("res://main.tscn").instantiate();root.add_child(game);game.port=27942;game.host_game(7)
    game.set_process(false);game.set_physics_process(false);game.phase="playing";game.round_number=1;game.mode=1;game.ui.show_phase("playing");game.ui.hud.hide();game.apply_graphics(1)
    game.guardian.hide();game.lamp.hide()
    for prop in game.redlight_props:prop.hide()
    var spots=[Vector3(-16.7,1.15,-3.5),Vector3(18.2,7.35,-17),Vector3(-18.85,5.5,-11.6),Vector3(13.3,1.05,-5.5),Vector3(0,.05,10),Vector3(18.23,4.05,6.6),Vector3(-5.5,2.5,0),Vector3(-16.7,2.4,13)]
    var i=0
    for p in game.players.values():p.position=spots[i];p.yaw=.5*i;p.animate(0,true,true,1,false,0);i+=1
    game.camera.fov=76
    await shot("res://assets/covers/room.png",Vector3(4,7,20),Vector3(-5,2,-4))
    await shot("res://assets/covers/bomb.png",Vector3(-2,5,16),Vector3(13,3,0))
    await shot("res://assets/covers/rifle.png",Vector3(9,7,-3),Vector3(18,4.8,-14))
    await shot("res://assets/covers/shelf.png",Vector3(10,6,14),Vector3(18.3,3.3,4))
    await shot("res://captures/living_room_v8.png",Vector3(0,3,8),Vector3(0,4,-18))
    await shot("res://captures/west_climb_v8.png",Vector3(-7,7.7,-4),Vector3(-16.8,4.5,-11.5))
    await shot("res://captures/east_climb_v8.png",Vector3(8,7.7,-4),Vector3(17.5,4.9,-14))
    game.guardian.show();game.guardian.rotation.y=0;game.lamp.show();game.lamp.light_color=Color("b3fa7c");game.lamp.light_energy=1.5
    for prop in game.redlight_props:prop.show()
    await shot("res://assets/covers/redlight.png",Vector3(0,3,-8),Vector3(0,3.8,-23))
    game.mode=2;game.ui.hud.show();game.ui.refresh();game.paused=true;game.ui.pause_menu.show()
    await shot("res://captures/settings_v8.png",Vector3(0,3,8),Vector3(0,4,-18))
    game.ui.pause_menu.hide();game.ui.hud.hide();game.paused=false
    var frame_ms=[]
    for f in range(220):
        var stamp=Time.get_ticks_usec();await process_frame
        if f>40:frame_ms.append((Time.get_ticks_usec()-stamp)/1000.0)
        game._process(1.0/60)
    frame_ms.sort()
    var perf={"median_frame_ms":frame_ms[frame_ms.size()/2],"p95_frame_ms":frame_ms[int(frame_ms.size()*.95)],"draw_calls":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),"objects":Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),"renderer":RenderingServer.get_current_rendering_method(),"quality":"standard","resolution":str(root.size)}
    FileAccess.open("res://tests/visual_v8_report.json",FileAccess.WRITE).store_string(JSON.stringify(perf,"  "))
    print("RELEASE_CAPTURE_V8 ",perf);game.leave_game();game.queue_free();await create_timer(.2).timeout;quit()
