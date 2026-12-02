extends SceneTree
const Rules=preload("res://scripts/rules.gd")
var game
var failures=0
var checks=0
func check(condition: bool, label: String):
    checks+=1
    if not condition:failures+=1; push_error("FAIL: "+label)
    else:print("PASS: ",label)
func _initialize():run.call_deferred()
func settle():
    await physics_frame
    await physics_frame
func reset_actors():
    var i=0
    game.bombs.clear(); game.drops.clear(); game.phase="playing"; game.round_number=1; game.time_left=90; game.mode=1
    game.pending_melee.clear(); game.skills.reset_round()
    for p in game.players.values():
        p.bot=false; p.alive=true; p.finished=false; p.score=0; p.ammo=5; p.action_cd=0; p.hiss_cd=0; p.collision_layer=2
        p.position=Vector3(-9+i*5,.08,12); p.velocity=Vector3.ZERO; p.push=Vector3.ZERO; p.team=i%2; p.yaw=0
        i+=1
    await settle()
func run():
    var rng=RandomNumberGenerator.new(); rng.seed=29
    for i in range(20):
        var s=Rules.schedule(rng)
        check(s.size()==8 and s.has(0) and s.has(1) and s.has(2),"8 rounds contain all modes #"+str(i))
        for j in range(1,8):check(s[j]!=s[j-1],"no consecutive mode repetition")
    check(Rules.fuse(90,90)==24 and Rules.fuse(0,90)==8,"fuse endpoints 24 -> 8 seconds")
    check(Rules.finish_points(1,8,1)>Rules.finish_points(2,8,1),"finish order changes score")
    check(Rules.survival_points(8)>Rules.survival_points(1),"later rounds carry more points")
    check(Rules.team_result(2,2)==-1,"equal survivors are a draw")
    game=load("res://main.tscn").instantiate(); root.add_child(game); game.port=27901; game.selected_character="maodie";game.host_game(3); game.set_physics_process(false)
    await reset_actors()
    var ids=game.players.keys(); var a=game.players[ids[0]]; var b=game.players[ids[1]]; var c=game.players[ids[2]]; var d=game.players[ids[3]]
    a.position=Vector3(0,.08,11); b.position=Vector3(0,.08,9.6); await settle()
    game.bombs[a.pid]=2.0; game.time_left=45
    game._action(a.pid,"primary",0,0)
    check(game.bombs.has(a.pid),"melee has a visible windup before contact")
    game._melee_tick(.1)
    check(not game.bombs.has(a.pid) and game.bombs.has(b.pid),"melee hit transfers bomb")
    check(is_equal_approx(game.bombs.get(b.pid,0),16.0),"successful pass resets current-progress fuse")
    check(b.push.length()>8,"hit produces forced movement")
    a.action_cd=0; b.position.z=3; await settle(); b.push=Vector3.ZERO
    game._action(a.pid,"primary",0,0); game._melee_tick(.1); check(b.push==Vector3.ZERO,"melee cannot hit outside range")
    game._action(a.pid,"hiss",0,0); check(a.hiss_cd==0,"manual hiss removed")
    await reset_actors(); game.mode=0; game.light_state=2; game.light_timer=5; game.red_elapsed=1
    a.position=Vector3(0,.08,10); a.velocity=Vector3(1,0,0); b.position=Vector3(0,.08,8.7); await settle()
    game._redlight(.016); check(a.alive,"another player occludes guardian sight")
    b.position.x=4; await settle(); game._redlight(.016); check(not a.alive,"moving exposed player is eliminated")
    await reset_actors(); game.mode=0; game.light_state=2; game.light_timer=5; game.red_elapsed=1
    a.position=Vector3(6,.08,-2); a.velocity=Vector3(2,0,0); await settle()
    # Exact map screen at x6,z1, so build a controlled physical obstruction on sight ray.
    var cover=StaticBody3D.new(); cover.position=game.guardian_eye().lerp(a.position+Vector3.UP,.5); var shape=CollisionShape3D.new(); var box=BoxShape3D.new(); box.size=Vector3(3,5,1); shape.shape=box; cover.add_child(shape); game.add_child(cover); await settle()
    game._redlight(.016); check(a.alive,"solid world geometry occludes guardian sight"); cover.queue_free()
    await reset_actors(); game.mode=0; game.light_state=0; game.light_timer=4; a.position.z=game.FINISH_Z-.5
    game._redlight(.01); check(a.finished and a.score==10,"crossing finish line awards first place")
    await reset_actors(); game.mode=1; game.bombs[a.pid]=10; game.round_number=4
    game._end_round("test timeout"); check(not a.alive and a.score==0,"bomb explodes at round timeout")
    check(b.score==Rules.survival_points(4),"bomb survivors get weighted score")
    await reset_actors(); game.mode=2
    a.position=Vector3(0,.08,11); b.position=Vector3(0,.08,7); c.position=Vector3(-9,.08,10); d.position=Vector3(9,.08,10); await settle()
    game._action(a.pid,"primary",0,0)
    check(a.ammo==4 and a.action_cd==1.8,"rifle consumes ammo and enforces bolt delay")
    check(not b.alive and game.drops.has(b.pid),"one hit kills and drops remaining ammo")
    game._action(a.pid,"primary",0,0); check(a.ammo==4,"cannot fire during bolt cycle")
    a.position=game.drops[b.pid].p; a.ammo=0; game._action(a.pid,"pickup",0,0)
    check(a.ammo==5 and not game.drops.has(b.pid),"nearby dropped ammo can be collected")
    game.eliminate(c.pid,"test dead teammate"); game.eliminate(d.pid,"test team wipe"); game._team_tick()
    check(game.phase=="results","team wipe ends round early")
    check(c.score==10 and a.score==10,"team victory scores eliminated teammates too")
    game.round_modes=[0,1,2,0,1,2,0,1]; game.round_number=1; game._next_round()
    check(a.alive and b.alive and c.alive and d.alive,"next round resurrects every participant")
    check(game.bombs.is_empty() and game.drops.is_empty(),"round transition clears transient objects")
    check(game.vfx.particles.is_empty() and game.death_camera_left==0,"round transition clears death effects and camera")
    await reset_actors()
    var before=game.vfx.death_count
    game.eliminate(a.pid,"visual test","laser")
    check(game.vfx.death_count==before+1 and game.vfx.particles.size()>30,"laser death spawns actual textured fracture parts")
    check(game.death_camera_left>2.0,"local death holds camera before spectating")
    check(not a.alive and a.collision_layer==0,"death removes player from gameplay immediately")
    game._show_death(a)
    check(game.vfx.death_count==before+1,"repeated snapshot cannot duplicate death fragments")
    var wire=a.state()
    check(wire.dk=="laser" and wire.dv==a.death_version and wire.dp==a.position,"death cause origin and version replicate")
    game.vfx.clear_all(); game.eliminate(b.pid,"visual bomb test","bomb")
    check(game.vfx.effects.size()>=10,"bomb death includes expanding flash and dust")
    check(game.death_camera_left>2.0,"remote death does not reset local death camera")
    var result={"checks":checks,"failures":failures}
    FileAccess.open("res://tests/rules_report.json",FileAccess.WRITE).store_string(JSON.stringify(result,"  "))
    print("GAME_TESTS ",result)
    await create_timer(1.5).timeout
    game.leave_game(); game.queue_free(); await process_frame; quit(1 if failures else 0)
