extends SceneTree
var game
var p
var failures=[]
var results={"jump_segments":[],"checks":[]}
func _initialize():run.call_deferred()
func check(ok,label):
    results.checks.append({"ok":ok,"label":label})
    if not ok:failures.append(label);push_error(label)
func frames(count):
    for i in count:await physics_frame;p.simulate(1./60,true)
func reset(pos):
    p.alive=true;p.finished=false;p.position=pos+Vector3.UP*.035;p.velocity=Vector3.ZERO;p.push=Vector3.ZERO;p.wish=Vector2.ZERO;p.yaw=0;p.laugh_left=0;p.buff_left=0;p.carry_kind=0;p.sprint=true;p.crouch_wish=false;p.crouching=false;p.apply_body();p.jump_queued=false;p.jump_buffer=0;p.coyote_time=0;p.collision_layer=2
    await frames(6)
func leap(a,b,carry):
    await reset(a);p.carry_kind=carry
    var delta=b-p.position;var planar=Vector2(delta.x,delta.z)
    # The runner may take a step towards the edge of a broad landing before jumping.
    if planar.length()>2.65:
        p.wish=planar.normalized()
        await frames(6)
    # On shelving, move to the exposed edge before jumping out from under the
    # next shelf. This uses walking and the real capsule, not teleportation.
    for j in 30:
        if not p.test_move(p.global_transform,Vector3.UP*1.36):break
        p.wish=planar.normalized();await frames(1)
        if not p.is_on_floor():break
    p.jump_queued=true
    var best=999.;var landed=false
    for i in 75:
        delta=b-p.position;planar=Vector2(delta.x,delta.z)
        p.wish=planar.normalized() if planar.length()>.14 else Vector2.ZERO
        await frames(1)
        if p.position.y>b.y-.16 and p.position.y<b.y+.2 and planar.length()<.75 and p.grounded:landed=true;break
        if p.grounded and i>5 and p.position.y<b.y-.20:break
        best=minf(best,p.position.distance_to(b))
    p.wish=Vector2.ZERO;p.carry_kind=0
    return {"ok":landed,"end":str(p.position),"target":str(b),"closest":best}
