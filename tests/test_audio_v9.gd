extends SceneTree
var game
func _initialize():run.call_deferred()
func capture_level(capture):
    var data=capture.get_buffer(capture.get_frames_available());var energy=0.0;var peak=0.0
    for frame in data:energy+=frame.length_squared()*.5;peak=maxf(peak,maxf(absf(frame.x),absf(frame.y)))
    return {"rms":sqrt(energy/maxi(1,data.size())),"peak":peak,"frames":data.size()}
func run():
    game=load("res://main.tscn").instantiate();root.add_child(game);game.port=27953;game.host_game(1);game.set_process(false);game.set_physics_process(false);game.phase="playing";game.mode=1
    var listener=game.local_player();var source=game.players[-1];source.set_character("naifrog");listener.position=Vector3(0,.05,10);game.camera.position=listener.position+Vector3.UP*1.35
    var capture=AudioEffectCapture.new();capture.buffer_length=2;AudioServer.add_bus_effect(0,capture)
    await create_timer(.3).timeout
    source.position=Vector3(0,.05,9);source.laugh_left=12.5;source.laugh_source=true;source.laugh_version=1;source.animate(0,false,true,1,false,0);capture.clear_buffer()
    await create_timer(.8).timeout;var near=capture_level(capture);source.laugh_pose.audio_player.stop();await create_timer(.2).timeout
    source.position=Vector3(0,.05,-20);source.laugh_left=12.5;source.laugh_version=2;source.animate(0,false,true,1,false,0);capture.clear_buffer()
    await create_timer(.8).timeout;var far=capture_level(capture);source.laugh_source=false;source.laugh_pose.pose(0);await create_timer(.2).timeout;capture.clear_buffer()
    await create_timer(.4).timeout;var silent=capture_level(capture)
    var ok=near.peak>.02 and near.peak<.99 and far.rms>0 and far.rms<near.rms*.3 and silent.peak<.00001
    var report={"near":near,"far":far,"silent_infected":silent,"passed":ok};FileAccess.open("res://tests/audio_v9_report.json",FileAccess.WRITE).store_string(JSON.stringify(report,"  "))
    print("AUDIO_V9 ",report);AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1);game.leave_game();game.queue_free();await create_timer(.2).timeout;quit(0 if ok else 1)
