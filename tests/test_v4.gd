extends SceneTree
var game
var checks=0
var failures=0
func _initialize():run.call_deferred()
func check(ok,label):
    checks+=1
    if not ok:failures+=1; push_error(label)
    else:print("PASS ",label)
func jump_to(p,target,label):
    p.jump_queued=true
    for i in range(80):
        await physics_frame
        var diff=Vector2(target.x-p.position.x,target.z-p.position.z)
        p.wish=diff.normalized()*.72 if diff.length()>.05 else Vector2.ZERO
        p.simulate(1.0/60,true)
    check(p.is_on_floor() and absf(p.position.y-target.y)<.15 and Vector2(p.position.x-target.x,p.position.z-target.z).length()<.3,label+" "+str(p.position))
func land(p,pos):
    p.position=pos; p.velocity=Vector3.ZERO; p.wish=Vector2.ZERO; p.yaw=0
    for i in range(20):await physics_frame; p.simulate(1.0/60,true)
func run():
    game=load("res://main.tscn").instantiate(); root.add_child(game); game.port=27919; game.selected_character="maodie";game.host_game(1)
    game.set_process(false); game.set_physics_process(false); game.phase="playing"; game.mode=1
    var p=game.local_player(); var other=game.players[-1]; other.position=Vector3(0,0,23)
    # Physical hops use the actual map collision and ordinary player jump velocity.
    await land(p,Vector3(-14.9,.1,0))
    await jump_to(p,Vector3(-16.7,1.15,0),"floor to west sofa")
    await land(p,Vector3(11.1,.1,-12))
    await jump_to(p,Vector3(9.2,1.15,-12),"floor to television sofa")
    await land(p,Vector3(6,.1,2.8))
    await jump_to(p,Vector3(7.5,.9,2.8),"floor to first carton")
    await jump_to(p,Vector3(9.9,1.85,2.8),"carton to taller carton")
    await jump_to(p,Vector3(12.4,3.08,2.8),"carton to cushioned chest")
    await land(p,Vector3(-5.5,.1,7.7))
    await jump_to(p,Vector3(-5.5,1,6.1),"floor to storage stool")
    await jump_to(p,Vector3(-5.5,2.1,4.2),"stool to storage bench")
    await land(p,Vector3(-12.5,.1,15.4))
    await jump_to(p,Vector3(-14.3,1.15,15.4),"floor to desk chair")
    await jump_to(p,Vector3(-15.5,2.41,13.3),"chair to writing desk")
    p.position=Vector3(0,0,14); p.alive=true; p.finished=false; p.buff_left=0
    var f=p.feedback
    p.animate(0,true,false,1,false,0)
    check(f.rig.visible,"connected arm remains visible at rest")
    var rest=f.wrist
    for left in [.379,.32,.285,.18,.08,0]:
        p.attack_left=left; p.animate(0,true,false,1,false,0)
        var upper_end=f.upper.position+f.upper.basis.y*.5
        var fore_end=f.fore.position+f.fore.basis.y*.5
        check(upper_end.distance_to(f.elbow_point)<.001 and fore_end.distance_to(f.wrist)<.001,"arm joints stay connected at "+str(left))
    check(f.wrist.distance_to(rest)<.001,"full recovery reaches resting pose")
    game.camera.rotation=Vector3(.55,.7,0); game.camera.position=Vector3(3,4,5); f.sync_camera()
    check(f.rig.global_transform.is_equal_approx(game.camera.global_transform),"arm tracks camera pitch and yaw")
    game.effect("slap",p.position+Vector3.UP,p.position+Vector3.FORWARD+Vector3.UP,p.pid)
    check(game.ui.skill_overlay.pulse>0 and game.vfx.effects.size()>=16,"confirmed passive produces local and world feedback")
    p.buff_left=20; p.animate(0,true,true,1,false,0)
    check(f.fur.visible and f.aura.visible,"empowered third person has raised fur and aura")
    p.buff_left=0; p.animate(0,true,true,1,false,0)
    check(not f.fur.visible and not f.aura.visible,"buff expiration removes persistent world effects")
    p.buff_left=20; p.alive=false; p.animate(0,true,false,1,false,0)
    check(not f.rig.visible and not f.fur.visible,"death hides first person arm and raised fur")
    p.alive=true; p.attack_left=0; p.animate(0,true,false,2,false,0)
    check(not f.rig.visible,"rifle mode hides melee viewmodel")
    p.attack_left=.28; p.animate(0,true,false,2,false,0)
    check(f.rig.visible and not p.gun.visible,"rifle melee temporarily uses connected arm")
    game.skills.reset_round(); game.ui.skill_overlay._process(.1); p.animate(0,true,false,1,false,0)
    check(not f.fur.visible and not game.ui.skill_overlay.empowered,"round reset clears all persistent empowerment visuals")
    var result={"checks":checks,"failures":failures}; FileAccess.open("res://tests/v4_report.json",FileAccess.WRITE).store_string(JSON.stringify(result))
    print("V4_TESTS ",result); game.leave_game(); game.queue_free(); await create_timer(.2).timeout; quit(1 if failures else 0)
