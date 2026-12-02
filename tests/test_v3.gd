extends SceneTree
const Rules=preload("res://scripts/rules.gd")
var game
var checks=0
var failures=0
func check(ok: bool,label: String):
    checks+=1
    if ok:print("PASS ",label)
    else:failures+=1; push_error("FAIL "+label)
func _initialize():run.call_deferred()
func settle():
    await physics_frame
    await physics_frame
func roll_seed(threshold: float,below: bool):
    var probe=RandomNumberGenerator.new()
    for seed_value in range(10000):
        probe.seed=seed_value
        if (probe.randf()<threshold)==below:game.rng.seed=seed_value; return
func run():
    game=load("res://main.tscn").instantiate(); root.add_child(game); game.port=27912; game.selected_character="maodie";game.host_game(2); game.set_physics_process(false)
    game.phase="playing"; game.mode=1; game.time_left=90; game.round_number=1
    var ps=game.players.values(); var a=ps[0]; var b=ps[1]; var c=ps[2]
    for p in ps:p.bot=false; p.position=Vector3(-14,0,20-p.pid*3)
    check(Rules.passive_success(.14999,false) and not Rules.passive_success(.15,false),"15 percent probability boundary")
    check(Rules.passive_success(.999,true),"paper passive is certain")
    check(is_equal_approx(Rules.revive_chance(0),.09) and is_equal_approx(Rules.revive_chance(9),.90),"revival chance grows from 9 to 90 percent")
    check(not Rules.can_revive(0,9,9),"ninth revival is the cap")
    # An actual sequence of jumps using CharacterBody3D, not teleports between shelves.
    a.position=Vector3(18.23,.39,-1.25); a.yaw=0; a.wish=Vector2.ZERO
    for i in range(20):await physics_frame; a.simulate(1.0/60,true)
    var heights=[.9,1.95,3,4.05,5.1]
    var route=[Vector2(18.23,.3),Vector2(18.23,2.4),Vector2(18.23,4.5),Vector2(18.23,6.6),Vector2(18.23,8.7)]
    a.sprint=false
    for i in range(5):
        var target=Vector3(route[i].x,heights[i],route[i].y)
        a.jump_queued=true
        for frame in range(75):
            await physics_frame
            var diff=Vector2(target.x-a.position.x,target.z-a.position.z)
            a.wish=diff.limit_length(1.0) if diff.length()>.04 else Vector2.ZERO
            a.simulate(1.0/60,true)
        check(absf(a.position.y-heights[i])<.13 and a.is_on_floor(),"physical jump reaches shelf "+str(i)+" pos="+str(a.position))
    a.wish=Vector2.ZERO; await settle()
    check(game.skills.can_pickup(a),"top platform can reach the roll")
    game.map_name="其他地图"; check(not game.skills.pickup(a),"easter egg only belongs to Xiaobai map"); game.map_name=Rules.MAP_NAME
    a.character_id="other"; check(not game.skills.pickup(a),"only Maodie can pick up the roll"); a.character_id="maodie"
    check(game.skills.pickup(a) and a.buff_left==20,"one roll grants 20 seconds")
    check(not game.skills.pickup(b) and not game.skills.paper_available,"roll cannot respawn or be collected twice")
    # Contact tests in an empty, flat part of the map, including same-team contact.
    a.position=Vector3(0,.06,14); b.position=Vector3(0,.06,13.1); c.position=Vector3(8,.06,20); a.team=0; b.team=0
    a.push=Vector3.ZERO; b.push=Vector3.ZERO; a.wish=Vector2(1,0); a.sprint=false
    await settle(); a.simulate(1.0/60,true)
    check(is_equal_approx(a.velocity.x,4.3*1.09),"speed increases exactly 9 percent")
    a.wish=Vector2.ZERO
    check(not game.skills.knockback(a,Vector3.RIGHT,9,b.pid) and a.push==Vector3.ZERO,"paper prevents knockback")
    var count=game.skills.proc_total; game.elapsed=10; game.skills.tick(.01)
    check(game.skills.proc_total>=count+1 and b.push.length()>3,"passive can repel a teammate")
    var procs=a.proc_count; game.skills.tick(.1); check(a.proc_count==procs,"same target checked at most once each second")
    var start=b.position; b.wish=Vector2.ZERO
    for i in range(40):await physics_frame; b.simulate(1.0/60,true)
    check(b.position.distance_to(start)>.80 and b.position.distance_to(start)<1.0,"stronger passive moves target about nine tenths of a unit")
    b.buff_left=10; b.push=Vector3.ZERO; game.skills.proc(a,b)
    check(b.push==Vector3.ZERO,"empowered target is immune to passive knockback")
    b.buff_left=0; a.proc_count=8; a.buff_left=10; roll_seed(.9,true)
    game.skills.proc(a,b)
    check(not a.alive and a.revive_wait>0 and a.death_kind=="stress","ninth trigger kills owner and rolls revival at 90 percent")
    var remaining=a.buff_left; game.skills.tick(.86)
    check(a.alive and a.revive_count==1 and a.proc_count==0,"revival resets trigger count")
    check(is_equal_approx(Rules.revive_chance(a.proc_count),.09) and a.buff_left<remaining,"revival resets probability and keeps timer running")
    check(game.death_camera_left==0,"revived player regains camera")
    b.alive=true; b.collision_layer=2; b.buff_left=0; var before=a.buff_left
    game.eliminate(b.pid,"kill test","rifle",a.pid)
    check(is_equal_approx(a.buff_left,before+5),"kill adds five seconds")
    a.proc_count=9; a.revive_count=9; a.buff_left=10; game.eliminate(a.pid,"cap test","stress")
    check(not a.alive and a.revive_wait==0,"revival cannot exceed nine")
    var state=b.state(); state.buff=11.5; state.procs=4; state.revives=2; state.rw=.5; a.apply_state(state,true)
    check(a.buff_left==11.5 and a.proc_count==4 and a.revive_count==2 and a.revive_wait==.5,"boost and revival state serialize")
    game.skills.reset_round()
    check(game.skills.paper_available and a.buff_left==0 and a.revive_wait==0,"loading the map again resets collectible and effects")
    var result={"checks":checks,"failures":failures}; FileAccess.open("res://tests/v3_report.json",FileAccess.WRITE).store_string(JSON.stringify(result,"  "))
    print("V3_TESTS ",result); game.leave_game(); game.queue_free()
    await create_timer(.12).timeout
    quit(1 if failures else 0)
