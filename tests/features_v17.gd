extends SceneTree
var game
var checks=0
var failures=0
func _initialize():run.call_deferred()
func check(ok,label):
    checks+=1
    if ok:print("PASS ",label)
    else:failures+=1;push_error(label)
func run():
    game=load("res://main.tscn").instantiate();root.add_child(game);game.port=27966;game.host_game(2)
    game.set_process(false);game.set_physics_process(false);game.party.set_process(false);game.arena_features.set_process(false)
    game.phase="playing";game.mode=4;game.load_map("攀登顶峰");game.party.reset()
    var f=game.arena_features;f.refresh();var p=game.local_player();var b=game.players[-1];var c=game.players[-2]
    b.position=Vector3(0,0,100);c.position=Vector3(0,0,100)
    check(f.movers.size()==9 and f.sweepers.size()==3,"nine moving decks and three large sweepers")
    f.tick(.01)
    for entry in f.movers:
        p.position=entry.node.global_position;p.velocity=Vector3.ZERO;var before=p.position
        game.elapsed+=.12;f.tick(.12)
        check(p.position.distance_to(entry.node.global_position)<.01,"passenger carried with moving deck")
        check(p.position.distance_to(before)<.2,"platform displacement is gradual")
    p.position=Vector3(0,0,100)
    for time in [0.,1.,3.,6.,12.,22.]:
        game.elapsed=time;f.tick(.01)
        for entry in f.movers:check(entry.node.position.distance_to(entry.base)<=.851,"platform remains inside rail span")
    for sweeper in f.sweepers:
        var arm=sweeper.get_node("Arm");var cs=arm.get_node("SolidPaddedBar")
        check(arm is AnimatableBody3D and cs.shape is CapsuleShape3D,"rotating arm is real physics capsule")
        check(is_equal_approx(cs.shape.height,7.2) and is_equal_approx(cs.shape.radius,.2),"collision covers the complete padded beam")
        var pads=[]
        for n in game.room.get_node("Furniture").get_children():
            if n.has_meta("sweeper_landing") and absf(n.position.y-sweeper.position.y+.65)<.1:pads.append(n)
        check(pads.size()==4,"four platforms per sweeper")
        for pad in pads:
            var radial=pad.position-sweeper.position;var target_angle=-atan2(radial.z,radial.x)
            game.elapsed=(target_angle-float(sweeper.get_meta("phase")))/float(sweeper.get_meta("angular_speed"))+100*TAU/absf(float(sweeper.get_meta("angular_speed")))
            f.hit_until.clear();p.position=pad.position;p.push=Vector3.ZERO;p.buff_left=0
            for frame in 3:await physics_frame
            f.tick(.016)
            check(p.push.length()>4,"rotating physical bar reaches each of four platforms")
            p.push=Vector3.ZERO;f.tick(.016);check(p.push==Vector3.ZERO,"rehit grace prevents continuous launch")
        f.hit_until.clear();p.position=arm.to_global(Vector3(2,0,0))-Vector3.UP*.72;p.push=Vector3.ZERO;p.buff_left=5
        for frame in 3:await physics_frame
        f.tick(.016);check(p.push==Vector3.ZERO,"paper immunity prevents mechanical knockback");p.buff_left=0
        p.position=arm.to_global(Vector3(2,0,1.1))-Vector3.UP*.72;p.push=Vector3.ZERO;f.hit_until.clear()
        for frame in 3:await physics_frame
        f.tick(.016);check(p.push==Vector3.ZERO,"empty space beside beam does not push")
        var ray=PhysicsRayQueryParameters3D.create(arm.to_global(Vector3(2,1,0)),arm.to_global(Vector3(2,-1,0)),1)
        var result=game.get_world_3d().direct_space_state.intersect_ray(ray)
        check(not result.is_empty() and result.collider==arm,"solid bar blocks physical ray at visible surface")
    var chance=game.laughter.chance
    check(is_equal_approx(chance.call(0),.45) and is_equal_approx(chance.call(.8),.45),"frog close maximum is 45 percent")
    var prior=.45
    for distance in [1.,2.,5.,10.,20.,40.,79.99]:
        var probability=chance.call(distance);check(probability<=prior and probability>=.05,"infection decreases with distance");prior=probability
    check(chance.call(80)==0 and chance.call(100)==0,"inaudible frog never infects")
    game.load_map("奶蛙洗浴中心");game.party.reset();f.refresh()
    check(f.pools.size()>=5,"all main and foot pools expose splash surfaces")
    for pool in f.pools:
        check(f.pool_at(pool.to_global(Vector3(0,-.25,0)))==pool,"feet inside pool detected")
        check(f.pool_at(pool.to_global(Vector3(0,.7,0)))==null,"bridge and furniture above water remain dry")
        var half=pool.get_meta("pool_half_size")
        check(f.pool_at(pool.to_global(Vector3(half.x+.3,-.25,0)))!=pool,"dry edge excluded using rotated pool bounds")
    var pool=f.pools[0];p.position=pool.to_global(Vector3(0,-.25,0));p.velocity=Vector3(2,0,0);p.alive=true;p.finished=false
    b.position=pool.to_global(Vector3(.8,-.25,0));b.velocity=Vector3(2,0,0);b.alive=true;b.finished=false;c.alive=false
    game.elapsed=100;var audio_before=f.audio_count;var count=f.splash_count;f._process(.01)
    check(f.splash_count-count==2,"both local and remote wading produce visible splashes")
    check(f.audio_count-audio_before==1,"only own wading audio plays")
    check(f.ripples.size()==2 and f.droplets.size()==18,"water ripples plus airborne droplets")
    f._process(.01);check(f.splash_count-count==2,"splash cadence limited")
    p.velocity=Vector3.ZERO;b.velocity=Vector3.ZERO;game.elapsed+=1;f._process(.8)
    check(f.ripples.is_empty() and f.droplets.is_empty(),"transient water effects expire")
    check(f.splash_count-count==2,"standing in water stays silent")
    p.alive=false;b.alive=true;c.alive=true;b.finished=false;c.finished=false;game.death_camera_left=0;game.spectate_index=0;game.paused=false
    var focus=game._spectated();var event=InputEventMouseButton.new();event.button_index=MOUSE_BUTTON_LEFT;event.pressed=true;game._unhandled_input(event)
    check(game._spectated()!=focus,"left click cycles living spectator targets")
    focus=game._spectated();var body_yaw=focus.yaw;var yaw=game.camera_yaw
    Input.mouse_mode=Input.MOUSE_MODE_CAPTURED;var motion=InputEventMouseMotion.new();motion.relative=Vector2(180,45);game._unhandled_input(motion);game._process(.016)
    check(absf(game.camera_yaw-yaw)>.1 and is_equal_approx(game.camera.rotation.y,game.camera_yaw),"spectator mouse controls orbit")
    check(focus.yaw==body_yaw,"spectator orbit does not turn watched character")
    game.death_camera_left=1;var index=game.spectate_index;game._unhandled_input(event);check(game.spectate_index==index,"death animation is not skipped by click")
    game.load_map("耄耋夜宵摊");f.refresh();check(f.pools.is_empty() and f.movers.is_empty(),"map transition clears feature caches")
    FileAccess.open("res://tests/features_v17_report.json",FileAccess.WRITE).store_string(JSON.stringify({"checks":checks,"failures":failures}))
    print("FEATURES_V17 ",checks," ",failures);game.leave_game();game.free();await create_timer(.3).timeout;quit(1 if failures else 0)
