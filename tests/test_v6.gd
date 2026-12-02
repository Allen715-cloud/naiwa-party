extends SceneTree
var game
var checks=0
var failures=0
func _initialize():run.call_deferred()
func check(ok,label):
    checks+=1
    if ok:print("PASS ",label)
    else:failures+=1; push_error(label)
func land(p,pos):
    p.position=pos; p.velocity=Vector3.ZERO; p.wish=Vector2.ZERO; p.yaw=0
    for i in range(20):await physics_frame; p.simulate(1.0/60,true)
func hop(p,target,label):
    p.sprint=true; p.jump_queued=true
    for i in range(85):
        await physics_frame
        var d=Vector2(target.x-p.position.x,target.z-p.position.z)
        p.wish=d.limit_length(1) if d.length()>.045 else Vector2.ZERO
        p.simulate(1.0/60,true)
    check(p.is_on_floor() and absf(p.position.y-target.y)<.16 and Vector2(p.position.x-target.x,p.position.z-target.z).length()<.3,label+str(p.position))
func run():
    game=load("res://main.tscn").instantiate(); root.add_child(game); game.port=27926; game.selected_character="maodie";game.host_game(7)
    game.set_process(false); game.set_physics_process(false); game.phase="playing"; game.mode=1
    var p=game.local_player(); var other=game.players[-1]
    for actor in game.players.values():actor.position=Vector3(actor.pid,0,23)
    await land(p,Vector3(-14.9,.1,-3.5))
    for t in [Vector3(-16.7,1.15,-3.5),Vector3(-17,2.2,-5.2),Vector3(-18.55,3.3,-7.4),Vector3(-18.85,4.4,-9.5),Vector3(-18.85,5.5,-11.6),Vector3(-18.85,6.6,-13.7),Vector3(-18.1,7.35,-16)]:
        await hop(p,t,"upper route ")
    # V8 removes the rear cabinet bridge: the two wall routes are independent.
    await land(p,Vector3(18,5.46,-11.3))
    await hop(p,Vector3(18.4,6.5,-14.8),"TV to high cabinet ")
    await hop(p,Vector3(18.2,7.35,-17),"high cabinet to east roof ")
    var cover=game._ray(Vector3(19,8.0,-19),Vector3(19,8.0,-16.2),[])
    check(not cover.is_empty(),"roof storage chest blocks a horizontal shot")
    var center_clear=game._ray(Vector3(0,1,17),Vector3(0,1,-20),[])
    check(center_clear.is_empty(),"central floor lane remains open")
    # Player capsule does not start inside any new cabinet.
    game.round_number=0; game.round_modes=[0,1,2]
    for mode in range(3):
        game._next_round()
        for p2 in game.players.values():
            var q=PhysicsShapeQueryParameters3D.new(); var shape=CapsuleShape3D.new(); shape.radius=.36; shape.height=1.53
            q.shape=shape; q.transform=Transform3D(Basis.IDENTITY,p2.position+Vector3.UP*.79); q.collision_mask=1
            check(game.get_world_3d().direct_space_state.intersect_shape(q).is_empty(),"spawn clear of furniture mode "+str(mode))
    game.phase="playing"; game.step_volume=.8; p.alive=true; p.finished=false
    var before=other.foot_count; other.play_footstep(false,false); other.play_footstep(false,true); other.play_footstep(true,false)
    check(other.foot_count==before and not other.own_foot_audio.playing,"remote footsteps and landings never play, even with a forged local flag")
    p.position=Vector3(0,0,14); before=p.foot_count; p.play_footstep(true,false)
    check(p.foot_count==before+1 and p.own_foot_audio.playing,"own footsteps still play")
    p.alive=false; before=p.foot_count; p.play_footstep(true,true)
    check(p.foot_count==before,"dead spectator cannot generate footsteps")
    var result={"checks":checks,"failures":failures}; FileAccess.open("res://tests/v6_report.json",FileAccess.WRITE).store_string(JSON.stringify(result,"  "))
    print("V6_TESTS ",result); game.leave_game(); game.queue_free(); await create_timer(.2).timeout; quit(1 if failures else 0)
