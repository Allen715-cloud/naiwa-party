extends SceneTree
var game
func _initialize():run.call_deferred()
func run():
    game=load("res://main.tscn").instantiate();root.add_child(game);game.port=27982;game.host_game(0)
    game.set_process(false);game.set_physics_process(false);game.phase="playing";game.mode=3
    game.load_map("电玩城");game.attractions.refresh();var a=game.attractions;var p=game.local_player();p.wish=Vector2.ZERO
    var results=[]
    for i in 2:
        var pad=a.pads[i];var target=Vector3(-17,9.4,-8) if i==0 else Vector3(7,3.54,13)
        var dir=(target-pad.global_position);dir.y=0;dir=dir.normalized()
        p.position=pad.global_position+Vector3.UP*.06;p.velocity=Vector3.ZERO;p.push=Vector3.ZERO;p.look_ready=true;p.look_yaw=atan2(-dir.x,-dir.z)
        a.flights.clear();a.launch_until.clear();var peak=p.position.y;var landed=false
        for j in 190:
            await physics_frame;game.elapsed+=1./60;p.simulate(1./60,true);peak=maxf(peak,p.position.y)
            if j>20 and p.grounded:
                landed=true;break
        var hit=root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p.position+Vector3.UP*.1,p.position-Vector3.UP*.15,1))
        var surface=str(hit.collider.get_path()) if hit else "none"
        var valid=landed and p.position.y>target.y-.25 and p.position.distance_to(target)<5.0
        results.append({"pad":i,"landed":landed,"valid":valid,"position":str(p.position),"peak":peak,"surface":surface})
        print("LANDING ",results[-1])
    FileAccess.open("res://tests/launch_landings_v24.json",FileAccess.WRITE).store_string(JSON.stringify(results))
    var ok=results.all(func(r):return r.valid)
    game.load_map("奶蛙游乐园");game.attractions.refresh()
    var wheel=a.wheels[0];var cabin=wheel.get_node("Cabins").get_child(2)
    game.elapsed=(TAU*.75-float(cabin.get_meta("phase")))/.19;a.tick(.016)
    p.position=Vector3(12,1.03,-15.4);p.velocity=Vector3.ZERO;p.push=Vector3.ZERO;p.wish=Vector2.ZERO;p.yaw=0
    for j in 5:await physics_frame;p.simulate(1./60,true)
    p.jump_queued=true
    for j in 85:
        await physics_frame;game.elapsed+=1./60;a.tick(1./60);p.wish=Vector2(0,-1) if j<18 else Vector2.ZERO;p.simulate(1./60,true)
    var boarded=cabin.to_local(p.position).y<.20 and cabin.to_local(p.position).length()<1.0
    print("BOARDING ",boarded," cabin offset ",cabin.to_local(p.position));ok=ok and boarded
    game.load_map("攀登顶峰");game.mode=4;game.arena_features.refresh()
    for sweeper in game.arena_features.sweepers:
        var arm=sweeper.get_node("Arm");game.elapsed=10;game.arena_features.tick(.01)
        p.position=arm.to_global(Vector3(2,0,0))-Vector3.UP*.65;p.push=Vector3.ZERO;p.buff_left=0
        await physics_frame;await physics_frame;game.arena_features.hit_until.clear();game.arena_features.tick(.016)
        var hit=p.push.length()>4.;print("SWEEPER_HIT ",sweeper.name," ",hit);ok=ok and hit
    game.leave_game();game.free();await create_timer(.2).timeout;print("LANDINGS_V24 ",ok);quit(0 if ok else 1)
