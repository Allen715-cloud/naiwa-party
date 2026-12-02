extends SceneTree
var game
var checks=0
var failures=0
func _initialize():run.call_deferred()
func check(ok,label):
    checks+=1
    if not ok:failures+=1; push_error(label)
    else:print("PASS ",label)
func settle(p,pos):
    p.position=pos; p.velocity=Vector3.ZERO; p.wish=Vector2.ZERO; p.yaw=0; p.sprint=false
    for i in range(20):await physics_frame; p.simulate(1.0/60,true)
func hop(p,target,label):
    p.jump_queued=true
    for i in range(80):
        await physics_frame
        var d=Vector2(target.x-p.position.x,target.z-p.position.z)
        p.wish=d.limit_length(1) if d.length()>.04 else Vector2.ZERO
        p.simulate(1.0/60,true)
    check(p.is_on_floor() and absf(p.position.y-target.y)<.16 and Vector2(p.position.x-target.x,p.position.z-target.z).length()<.3,label+str(p.position))
func level(capture):
    var frames=capture.get_buffer(capture.get_frames_available()); var sum=0.0; var peak=0.0
    for frame in frames:sum+=frame.length_squared()*.5; peak=maxf(peak,maxf(absf(frame.x),absf(frame.y)))
    return {"rms_db":linear_to_db(maxf(.000000001,sqrt(sum/maxi(1,frames.size())))),"peak":peak,"frames":frames.size()}
func run():
    game=load("res://main.tscn").instantiate(); root.add_child(game); game.port=27923; game.selected_character="maodie";game.host_game(1)
    game.set_process(false); game.set_physics_process(false); game.furniture.set_physics_process(false); game.phase="playing"; game.mode=1
    var p=game.local_player(); var other=game.players[-1]; other.position=Vector3(-12,0,22)
    await settle(p,Vector3(12,.1,-4))
    for point in [Vector3(13.3,1.05,-5.5),Vector3(14.4,2.1,-7.1),Vector3(16,3.2,-8.1),Vector3(16.35,4.35,-10.2),Vector3(18.0,5.45,-11.3)]:
        await hop(p,point,"television route ")
    await settle(p,Vector3(18.23,.39,-1.25)); p.sprint=true
    for target in [Vector2(18.23,.3),Vector2(18.23,2.4),Vector2(18.23,4.5),Vector2(18.23,6.6),Vector2(18.23,8.7)]:
        for i in range(45):
            await physics_frame; var d=target-Vector2(p.position.x,p.position.z); p.wish=d.limit_length(1); p.simulate(1.0/60,true)
    check(p.position.y<1 and not game.skills.can_pickup(p),"walking without jumps cannot collect paper")
    p.position=Vector3(18.23,4.05,8.7); await physics_frame; await physics_frame
    check(not game.skills.can_pickup(p),"cannot collect through final platform from below")
    p.position=game.skills.PAPER_POS; await physics_frame; await physics_frame
    check(game.skills.can_pickup(p),"new final platform reaches the unique paper")
    p.position=Vector3(15,0,14.8); game.elapsed=20
    await physics_frame; await physics_frame
    check(game.furniture.interact(p) and game.furniture.fridge_open,"E opens fridge from nearby")
    for i in range(70):game.furniture._physics_process(1.0/60)
    check(game.furniture.fridge_angle<-1.5 and game.furniture.cold_light.visible,"fridge opens and interior light illuminates")
    game.elapsed+=1; check(game.furniture.interact(p) and not game.furniture.fridge_open,"E closes fridge")
    for i in range(70):game.furniture._physics_process(1.0/60)
    check(absf(game.furniture.fridge_angle)<.01,"door returns to closed position")
    var f=game.furniture; other.position=f.global_transform*(f.hinge.position+Vector3(1.3,0,0))
    check(f.blocked(0),"door movement detects a player in its path"); other.position=Vector3(-12,0,22)
    p.position=Vector3(0,0,0); game.elapsed+=1; check(not f.interact(p),"distant player cannot operate appliances")
    check(is_instance_valid(f.tv),"television screen found in imported map")
    f.apply_state({"open":true,"angle":-1.2,"tv":true}); f._physics_process(0)
    check(f.tv_on and f.fridge_open and f.tv.material_override is ShaderMaterial,"network state restores appliance visuals")
    f.reset_round(); check(not f.tv_on and f.fridge_angle==0,"round reset restores appliances")
    p.position=Vector3(16.65,0,-12); game.elapsed+=1; await physics_frame; await physics_frame
    check(f.interact(p) and f.tv_on,"nearby E toggles television screen")
    # Capture actual engine mix output, rather than testing only volume properties.
    p.position=Vector3(0,0,14); game.camera.position=p.position+Vector3.UP*1.35
    game.step_volume=.8; game.hiss_volume=.9
    var capture=AudioEffectCapture.new(); capture.buffer_length=2; AudioServer.add_bus_effect(0,capture)
    await create_timer(.6).timeout; capture.clear_buffer()
    p.play_footstep(true,false); await create_timer(.3).timeout
    var step=level(capture); check(step.frames>0 and step.rms_db>-44 and step.peak>.01 and step.peak<.09,"soft local footsteps remain present without sharp peaks in engine mix: "+str(step))
    capture.clear_buffer(); other.play_footstep(false,false); other.play_footstep(false,true)
    await create_timer(.35).timeout; var remote=level(capture)
    check(remote.frames>0 and remote.peak<.000001,"remote footsteps produce zero engine mix output")
    capture.clear_buffer(); game.effect("slap",p.position+Vector3.UP,p.position+Vector3.FORWARD,p.pid)
    await create_timer(.75).timeout; var hiss=level(capture)
    check(hiss.frames>0 and hiss.rms_db>-32 and hiss.peak<.99,"active hiss audible in engine mix: "+str(hiss))
    var count=p.foot_count; game.step_volume=0; p.play_footstep(true,false); check(p.foot_count==count,"explicit footstep mute still works")
    AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
    var result={"checks":checks,"failures":failures,"step_mix":step,"hiss_mix":hiss,"remote_step_mix":remote}
    FileAccess.open("res://tests/v5_report.json",FileAccess.WRITE).store_string(JSON.stringify(result,"  "))
    print("V5_TESTS ",result); game.leave_game(); game.queue_free(); await create_timer(.2).timeout; quit(1 if failures else 0)
