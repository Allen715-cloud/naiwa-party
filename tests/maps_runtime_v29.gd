extends SceneTree
var game
var results=[]
func _initialize():run.call_deferred()
func run():
    AudioServer.set_bus_volume_db(0,-80)
    root.size=Vector2i(1280,800);root.content_scale_size=root.size
    game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28294;game.host_game(11);game.start_match();game.step_volume=0;game.third_person=true
    for name in game.Maps.NAMES:
        game.load_map(name);game.mode=4 if name=="攀登顶峰" else 3;game.phase="playing";game.elapsed=0;game.duration=120;game.time_left=120;game.round_epoch+=1
        game.skills.reset_round();game.party.reset();game.party.begin();game.attractions.refresh();game.arcade.refresh();game.arena_features.refresh()
        var i=0
        for p in game.players.values():
            p.alive=true;p.finished=false;p.collision_layer=2;p.position=game.spawn_at(i,-1);p.velocity=Vector3.ZERO;p.push=Vector3.ZERO;p.yaw=0;p.target_pos=p.position;p.laugh_left=0;i+=1
        game.ui.show_phase("playing")
        var frames=0;var start=Time.get_ticks_msec();var samples=[]
        while Time.get_ticks_msec()-start<5000:
            await process_frame;frames+=1
            if Time.get_ticks_msec()-start>1800:samples.append(Performance.get_monitor(Performance.TIME_FPS))
        var finite=true
        for p in game.players.values():finite=finite and p.position.is_finite() and p.velocity.is_finite()
        var r={"map":name,"players":game.players.size(),"finite":finite,"draw_calls":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),"rendered_frames":frames,"fps_sample":samples.back() if not samples.is_empty() else 0,"triangles":Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)}
        results.append(r);print("RUNTIME_MAP ",JSON.stringify(r));assert(finite)
    FileAccess.open("res://captures/maps_v29/runtime.json",FileAccess.WRITE).store_string(JSON.stringify(results,"  "))
    game.leave_game();game.free();await process_frame;print("MAP_RUNTIME_V29_OK");quit()