func run():
    Engine.physics_ticks_per_second=480;Engine.time_scale=8.0
    game=load("res://main.tscn").instantiate();root.add_child(game);game.port=28292;game.host_game(0);game.set_process(false);game.set_physics_process(false);game.phase="playing";game.mode=3;game.ui.hide();game.step_volume=0
    game.party.set_process(false);game.vfx.set_process(false);game.arena_features.set_process(false);p=game.local_player()
    for name in game.Maps.NAMES:
        game.load_map(name);game.attractions.refresh();game.arcade.refresh();game.arena_features.refresh();await physics_frame;await physics_frame
        # Check traversal at an open phase; contacts with moving bars are tested below.
        for sweeper in game.arena_features.sweepers:sweeper.get_node("Arm").rotation.y=PI/2
        for n in game.room.get_node("Gameplay").get_children():
            if not (n.has_meta("delivery_route") or n.has_meta("tide_route") or n.has_meta("paper_route") or n.has_meta("climb_route")):continue
            # Delivery is tested with the heaviest parcel, tide paths with sprint.
            var carry=2 if n.has_meta("delivery_route") else 0
            for i in range(1,n.get_child_count()):
                var r=await leap(n.get_child(i-1).global_position,n.get_child(i).global_position,carry);r.map=name;r.route=str(n.name);r.step=i;r.carry=carry;results.jump_segments.append(r)
                if not r.ok:print("JUMP_FAIL ",name," ",n.name," ",i," ",r)
        print("PHYSICS_ROUTES ",name)
    game.load_map("曼巴烧烤摊");game.mode=3;game.attractions.refresh();await physics_frame
    var table=game.room.get_node("Furniture").find_child("dining_table*",false,false)
    check(table!=null,"market table exists")
    if table:
        for ch in ["maodie","naifrog"]:
            p.set_character(ch)
            # Standing: the 66/76 cm body is taller than the 63 cm gap and is stopped.
            await reset(table.to_global(Vector3(0,0,2.6)));p.sprint=false;p.crouch_wish=false
            var direction=(table.to_global(Vector3(0,0,-2.6))-p.position).normalized();p.wish=Vector2(direction.x,direction.z)
            await frames(70);check((table.to_local(p.position).z)>-1.0,ch+" standing cannot pass beneath dining table")
            # Crouched (C): passes underneath at half speed; releasing C midway keeps it down.
            await reset(table.to_global(Vector3(0,0,2.6)));p.crouch_wish=true;p.wish=Vector2(direction.x,direction.z)
            await frames(30);p.crouch_wish=false;await frames(4);check(p.crouching,ch+" stays crouched under the table edge after releasing C")
            p.crouch_wish=true
            await frames(120);check((table.to_local(p.position).z)<-1.7,ch+" crouches through open space beneath dining table")
            p.crouch_wish=false
            await frames(30);check(not p.crouching,ch+" stands up again once clear")
            p.crouch_wish=false
        # V36 jump: both characters reach a market seat (1.8) straight from the floor.
        for ch in ["maodie","naifrog"]:
            p.set_character(ch)
            var r=await leap(table.to_global(Vector3(-1.5,0,5.3)),table.to_global(Vector3(-1.5,1.8,2.5)),0);check(r.ok,ch+" jumps from the floor straight onto a market seat");print("SEAT_JUMP ",ch," ",r)
        p.set_character("maodie")
        var start=table.to_global(Vector3(-4.95,0,1.7));var foot=table.to_global(Vector3(-3.6,.95,1.7));var seat=table.to_global(Vector3(-1.5,1.8,2.5));var top=table.to_global(Vector3(-1.5,3,1.1))
        for pair in [[start,foot],[foot,seat],[seat,top]]:
            var r=await leap(pair[0],pair[1],0);check(r.ok,"ground / stool / seat / table route "+str(pair[1]))
    check(game.attractions.bottles.size()==12,"market refrigerator retains twelve drinkable iced teas")
    var tea_ok=false
    for bottle in game.attractions.bottles.values():
        if bottle.global_position.y>2:continue
        for offset in [Vector3(1.1,0,0),Vector3(-1.1,0,0),Vector3(0,0,1.1),Vector3(0,0,-1.1)]:
            await reset(Vector3(bottle.global_position.x,0,bottle.global_position.z)+offset)
            if game.attractions.interact(p):tea_ok=true;break
        if tea_ok:break
    check(tea_ok,"iced tea can actually be reached and consumed")
    game.load_map("奶蛙洗浴中心");game.arena_features.refresh();await physics_frame
    for pool in game.arena_features.pools:
        await reset(pool.global_position-Vector3.UP*.37+pool.global_basis.x*(float(pool.get_meta("pool_half_size").x)*.6));check(game.arena_features.pool_at(p.position)==pool,"wading feet recognized in pool")
        var count=game.arena_features.splash_count;p.velocity.x=2;game.elapsed+=1;game.arena_features._process(.1);check(game.arena_features.splash_count>count,"pool movement emits splash")
    game.load_map("奶蛙游乐园");game.attractions.refresh();game.elapsed=0;game.attractions.tick(0);await physics_frame
    check(game.attractions.wheels.size()==1 and game.attractions.carousels.size()==2 and game.attractions.swings.size()==1 and game.attractions.slides.size()==2,"all amusement mechanisms registered (slide + log flume)")
    var wheel=game.attractions.wheels[0];var cabin=wheel.get_node("Cabins").get_child(0);var before=cabin.global_position;game.elapsed=1;game.attractions.tick(.016);check(cabin.global_position.distance_to(before)>.5,"ferris wheel cabins move at scaled size")
    var slide=game.attractions.slides[0];p.position=slide.to_global(Vector3(0,.10,0));p.velocity=Vector3.ZERO;p.wish=Vector2.ZERO;game.attractions.before_motion(p,.016);check(p.velocity.length()>7,"slide applies downhill movement")
    game.load_map("电玩城");game.attractions.refresh();game.arcade.refresh();await physics_frame
    check(game.attractions.pads.size()==3,"arcade has three directional launchers")
    for pad in game.attractions.pads:
        game.elapsed+=2;var count=game.attractions.launches;await reset(pad.global_position);p.look_yaw=.3;p.look_ready=true;game.attractions.before_motion(p,.016)
        check(game.attractions.launches>count and p.velocity.y>10,"launcher fires actual player")
        game.attractions.flights.clear();p.floor_snap_length=.2
    game.load_map("攀登顶峰");game.mode=4;game.arena_features.refresh();game.party.map_changed();await physics_frame
    # V73 course: every pillar bobs and each blink / shuttle section has two platforms -> 8 movers, 4 tiles.
    check(game.arena_features.sweepers.size()==5 and game.arena_features.movers.size()==8 and game.arena_features.pendulums.size()==3 and game.arena_features.fans.size()==2 and game.arena_features.conveyors.size()==2 and game.arena_features.blinkers.size()==4,"summit traps: 5 sweepers, 8 movers, 3 rams, 2 fans, 2 conveyors, 4 blinking tiles (%d / %d / %d / %d / %d / %d)"%[game.arena_features.sweepers.size(),game.arena_features.movers.size(),game.arena_features.pendulums.size(),game.arena_features.fans.size(),game.arena_features.conveyors.size(),game.arena_features.blinkers.size()])
    for n in game.arena_features.sweepers:
        var arm=n.get_node("Arm");game.elapsed=0;game.arena_features.tick(.016);p.position=arm.to_global(Vector3(2,.05,0));p.velocity=Vector3.ZERO;p.push=Vector3.ZERO;await physics_frame;await physics_frame;game.arena_features.hit_until.clear();game.arena_features.tick(.016)
        check(p.push.length()>10 and p.velocity.y>8,"full-volume sweeping beam launches player")
    var failed_jumps=results.jump_segments.filter(func(r):return not r.ok)
    results.failures=failures;results.failed_jumps=failed_jumps.size()
    FileAccess.open("res://captures/maps_v35/physics.json",FileAccess.WRITE).store_string(JSON.stringify(results,"  "))
    print("MAP_PHYSICS_V35 ",results.jump_segments.size()," segments, ",failed_jumps.size()," failed, ",failures.size()," check failures")
    game.free();await process_frame;quit()
